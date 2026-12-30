package com.example.audi_rep

import android.content.BroadcastReceiver
import android.content.ContentUris
import android.content.ContentValues
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.media.MediaMetadataRetriever
import android.net.Uri
import android.provider.MediaStore
import java.io.ByteArrayOutputStream
import java.io.File
import java.util.concurrent.Executors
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
 * Carpeta propia dentro de `MediaStore` donde se publican las carátulas de
 * la notificación (ver [publishArtwork]). Las consultas usan
 * `RELATIVE_PATH LIKE '<dir>%'` para tolerar la barra final con la que
 * MediaStore normaliza el valor guardado.
 */
private const val ARTWORK_DIR = "Pictures/AudiRep"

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
    private val worker = Executors.newFixedThreadPool(2)
    // Aparte: analizar una canción tarda y no debe frenar las carátulas.
    private val beatWorker = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())
    private var noisyReceiver: BroadcastReceiver? = null

    // Ajustes elegidos; se conservan aunque los efectos se vuelvan a crear.
    private var eqEnabled = true
    private var eqFrequencies: List<Int> = emptyList()
    private var eqLevels: List<Int> = emptyList()
    private var bassStrength = 0
    private var surroundStrength = 0

    init {
        methodChannel.setMethodCallHandler { call, result ->
            when (call.method) {
                "getSdkInt" -> result.success(Build.VERSION.SDK_INT)
                "getEmbeddedArtwork" -> {
                    val id = call.argument<Number>("id")!!.toLong()
                    val maxSide = call.argument<Int>("maxSide") ?: 800
                    inBackground(result) { embeddedArtwork(id, maxSide) }
                }
                "normalizeArtwork" -> {
                    val bytes = call.argument<ByteArray>("bytes")
                    val maxSide = call.argument<Int>("maxSide") ?: 1200
                    if (bytes == null) {
                        result.success(null)
                    } else {
                        inBackground(result) { normalizeArtwork(bytes, maxSide) }
                    }
                }
                "publishArtwork" -> {
                    val path = call.argument<String>("path")
                    if (path == null) {
                        result.success(null)
                    } else {
                        inBackground(result) { publishArtwork(path) }
                    }
                }
                "pruneArtwork" -> {
                    val keep = call.argument<List<String>>("keep") ?: emptyList()
                    worker.execute {
                        pruneArtwork(keep)
                        mainHandler.post { result.success(null) }
                    }
                }
                "getFileDuration" -> {
                    val id = call.argument<Number>("id")!!.toLong()
                    inBackground(result) { fileDuration(id) }
                }
                "analyzeBeats" -> {
                    val path = call.argument<String>("path").orEmpty()
                    // Anula cualquier análisis anterior: el de la canción
                    // que acaba de cambiar no interesa ya.
                    val gen = BeatDecoder.nextGeneration()
                    val enqueued = System.nanoTime()
                    beatWorker.execute {
                        // msWait = lo que estuvo esperando en la cola del hilo.
                        val msWait = (System.nanoTime() - enqueued) / 1_000_000
                        val beats = BeatDecoder.analyze(path, gen)
                        mainHandler.post {
                            if (beats == null) {
                                result.success(null)
                            } else {
                                result.success(beats + ("msWait" to msWait))
                            }
                        }
                    }
                }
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
                "setEffects" -> {
                    eqEnabled = call.argument<Boolean>("enabled") ?: true
                    eqFrequencies = call.argument<List<Int>>("frequencies") ?: emptyList()
                    eqLevels = call.argument<List<Int>>("levels") ?: emptyList()
                    bassStrength = call.argument<Int>("bass") ?: 0
                    surroundStrength = call.argument<Int>("surround") ?: 0
                    applyEffects()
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

    /** Lee del archivo fuera del hilo principal. */
    private fun <T> inBackground(result: MethodChannel.Result, work: () -> T?) {
        worker.execute {
            val value = try {
                work()
            } catch (e: Throwable) {
                null
            }
            mainHandler.post { result.success(value) }
        }
    }

    private fun <T> withMetadata(id: Long, read: (MediaMetadataRetriever) -> T): T {
        val uri = ContentUris.withAppendedId(
            MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id
        )
        val retriever = MediaMetadataRetriever()
        try {
            retriever.setDataSource(context, uri)
            return read(retriever)
        } finally {
            retriever.release()
        }
    }

    private fun fileDuration(id: Long): Int = withMetadata(id) {
        it.extractMetadata(MediaMetadataRetriever.METADATA_KEY_DURATION)
            ?.toIntOrNull() ?: 0
    }

    /** Imagen incrustada; solo se reduce si supera bastante [maxSide]. */
    private fun embeddedArtwork(id: Long, maxSide: Int): ByteArray? {
        // Sin imagen dentro del archivo se usa la del sistema (carpeta o
        // álbum). Así los widgets no dependen de on_audio_query, que solo
        // funciona cuando la app se abrió en pantalla.
        val original = try {
            withMetadata(id) { it.embeddedPicture }
        } catch (e: Exception) {
            null
        } ?: return systemArtwork(id, maxSide)
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeByteArray(original, 0, original.size, bounds)
        val side = maxOf(bounds.outWidth, bounds.outHeight)
        if (side <= 0) return null
        if (side <= maxSide * 5 / 4) return original

        var sample = 1
        while (side / (sample * 2) >= maxSide) sample *= 2
        val options = BitmapFactory.Options().apply { inSampleSize = sample }
        val decoded = BitmapFactory.decodeByteArray(original, 0, original.size, options)
            ?: return original
        val factor = minOf(1f, maxSide.toFloat() / maxOf(decoded.width, decoded.height))
        val scaled = Bitmap.createScaledBitmap(
            decoded,
            (decoded.width * factor).toInt().coerceAtLeast(1),
            (decoded.height * factor).toInt().coerceAtLeast(1),
            true
        )
        val out = ByteArrayOutputStream()
        scaled.compress(Bitmap.CompressFormat.JPEG, 92, out)
        return out.toByteArray()
    }

    /** La miniatura que Android conoce para esa canción; null si no hay. */
    private fun systemArtwork(id: Long, maxSide: Int): ByteArray? {
        return try {
            val song = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id)
            val bitmap = if (Build.VERSION.SDK_INT >= 29) {
                context.contentResolver.loadThumbnail(song, android.util.Size(maxSide, maxSide), null)
            } else {
                val albumId = context.contentResolver.query(
                    song, arrayOf(MediaStore.Audio.Media.ALBUM_ID), null, null, null,
                )?.use { if (it.moveToFirst()) it.getLong(0) else null } ?: return null
                val art = ContentUris.withAppendedId(
                    Uri.parse("content://media/external/audio/albumart"), albumId,
                )
                context.contentResolver.openInputStream(art)?.use { BitmapFactory.decodeStream(it) }
            } ?: return null
            val out = ByteArrayOutputStream()
            bitmap.compress(Bitmap.CompressFormat.JPEG, 92, out)
            out.toByteArray()
        } catch (e: Exception) {
            null
        }
    }

    /**
     * Reduce una imagen a como mucho [maxSide] píxeles de lado. Si ya cabe, se
     * devuelve tal cual (sin recomprimir, así no se pierde calidad).
     *
     * Lo usa la notificación: la carátula propia que elige el usuario puede ser
     * una foto enorme (3000 px o más) y decodificarla entera saturaría la
     * memoria del sistema; tampoco sirve una miniatura pequeña, que se vería
     * pixelada al estirarla. 1200 px es un buen punto medio.
     */
    private fun normalizeArtwork(bytes: ByteArray, maxSide: Int): ByteArray? {
        return try {
            val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
            BitmapFactory.decodeByteArray(bytes, 0, bytes.size, bounds)
            val side = maxOf(bounds.outWidth, bounds.outHeight)
            if (side <= 0) return bytes
            if (side <= maxSide * 5 / 4) return bytes

            var sample = 1
            while (side / (sample * 2) >= maxSide) sample *= 2
            val options = BitmapFactory.Options().apply { inSampleSize = sample }
            val decoded = BitmapFactory.decodeByteArray(bytes, 0, bytes.size, options)
                ?: return bytes
            val factor = minOf(1f, maxSide.toFloat() / maxOf(decoded.width, decoded.height))
            val scaled = Bitmap.createScaledBitmap(
                decoded,
                (decoded.width * factor).toInt().coerceAtLeast(1),
                (decoded.height * factor).toInt().coerceAtLeast(1),
                true
            )
            val out = ByteArrayOutputStream()
            scaled.compress(Bitmap.CompressFormat.JPEG, 92, out)
            out.toByteArray()
        } catch (e: Throwable) {
            bytes
        }
    }

    /**
     * Copia la carátula a `MediaStore` (`Pictures/AudiRep`) y devuelve su
     * `content://` (null si falla o el Android no la soporta).
     *
     * One UI (Samsung) pinta el **fondo** de la tarjeta de notificación desde
     * el `iconUri` de la descripción y solo lo hace nítido si la URI es
     * legible para el sistema: un `file://` privado no lo es y la copia
     * resultante queda en ~200 px (pixelada). El bitmap de la sesión sí
     * llega entero —por eso el icono pequeño sale nítido— pero One UI no lo
     * usa para el fondo. Los reproductores nítidos publican una URI cargable:
     * Spotify `https://`, Samsung Music/MediaStore `content://`.
     *
     * El nombre del archivo lleva la huella del contenido, así que reutiliza
     * la fila si la imagen no cambió; las viejas borra [pruneArtwork].
     * Requiere Android 10 (`IS_PENDING`); antes se devuelve null.
     */
    private fun publishArtwork(path: String): String? {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return null
        val file = File(path)
        if (!file.exists()) return null
        val uri = MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        val existing = queryArtworkByName(file.name)
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, file.name)
            put(MediaStore.MediaColumns.MIME_TYPE, "image/jpeg")
            put(MediaStore.MediaColumns.RELATIVE_PATH, ARTWORK_DIR)
            // Invisible para el sistema hasta tener los bytes escritos.
            put(MediaStore.MediaColumns.IS_PENDING, 1)
        }
        val target = existing ?: context.contentResolver.insert(uri, values)
            ?: return null
        return try {
            val written = context.contentResolver.openOutputStream(target, "w")
            if (written == null) {
                if (existing == null) {
                    try {
                        context.contentResolver.delete(target, null, null)
                    } catch (_: Throwable) {
                    }
                }
                return null
            }
            written.use { out -> file.inputStream().use { it.copyTo(out) } }
            val done = ContentValues().apply {
                put(MediaStore.MediaColumns.IS_PENDING, 0)
            }
            context.contentResolver.update(target, done, null, null)
            target.toString()
        } catch (e: Throwable) {
            if (existing == null) {
                try {
                    context.contentResolver.delete(target, null, null)
                } catch (_: Throwable) {
                }
            }
            null
        }
    }

    /** Fila propia con ese nombre en [ARTWORK_DIR], o null si no existe. */
    private fun queryArtworkByName(name: String): Uri? {
        val uri = MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        return try {
            context.contentResolver.query(
                uri,
                arrayOf(MediaStore.MediaColumns._ID),
                "${MediaStore.MediaColumns.DISPLAY_NAME}=? AND " +
                    "${MediaStore.MediaColumns.RELATIVE_PATH} LIKE ?",
                arrayOf(name, "$ARTWORK_DIR%"),
                null
            )?.use { cursor ->
                if (cursor.moveToFirst()) {
                    ContentUris.withAppendedId(uri, cursor.getLong(0))
                } else {
                    null
                }
            }
        } catch (e: Throwable) {
            null
        }
    }

    /**
     * Borra de [ARTWORK_DIR] las carátulas cuyo nombre no está en [keep]
     * (los nombres llevan la huella del contenido, igual que los archivos de
     * la caché de la notificación). Nunca toca nada fuera de esa carpeta.
     */
    private fun pruneArtwork(keep: List<String>) {
        if (Build.VERSION.SDK_INT < Build.VERSION_CODES.Q) return
        val uri = MediaStore.Images.Media.EXTERNAL_CONTENT_URI
        try {
            context.contentResolver.query(
                uri,
                arrayOf(
                    MediaStore.MediaColumns._ID,
                    MediaStore.MediaColumns.DISPLAY_NAME
                ),
                "${MediaStore.MediaColumns.RELATIVE_PATH} LIKE ?",
                arrayOf("$ARTWORK_DIR%"),
                null
            )?.use { cursor ->
                val idIdx = cursor.getColumnIndexOrThrow(MediaStore.MediaColumns._ID)
                val nameIdx =
                    cursor.getColumnIndexOrThrow(MediaStore.MediaColumns.DISPLAY_NAME)
                val doomed = mutableListOf<Long>()
                while (cursor.moveToNext()) {
                    if (cursor.getString(nameIdx) !in keep) {
                        doomed.add(cursor.getLong(idIdx))
                    }
                }
                for (id in doomed) {
                    try {
                        context.contentResolver.delete(
                            ContentUris.withAppendedId(uri, id), null, null
                        )
                    } catch (_: Throwable) {
                    }
                }
            }
        } catch (e: Throwable) {
            // Limpiar no es crítico.
        }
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
        applyEffects()
    }

    // Cada efecto por separado: si el teléfono no soporta uno, los demás siguen.
    private fun applyEffects() {
        try {
            equalizer?.let { eq ->
                if (eqLevels.isNotEmpty() && eqLevels.size == eqFrequencies.size) {
                    val range = eq.bandLevelRange
                    for (band in 0 until eq.numberOfBands) {
                        val hz = eq.getCenterFreq(band.toShort()) / 1000.0
                        val level = levelAt(hz)
                            .coerceIn(range[0].toInt(), range[1].toInt())
                        eq.setBandLevel(band.toShort(), level.toShort())
                    }
                }
                eq.enabled = eqEnabled
            }
        } catch (e: Exception) {}
        try {
            bassBoost?.let {
                if (bassStrength > 0) it.setStrength(bassStrength.toShort())
                it.enabled = eqEnabled && bassStrength > 0
            }
        } catch (e: Exception) {}
        try {
            virtualizer?.let {
                if (surroundStrength > 0) it.setStrength(surroundStrength.toShort())
                it.enabled = eqEnabled && surroundStrength > 0
            }
        } catch (e: Exception) {}
    }

    /** Nivel de la curva en [hz], interpolando en escala logarítmica. */
    private fun levelAt(hz: Double): Int {
        if (hz <= eqFrequencies.first()) return eqLevels.first()
        for (i in 1 until eqFrequencies.size) {
            if (hz <= eqFrequencies[i]) {
                val low = eqFrequencies[i - 1].toDouble()
                val t = log10(hz / low) / log10(eqFrequencies[i] / low)
                return (eqLevels[i - 1] + t * (eqLevels[i] - eqLevels[i - 1])).toInt()
            }
        }
        return eqLevels.last()
    }

    // Algunos dispositivos no soportan ciertos efectos y lanzan excepciones
    // (UnsupportedOperationException, RuntimeException): no deben cerrar la app.
    private fun initEqualizerEffect() {
        if (equalizer != null || audioSessionId == 0) return
        try {
            equalizer = Equalizer(0, audioSessionId)
            applyEffects()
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
        worker.shutdown()
        beatWorker.shutdown()
        watchBecomingNoisy(false)
        stopVisualizerCapture()
        releaseEffects()
        eventSink = null
    }
}
