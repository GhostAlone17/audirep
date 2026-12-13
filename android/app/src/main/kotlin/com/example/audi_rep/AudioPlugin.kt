package com.example.audi_rep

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

/**
 * Plugin nativo de Android para [audi_rep].
 *
 * Responsabilidades (según el plan):
 * - Exponer [Equalizer], [BassBoost], [Virtualizer] anexados al mismo
 *   [android.media.audiofx.AudioManager] session ID que usa `just_audio`.
 * - Capturar datos FFT con [Visualizer] y enviarlos a Flutter por [EventChannel].
 * - Toda la configuración se recibe por [MethodChannel].
 */
class AudioPlugin(private val binaryMessenger: BinaryMessenger) {

    private val methodChannel = MethodChannel(binaryMessenger, "audi_rep/audio")
    private val eventChannel = EventChannel(binaryMessenger, "audi_rep/visualizer")

    private var equalizer: Equalizer? = null
    private var bassBoost: BassBoost? = null
    private var virtualizer: Virtualizer? = null
    private var visualizer: Visualizer? = null
    private var eventSink: EventChannel.EventSink? = null
    private var audioSessionId: Int = 0

    init {
        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getSdkInt" -> result.success(Build.VERSION.SDK_INT)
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
                    val bands = fftToNormalizedBands(fft)
                    sendToFlutter(bands)
                }
            },
            Visualizer.getMaxCaptureRate() / 2, // ~30-60 fps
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
     * Convierte el array FFT crudo (bytes) en [bandCount] bandas normalizadas 0.0 - 1.0.
     * El Visualizer de Android entrega FFT en bytes signed (-128..127); se convierten a 0..255.
     */
    private fun fftToNormalizedBands(fft: ByteArray): List<Double> {
        val bandCount = 32
        val bytesPerBand = fft.size / bandCount
        val bands = mutableListOf<Double>()

        for (i in 0 until bandCount) {
            var sum = 0.0
            for (j in 0 until bytesPerBand) {
                val index = i * bytesPerBand + j
                if (index < fft.size) {
                    sum += (fft[index].toInt() and 0xFF)
                }
            }
            val avg = sum / bytesPerBand.coerceAtLeast(1)
            bands.add(avg / 255.0)
        }
        return bands
    }

    private fun sendToFlutter(data: List<Double>) {
        // El listener de Visualizer corre en hilo de audio.
        // EventChannel debe recibir en el hilo principal de plataforma.
        Handler(Looper.getMainLooper()).post {
            eventSink?.success(data)
        }
    }

    fun dispose() {
        stopVisualizerCapture()
        releaseEffects()
        eventSink = null
    }
}
