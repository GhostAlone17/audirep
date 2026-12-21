package com.example.audi_rep

import kotlin.math.PI
import kotlin.math.cos
import kotlin.math.hypot
import kotlin.math.ln
import kotlin.math.max
import kotlin.math.roundToInt
import kotlin.math.sin

/**
 * Busca golpes en una canción completa, en 5 rangos de frecuencia.
 * Recibe audio mono por trozos y no guarda la señal, solo la "novedad" de cada
 * ventana. No depende de Android.
 */
class BeatAnalyzer(private val rate: Int) {
    private val size = 512
    private val hop = 256
    private val window = DoubleArray(size) { 0.5 - 0.5 * cos(2 * PI * it / size) }
    private val buffer = FloatArray(size)
    private var filled = 0
    private var previous: DoubleArray? = null
    private val flux = Array(5) { ArrayList<Double>() }
    private val edges = intArrayOf(30, 150, 400, 1200, 4000, 10800)

    fun feed(sample: Float) {
        buffer[filled++] = sample
        if (filled < size) return
        frame()
        System.arraycopy(buffer, hop, buffer, 0, size - hop)
        filled = size - hop
    }

    private fun frame() {
        val re = DoubleArray(size) { buffer[it] * window[it] }
        val im = DoubleArray(size)
        fft(re, im)
        val now = DoubleArray(size / 2) { ln(1 + hypot(re[it], im[it])) }
        val before = previous ?: now
        for (lane in 0 until 5) {
            val a = max(1, (edges[lane] * size.toDouble() / rate).roundToInt())
            val b = max(a + 1, (edges[lane + 1] * size.toDouble() / rate).roundToInt())
                .coerceAtMost(size / 2)
            var sum = 0.0
            for (k in a until b) sum += max(0.0, now[k] - before[k])
            flux[lane].add(sum / max(1, b - a))
        }
        previous = now
    }

    private class Hit(val ms: Int, val lane: Int, val strength: Double)

    /** Tríos [milisegundo, carril, fuerza 0..1000], en orden de tiempo. */
    fun finish(): IntArray {
        val hits = ArrayList<Hit>()
        val half = (0.5 * rate / hop).roundToInt()
        for (lane in 0 until 5) {
            val f = flux[lane].toDoubleArray()
            if (f.size < 7) continue
            val top = f.sortedArray()[(f.size * 0.98).toInt()]
            var last = -1000
            for (i in 3 until f.size - 3) {
                val v = f[i]
                if (v <= 0 || (i - 3..i + 3).any { f[it] > v }) continue
                val around = f.copyOfRange(max(0, i - half), minOf(f.size, i + half))
                around.sort()
                val ms = ((i * hop + size * 0.75) * 1000 / rate).roundToInt()
                if (v > around[around.size / 2] * 1.5 + top * 0.3 && v > 0.3 && ms - last > 180) {
                    hits.add(Hit(ms, lane, if (top > 0) v / top else 1.0))
                    last = ms
                }
            }
        }
        hits.sortBy { it.ms }
        // Como mucho dos notas a la vez.
        val out = ArrayList<Int>()
        var i = 0
        while (i < hits.size) {
            var j = i + 1
            while (j < hits.size && hits[j].ms - hits[i].ms < 50) j++
            for (h in hits.subList(i, j).sortedByDescending { it.strength }.take(2)) {
                out.add(h.ms)
                out.add(h.lane)
                out.add((h.strength.coerceAtMost(1.0) * 1000).toInt())
            }
            i = j
        }
        return out.toIntArray()
    }

    private fun fft(re: DoubleArray, im: DoubleArray) {
        var j = 0
        for (i in 1 until size) {
            var bit = size shr 1
            while (j and bit != 0) {
                j = j xor bit
                bit = bit shr 1
            }
            j = j xor bit
            if (i < j) {
                re[i] = re[j].also { re[j] = re[i] }
                im[i] = im[j].also { im[j] = im[i] }
            }
        }
        var len = 2
        while (len <= size) {
            for (k in 0 until len / 2) {
                val c = cos(-2 * PI * k / len)
                val s = sin(-2 * PI * k / len)
                var i = k
                while (i < size) {
                    val m = i + len / 2
                    val r = re[m] * c - im[m] * s
                    val q = re[m] * s + im[m] * c
                    re[m] = re[i] - r
                    im[m] = im[i] - q
                    re[i] += r
                    im[i] += q
                    i += len
                }
            }
            len = len shl 1
        }
    }
}
