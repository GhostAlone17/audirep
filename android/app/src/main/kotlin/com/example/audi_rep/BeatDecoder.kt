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
        // Medición por fases: el usuario quiere datos reales de dónde se va el
        // tiempo (setup / decodificación / analizador / total). Ver BeatTiming.
        val tStart = System.nanoTime()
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
            val tSetup = System.nanoTime()

            var channels = input.getInteger(MediaFormat.KEY_CHANNEL_COUNT)
            var rate = input.getInteger(MediaFormat.KEY_SAMPLE_RATE)
            var isFloat = false
            var analyzer: BeatAnalyzer? = null
            var factor = 1
            var sum = 0f
            var count = 0
            var samples = 0L
            var feedNs = 0L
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
                    samples += frames
                    for (f in 0 until frames) {
                        var mono = 0f
                        for (c in 0 until channels) {
                            mono += floats?.get() ?: (shorts!!.get() / 32768f)
                        }
                        sum += mono / channels
                        if (++count == factor) {
                            val tFeed = System.nanoTime()
                            active.feed(sum / factor)
                            feedNs += System.nanoTime() - tFeed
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
            val active = analyzer ?: return null
            val tDecode = System.nanoTime()
            val notes = active.finish()
            val bands = active.bands()
            val tEnd = System.nanoTime()
            return mapOf(
                "notes" to notes,
                "bands" to bands,
                "frameUs" to active.frameUs,
                // Tiempos en ms. Con audioMs / msTotal se obtiene la velocidad
                // real de decodificación ("veces tiempo real").
                "msSetup" to (tSetup - tStart) / 1_000_000,
                "msDecode" to ((tDecode - tSetup) - feedNs) / 1_000_000,
                "msFeed" to feedNs / 1_000_000,
                "msFinish" to (tEnd - tDecode) / 1_000_000,
                "msTotal" to (tEnd - tStart) / 1_000_000,
                "audioMs" to (if (rate > 0) samples * 1000 / rate else 0L),
                "noteCount" to notes.size / 3,
            )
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
