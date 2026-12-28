package com.example.audi_rep

import android.app.Activity
import android.content.ContentValues
import android.content.Intent
import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import android.media.MediaMuxer
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.Environment
import android.os.Handler
import android.os.Looper
import android.provider.MediaStore
import android.provider.Settings
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File
import java.io.RandomAccessFile
import java.nio.ByteBuffer
import java.nio.ByteOrder
import java.util.concurrent.Executors

/**
 * Recorta un tramo de una canción y lo pone como tono de llamada. El archivo
 * original solo se lee.
 *
 * MP3 y AAC (M4A) se copian trama a trama, sin recomprimir. El resto de
 * formatos se decodifica a WAV.
 */
class RingtoneActions(
    private val activity: Activity,
    messenger: BinaryMessenger
) : MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, "audi_rep/ringtone")
    private val worker = Executors.newSingleThreadExecutor()
    private val main = Handler(Looper.getMainLooper())
    private var player: MediaPlayer? = null

    /** Cambia al parar: una vista previa que aún se recortaba ya no suena. */
    private var previewRequest = 0

    private class Clip(val file: File, val extension: String, val mime: String)

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        val path = call.argument<String>("path").orEmpty()
        val startUs = (call.argument<Number>("startMs")?.toLong() ?: 0L) * 1000
        val endUs = (call.argument<Number>("endMs")?.toLong() ?: 0L) * 1000
        when (call.method) {
            "preview" -> preview(path, startUs, endUs, result)
            "stopPreview" -> {
                stopPreview()
                result.success(null)
            }
            "setRingtone" -> {
                val title = call.argument<String>("title").orEmpty()
                setRingtone(path, startUs, endUs, title, result)
            }
            else -> result.notImplemented()
        }
    }

    // ───────────────────────── Vista previa ──────────────────────────

    private fun preview(path: String, startUs: Long, endUs: Long, result: MethodChannel.Result) {
        stopPreview()
        val request = previewRequest
        worker.execute {
            val clip = cut(path, startUs, endUs, "preview")
            main.post {
                if (clip == null || request != previewRequest) {
                    result.success(false)
                    return@post
                }
                try {
                    player = MediaPlayer().apply {
                        setDataSource(clip.file.absolutePath)
                        setOnCompletionListener {
                            stopPreview()
                            channel.invokeMethod("previewDone", null)
                        }
                        prepare()
                        start()
                    }
                    result.success(true)
                } catch (e: Exception) {
                    stopPreview()
                    result.success(false)
                }
            }
        }
    }

    private fun stopPreview() {
        previewRequest++
        player?.release()
        player = null
    }

    // ───────────────────────── Poner el tono ─────────────────────────

    /** Responde "ok", "needs_permission" o "error". */
    private fun setRingtone(
        path: String,
        startUs: Long,
        endUs: Long,
        title: String,
        result: MethodChannel.Result
    ) {
        stopPreview()
        if (Build.VERSION.SDK_INT >= 23 && !Settings.System.canWrite(activity)) {
            // Permiso especial: solo se concede desde los ajustes del sistema.
            try {
                activity.startActivity(
                    Intent(
                        Settings.ACTION_MANAGE_WRITE_SETTINGS,
                        Uri.parse("package:${activity.packageName}")
                    )
                )
                result.success("needs_permission")
            } catch (e: Exception) {
                result.success("error")
            }
            return
        }
        worker.execute {
            val ok = try {
                val clip = cut(path, startUs, endUs, "ringtone")
                val uri = clip?.let { publish(it, title, startUs, endUs) }
                if (uri != null) {
                    RingtoneManager.setActualDefaultRingtoneUri(
                        activity, RingtoneManager.TYPE_RINGTONE, uri
                    )
                }
                clip?.file?.delete()
                uri != null
            } catch (e: Exception) {
                false
            }
            main.post { result.success(if (ok) "ok" else "error") }
        }
    }

    /** Guarda el recorte en Ringtones/AudiRep y lo registra en MediaStore. */
    private fun publish(clip: Clip, title: String, startUs: Long, endUs: Long): Uri? {
        val safe = title.replace(Regex("[^\\p{L}\\p{N} _-]"), "").trim().take(40)
            .ifEmpty { "tono" }
        val name = "$safe ${startUs / 1_000_000}-${endUs / 1_000_000}.${clip.extension}"
        val collection = MediaStore.Audio.Media.EXTERNAL_CONTENT_URI
        val values = ContentValues().apply {
            put(MediaStore.MediaColumns.DISPLAY_NAME, name)
            put(MediaStore.MediaColumns.TITLE, "$safe (AudiRep)")
            put(MediaStore.MediaColumns.MIME_TYPE, clip.mime)
            put(MediaStore.Audio.Media.IS_RINGTONE, true)
            // No es música: así no aparece como canción duplicada.
            put(MediaStore.Audio.Media.IS_MUSIC, false)
        }
        val resolver = activity.contentResolver

        if (Build.VERSION.SDK_INT >= 29) {
            val folder = "${Environment.DIRECTORY_RINGTONES}/AudiRep/"
            // Si se repite el mismo tramo, se reemplaza el anterior.
            try {
                resolver.delete(
                    collection,
                    "${MediaStore.MediaColumns.DISPLAY_NAME}=? AND " +
                        "${MediaStore.MediaColumns.RELATIVE_PATH}=?",
                    arrayOf(name, folder)
                )
            } catch (_: Exception) {
            }
            values.put(MediaStore.MediaColumns.RELATIVE_PATH, folder)
            values.put(MediaStore.MediaColumns.IS_PENDING, 1)
            val uri = resolver.insert(collection, values) ?: return null
            val written = resolver.openOutputStream(uri)?.use { out ->
                clip.file.inputStream().use { it.copyTo(out) }
            }
            if (written == null) {
                resolver.delete(uri, null, null)
                return null
            }
            resolver.update(
                uri,
                ContentValues().apply { put(MediaStore.MediaColumns.IS_PENDING, 0) },
                null, null
            )
            return uri
        }

        @Suppress("DEPRECATION")
        val dir = File(
            Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_RINGTONES),
            "AudiRep"
        )
        dir.mkdirs()
        val target = File(dir, name)
        clip.file.copyTo(target, overwrite = true)
        @Suppress("DEPRECATION")
        val dataColumn = MediaStore.MediaColumns.DATA
        resolver.delete(collection, "$dataColumn=?", arrayOf(target.absolutePath))
        values.put(dataColumn, target.absolutePath)
        return resolver.insert(collection, values)
    }

    // ──────────────────────────── Recorte ────────────────────────────

    /** Escribe el tramo en la caché de la app. null si no se pudo. */
    private fun cut(path: String, startUs: Long, endUs: Long, name: String): Clip? {
        if (endUs <= startUs) return null
        val extractor = MediaExtractor()
        return try {
            extractor.setDataSource(path)
            val track = (0 until extractor.trackCount).firstOrNull {
                extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME)
                    ?.startsWith("audio/") == true
            } ?: return null
            extractor.selectTrack(track)
            val format = extractor.getTrackFormat(track)
            when (format.getString(MediaFormat.KEY_MIME)) {
                "audio/mpeg" -> {
                    val file = File(activity.cacheDir, "$name.mp3")
                    file.outputStream().use { out ->
                        copySamples(extractor, format, startUs, endUs) { data, _, _ ->
                            val bytes = ByteArray(data.remaining())
                            data.get(bytes)
                            out.write(bytes)
                        }
                    }
                    Clip(file, "mp3", "audio/mpeg")
                }
                "audio/mp4a-latm" -> {
                    val file = File(activity.cacheDir, "$name.m4a")
                    val muxer = MediaMuxer(
                        file.absolutePath, MediaMuxer.OutputFormat.MUXER_OUTPUT_MPEG_4
                    )
                    try {
                        val out = muxer.addTrack(format)
                        muxer.start()
                        copySamples(extractor, format, startUs, endUs) { data, size, timeUs ->
                            val info = MediaCodec.BufferInfo()
                            info.set(0, size, timeUs, MediaCodec.BUFFER_FLAG_KEY_FRAME)
                            muxer.writeSampleData(out, data, info)
                        }
                        muxer.stop()
                    } finally {
                        muxer.release()
                    }
                    Clip(file, "m4a", "audio/mp4")
                }
                else -> {
                    val file = File(activity.cacheDir, "$name.wav")
                    decodeToWav(extractor, format, startUs, endUs, file)
                    Clip(file, "wav", "audio/x-wav")
                }
            }
        } catch (e: Exception) {
            null
        } finally {
            extractor.release()
        }
    }

    /**
     * Recorre las tramas DESDE EL PRINCIPIO y entrega las del tramo. No se usa
     * `seekTo`: en los MP3 de tasa variable caería en un punto aproximado.
     */
    private fun copySamples(
        extractor: MediaExtractor,
        format: MediaFormat,
        startUs: Long,
        endUs: Long,
        write: (ByteBuffer, Int, Long) -> Unit
    ) {
        val max = if (format.containsKey(MediaFormat.KEY_MAX_INPUT_SIZE)) {
            format.getInteger(MediaFormat.KEY_MAX_INPUT_SIZE)
        } else {
            0
        }
        val buffer = ByteBuffer.allocate(maxOf(max, 1 shl 18))
        var first = -1L
        while (true) {
            val size = extractor.readSampleData(buffer, 0)
            val time = extractor.sampleTime
            if (size < 0 || time >= endUs) break
            if (time >= startUs) {
                if (first < 0) first = time
                buffer.position(0)
                buffer.limit(size)
                write(buffer, size, time - first)
                buffer.clear()
            }
            extractor.advance()
        }
        check(first >= 0) { "tramo vacío" }
    }

    private fun decodeToWav(
        extractor: MediaExtractor,
        input: MediaFormat,
        startUs: Long,
        endUs: Long,
        file: File
    ) {
        extractor.seekTo(startUs, MediaExtractor.SEEK_TO_PREVIOUS_SYNC)
        val codec = MediaCodec.createDecoderByType(input.getString(MediaFormat.KEY_MIME)!!)
        try {
            codec.configure(input, null, null, 0)
            codec.start()
            var rate = input.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            var channels = input.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
            var isFloat = false
            var bytes = 0
            var inputDone = false
            var idle = 0
            val info = MediaCodec.BufferInfo()

            RandomAccessFile(file, "rw").use { wav ->
                wav.setLength(0)
                wav.write(ByteArray(44)) // la cabecera se escribe al final
                while (idle < 200) {
                    if (!inputDone) {
                        val i = codec.dequeueInputBuffer(10_000)
                        if (i >= 0) {
                            val n = extractor.readSampleData(codec.getInputBuffer(i)!!, 0)
                            if (n < 0 || extractor.sampleTime >= endUs) {
                                codec.queueInputBuffer(
                                    i, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM
                                )
                                inputDone = true
                            } else {
                                codec.queueInputBuffer(i, 0, n, extractor.sampleTime, 0)
                                extractor.advance()
                            }
                        }
                    }
                    val out = codec.dequeueOutputBuffer(info, 10_000)
                    if (out == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                        val f = codec.outputFormat
                        rate = f.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                        channels = f.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                        isFloat = f.containsKey(MediaFormat.KEY_PCM_ENCODING) &&
                            f.getInteger(MediaFormat.KEY_PCM_ENCODING) ==
                            AudioFormat.ENCODING_PCM_FLOAT
                    } else if (out >= 0) {
                        idle = 0
                        val t = info.presentationTimeUs
                        if (info.size > 0 && t >= startUs && t < endUs) {
                            val data = codec.getOutputBuffer(out)!!
                            data.position(info.offset)
                            data.limit(info.offset + info.size)
                            val chunk = toPcm16(data, isFloat)
                            wav.write(chunk)
                            bytes += chunk.size
                        }
                        codec.releaseOutputBuffer(out, false)
                        if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) break
                    } else if (inputDone) {
                        idle++
                    }
                }
                check(bytes > 0) { "tramo vacío" }
                wav.seek(0)
                wav.write(wavHeader(bytes, rate, channels))
            }
        } finally {
            codec.release()
        }
    }

    private fun toPcm16(data: ByteBuffer, isFloat: Boolean): ByteArray {
        if (!isFloat) return ByteArray(data.remaining()).also { data.get(it) }
        val floats = data.order(ByteOrder.nativeOrder()).asFloatBuffer()
        val out = ByteBuffer.allocate(floats.remaining() * 2).order(ByteOrder.LITTLE_ENDIAN)
        while (floats.hasRemaining()) {
            out.putShort((floats.get().coerceIn(-1f, 1f) * 32767).toInt().toShort())
        }
        return out.array()
    }

    private fun wavHeader(bytes: Int, rate: Int, channels: Int): ByteArray =
        ByteBuffer.allocate(44).order(ByteOrder.LITTLE_ENDIAN).apply {
            put("RIFF".toByteArray())
            putInt(36 + bytes)
            put("WAVEfmt ".toByteArray())
            putInt(16)
            putShort(1) // PCM
            putShort(channels.toShort())
            putInt(rate)
            putInt(rate * channels * 2)
            putShort((channels * 2).toShort())
            putShort(16)
            put("data".toByteArray())
            putInt(bytes)
        }.array()

    fun dispose() {
        stopPreview()
        channel.setMethodCallHandler(null)
        worker.shutdown()
    }
}
