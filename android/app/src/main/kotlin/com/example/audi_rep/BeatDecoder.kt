package com.example.audi_rep

import android.media.AudioFormat
import android.media.MediaCodec
import android.media.MediaExtractor
import android.media.MediaFormat
import java.nio.ByteOrder
import java.util.concurrent.atomic.AtomicInteger
import kotlin.math.max

/** Decodifica el archivo de audio y se lo pasa a [BeatAnalyzer]. */
object BeatDecoder {
    private const val MAX_US = 15 * 60 * 1_000_000L

    // Cada petición nueva invalida la anterior: cambiar de canción no espera
    // a que termine el análisis de la anterior (unos 30-40 s de decode).
    private val generation = AtomicInteger(0)

    /** Anula el análisis en curso y devuelve el número de la nueva petición. */
    fun nextGeneration(): Int = generation.incrementAndGet()

    fun analyze(path: String, gen: Int = generation.get()): Map<String, Any>? {
        val extractor = MediaExtractor()
        var codec: MediaCodec? = null
        try {
            extractor.setDataSource(path)
            val track = (0 until extractor.trackCount).firstOrNull {
                extractor.getTrackFormat(it).getString(MediaFormat.KEY_MIME)
                    ?.startsWith("audio/") == true
            } ?: return null
            extractor.selectTrack(track)
            val input = extractor.getTrackFormat(track)
            val decoder = MediaCodec.createDecoderByType(input.getString(MediaFormat.KEY_MIME)!!)
            codec = decoder
            decoder.configure(input, null, null, 0)
            decoder.start()

            var channels = input.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
            var rate = input.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            var isFloat = false
            var analyzer: BeatAnalyzer? = null
            var factor = 1
            var sum = 0f
            var count = 0
            var inputDone = false
            var idle = 0
            val info = MediaCodec.BufferInfo()

            while (true) {
                // Petición anulada por otro análisis (cambio de canción).
                if (gen != generation.get()) return null
                if (!inputDone) {
                    val i = decoder.dequeueInputBuffer(10_000)
                    if (i >= 0) {
                        val n = extractor.readSampleData(decoder.getInputBuffer(i)!!, 0)
                        if (n < 0 || extractor.sampleTime > MAX_US) {
                            decoder.queueInputBuffer(i, 0, 0, 0, MediaCodec.BUFFER_FLAG_END_OF_STREAM)
                            inputDone = true
                        } else {
                            decoder.queueInputBuffer(i, 0, n, extractor.sampleTime, 0)
                            extractor.advance()
                        }
                    }
                }
                val out = decoder.dequeueOutputBuffer(info, 10_000)
                if (out == MediaCodec.INFO_OUTPUT_FORMAT_CHANGED) {
                    val format = decoder.outputFormat
                    channels = format.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
                    rate = format.getInteger(MediaFormat.KEY_SAMPLE_RATE)
                    isFloat = format.containsKey(MediaFormat.KEY_PCM_ENCODING) &&
                        format.getInteger(MediaFormat.KEY_PCM_ENCODING) == AudioFormat.ENCODING_PCM_FLOAT
                } else if (out >= 0) {
                    idle = 0
                    val active = analyzer ?: run {
                        factor = max(1, Math.round(rate / 22050f))
                        BeatAnalyzer(rate / factor).also { analyzer = it }
                    }
                    val data = decoder.getOutputBuffer(out)!!
                    data.position(info.offset)
                    data.limit(info.offset + info.size)
                    data.order(ByteOrder.nativeOrder())
                    val shorts = if (isFloat) null else data.asShortBuffer()
                    val floats = if (isFloat) data.asFloatBuffer() else null
                    val frames = (floats?.remaining() ?: shorts!!.remaining()) / channels
                    for (f in 0 until frames) {
                        var mono = 0f
                        for (c in 0 until channels) {
                            mono += floats?.get() ?: (shorts!!.get() / 32768f)
                        }
                        sum += mono / channels
                        if (++count == factor) {
                            active.feed(sum / factor)
                            sum = 0f
                            count = 0
                        }
                    }
                    decoder.releaseOutputBuffer(out, false)
                    if (info.flags and MediaCodec.BUFFER_FLAG_END_OF_STREAM != 0) break
                } else if (inputDone && ++idle > 200) {
                    break // el decodificador no marcó el final
                }
            }
            return analyzer?.let {
                mapOf("notes" to it.finish(), "bands" to it.bands(), "frameUs" to it.frameUs)
            }
        } catch (_: Exception) {
            return null // formato no soportado o archivo ilegible
        } finally {
            try {
                codec?.release()
            } catch (_: Exception) {
            }
            extractor.release()
        }
    }
}
