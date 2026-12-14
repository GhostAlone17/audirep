package com.example.audi_rep

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioManager
import android.media.audiofx.BassBoost
import android.media.audiofx.Equalizer
import android.media.audiofx.Visualizer
import android.media.audiofx.Virtualizer
import android.os.Build
import android.os.Handler
import android.os.Looper
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.EventChannel
import io.flutter.plugin.common.MethodChannel
import kotlin.math.hypot
import kotlin.math.log10
import kotlin.math.pow

/**
 * Plugin nativo de Android para [audi_rep].
 *
 * Responsabilidades (según el plan):
 * - Exponer [Equalizer], [BassBoost], [Virtualizer] anexados al mismo
 *   [android.media.audiofx.AudioManager] session ID que usa `just_audio`.
 * - Capturar datos FFT con [Visualizer] y enviarlos a Flutter por [EventChannel].
 * - Toda la configuración se recibe por [MethodChannel].
 */
class AudioPlugin(
    private val context: Context,
    binaryMessenger: BinaryMessenger
) {

    private val methodChannel = MethodChannel(binaryMessenger, "audi_rep/audio")
    private val eventChannel = EventChannel(binaryMessenger, "audi_rep/visualizer")

    private var equalizer: Equalizer? = null
    private var bassBoost: BassBoost? = null
    private var virtualizer: Virtualizer? = null
    private var visualizer: Visualizer? = null
    private var eventSink: EventChannel.EventSink? = null
    private var audioSessionId: Int = 0
    private var noisyReceiver: BroadcastReceiver? = null

    init {
        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getSdkInt" -> result.success(Build.VERSION.SDK_INT)
                "watchBecomingNoisy" -> {
                    watchBecomingNoisy(call.argument<Boolean>("enabled") ?: false)
                    result.success(null)
                }
                "setAudioSessionId" -> {
                    val newId = call.argument<Int>("sessionId") ?: 0
                    if (newId != audioSessionId || equalizer == null) {
                        audioSessionId = newId
                        initAudioEffects()
                    }
                    // Si la pantalla del visualizador ya estaba escuchando
                    // (la sesión llegó después), arranca la captura ahora.
                    if (eventSink != null) startVisualizerCapture()
                    result.success(null)
                }
                "initEqualizer" -> {
                    initEqualizerEffect()
                    result.success(null)
                }
                "getEqualizerBandCount" -> {
                    result.success(equalizer?.numberOfBands ?: 0)
                }
                "getEqualizerBandRange" -> {
                    val range = equalizer?.bandLevelRange
                    result.success(
                        range?.let { listOf(it.first().toInt(), it.last().toInt()) })
                }
                "setEqualizerBand" -> {
                    val band = (call.argument<Int>("band") ?: 0).toShort()
                    val level = (call.argument<Int>("level") ?: 0).toShort()
                    equalizer?.setBandLevel(band, level)
                    result.success(null)
                }
                "setBassBoostEnabled" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    bassBoost?.enabled = enabled
                    result.success(null)
                }
                "setBassBoostStrength" -> {
                    val strength = (call.argument<Int>("strength") ?: 0).toShort()
                    bassBoost?.setStrength(strength)
                    result.success(null)
                }
                "setVirtualizerEnabled" -> {
                    val enabled = call.argument<Boolean>("enabled") ?: false
                    virtualizer?.enabled = enabled
                    result.success(null)
                }
                "startVisualizer" -> {
                    startVisualizerCapture()
                    result.success(null)
                }
                "stopVisualizer" -> {
                    stopVisualizerCapture()
                    result.success(null)
                }
                else -> result.notImplemented()
            }
        }

        eventChannel.setStreamHandler(object : EventChannel.StreamHandler {
            override fun onListen(arguments: Any?, events: EventChannel.EventSink) {
                eventSink = events
                startVisualizerCapture()
            }

            override fun onCancel(arguments: Any?) {
                eventSink = null
                stopVisualizerCapture()
            }
        })
    }

    /** Avisa a Flutter cuando se desconectan los audífonos. */
    private fun watchBecomingNoisy(enabled: Boolean) {
        if (!enabled) {
            noisyReceiver?.let { context.unregisterReceiver(it) }
            noisyReceiver = null
            return
        }
        if (noisyReceiver != null) return
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(c: Context?, intent: Intent?) {
                if (intent?.action == AudioManager.ACTION_AUDIO_BECOMING_NOISY) {
                    methodChannel.invokeMethod("becomingNoisy", null)
                }
            }
        }
        val filter = IntentFilter(AudioManager.ACTION_AUDIO_BECOMING_NOISY)
        if (Build.VERSION.SDK_INT >= 33) {
            context.registerReceiver(receiver, filter, Context.RECEIVER_NOT_EXPORTED)
        } else {
            context.registerReceiver(receiver, filter)
        }
        noisyReceiver = receiver
    }

    private fun releaseEffects() {
        try { equalizer?.release() } catch (e: Exception) {}
        try { bassBoost?.release() } catch (e: Exception) {}
        try { virtualizer?.release() } catch (e: Exception) {}
        equalizer = null
        bassBoost = null
        virtualizer = null
    }

    private fun initAudioEffects() {
        if (audioSessionId == 0) return
        // Libera los efectos anteriores: cada Equalizer/BassBoost/Virtualizer
        // es un recurso nativo y se filtraba uno por canción.
        releaseEffects()
        initEqualizerEffect()
        initBassBoost()
        initVirtualizer()
    }

    // Algunos dispositivos no soportan ciertos efectos y lanzan excepciones
    // (UnsupportedOperationException, RuntimeException): no deben cerrar la app.
    private fun initEqualizerEffect() {
        if (equalizer != null || audioSessionId == 0) return
        try {
            equalizer = Equalizer(0, audioSessionId).also { it.enabled = true }
        } catch (e: Exception) {
            equalizer = null
        }
    }

    private fun initBassBoost() {
        try { bassBoost = BassBoost(0, audioSessionId) } catch (e: Exception) { bassBoost = null }
    }

    private fun initVirtualizer() {
        try { virtualizer = Virtualizer(0, audioSessionId) } catch (e: Exception) { virtualizer = null }
    }

    private fun startVisualizerCapture() {
        if (audioSessionId == 0) return
        stopVisualizerCapture()

        // Visualizer exige el permiso RECORD_AUDIO: sin él lanza
        // SecurityException/RuntimeException. Se captura para no cerrar la app.
        try {
            visualizer = Visualizer(audioSessionId)
        } catch (e: Exception) {
            visualizer = null
            return
        }
        // Tamaño máximo de captura para buena resolución de FFT
        val maxSize = Visualizer.getCaptureSizeRange()[1]
        visualizer?.captureSize = maxSize
        visualizer?.scalingMode = Visualizer.SCALING_MODE_NORMALIZED

        visualizer?.setDataCaptureListener(
            object : Visualizer.OnDataCaptureListener {
                override fun onWaveFormDataCapture(
                    v: Visualizer,
                    waveform: ByteArray,
                    samplingRate: Int
                ) {
                    // No usamos forma de onda directamente en este prototipo
                }

                override fun onFftDataCapture(
                    v: Visualizer,
                    fft: ByteArray,
                    samplingRate: Int
                ) {
                    val bands = fftToNormalizedBands(fft, samplingRate)
                    sendToFlutter(bands)
                }
            },
            // En la mayoría de equipos el máximo son 20 capturas/s; Flutter
            // interpola entre capturas para animar a 60 fps.
            Visualizer.getMaxCaptureRate(),
            false, // waveform
            true   // fft
        )

        try {
            visualizer?.enabled = true
        } catch (e: Exception) {
            stopVisualizerCapture()
        }
    }

    private fun stopVisualizerCapture() {
        try {
            visualizer?.enabled = false
            visualizer?.release()
        } catch (e: Exception) {
        }
        visualizer = null
    }

    /**
     * Convierte el FFT del [Visualizer] en 32 bandas normalizadas 0.0 - 1.0.
     *
     * Formato de Android: fft[0] = componente DC, fft[1] = Nyquist y después
     * pares (real, imaginario) con signo para cada bin k. Las bandas se
     * reparten de forma logarítmica (como oye el oído) y en decibelios.
     *
     * @param samplingRate frecuencia de muestreo en milihercios.
     */
    private fun fftToNormalizedBands(fft: ByteArray, samplingRate: Int): List<Double> {
        val bandCount = 32
        val bins = fft.size / 2
        val binHz = (samplingRate / 1000.0) / fft.size
        if (bins < 2 || binHz <= 0.0) return List(bandCount) { 0.0 }

        val minHz = 40.0
        val maxHz = minOf(16000.0, binHz * (bins - 1))
        val ratio = maxHz / minHz

        return List(bandCount) { i ->
            val from = (minHz * ratio.pow(i.toDouble() / bandCount) / binHz)
                .toInt().coerceIn(1, bins - 1)
            val to = (minHz * ratio.pow((i + 1.0) / bandCount) / binHz)
                .toInt().coerceIn(from, bins - 1)
            var peak = 0.0
            for (k in from..to) {
                val re = fft[2 * k].toDouble()
                val im = fft[2 * k + 1].toDouble()
                peak = maxOf(peak, hypot(re, im))
            }
            val db = 20.0 * log10(peak + 1.0)
            // 8 dB = ruido de fondo, 42 dB = casi saturado. Los agudos tienen
            // menos energía, así que se compensan ligeramente.
            val level = ((db - 8.0) / 34.0) * (1.0 + 0.5 * i / bandCount)
            level.coerceIn(0.0, 1.0)
        }
    }

    private fun sendToFlutter(data: List<Double>) {
        // El listener de Visualizer corre en hilo de audio.
        // EventChannel debe recibir en el hilo principal de plataforma.
        Handler(Looper.getMainLooper()).post {
            eventSink?.success(data)
        }
    }

    fun dispose() {
        watchBecomingNoisy(false)
        stopVisualizerCapture()
        releaseEffects()
        eventSink = null
    }
}
