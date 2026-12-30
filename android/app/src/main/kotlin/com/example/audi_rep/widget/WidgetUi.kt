package com.example.audi_rep.widget

import android.app.PendingIntent
import android.content.Context
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BitmapShader
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Shader
import android.widget.RemoteViews
import com.example.audi_rep.MainActivity
import com.example.audi_rep.R
import es.antonborri.home_widget.HomeWidgetLaunchIntent

/** Colores con los que se pinta el widget: fondo, texto y texto secundario. */
internal class WidgetColors private constructor(
    val surface: Int,
    val text: Int,
    val sub: Int,
    accentColor: Int,
) {
    // Opaco: con transparencia, el filtro sobre una forma blanca se ve blanco.
    val idleWave = blend(accentColor, surface, 0.45f)

    private val accent = accentColor

    /** Los deja guardados para que las filas de la cola usen exactamente los
     *  mismos que el fondo que se acaba de dibujar. */
    fun publish(context: Context) {
        prefs(context).edit()
            .putInt("surface", surface).putInt("text", text)
            .putInt("sub", sub).putInt("accent", accent)
            .commit()
    }

    companion object {
        private val albums = android.util.LruCache<String, IntArray>(8)

        private fun prefs(context: Context) =
            context.getSharedPreferences("widget_colors", Context.MODE_PRIVATE)

        /** Los de la carátula o, si no hay, los del tema de la app. */
        fun from(data: SharedPreferences): WidgetColors {
            val album = albumColors(data.getString("widget.song.art", null))
            return WidgetColors(
                album?.get(0) ?: read(data, "surface", "#16213E"),
                album?.get(1) ?: read(data, "text", "#EAEAEA"),
                album?.get(2) ?: read(data, "sub", "#B2B2B2"),
                album?.get(1) ?: read(data, "accent", "#0984E3"),
            )
        }

        /** Los del último fondo dibujado. */
        fun published(context: Context, data: SharedPreferences): WidgetColors {
            val p = prefs(context)
            if (!p.contains("surface")) return from(data)
            return WidgetColors(
                p.getInt("surface", 0), p.getInt("text", 0),
                p.getInt("sub", 0), p.getInt("accent", 0),
            )
        }

        /** Fondo claro y textos oscuros del tono dominante de la carátula. */
        private fun albumColors(path: String?): IntArray? {
            if (path.isNullOrEmpty()) return null
            val key = "$path:${java.io.File(path).length()}"
            albums.get(key)?.let { return it }
            val opts = BitmapFactory.Options().apply { inSampleSize = 8 }
            val bmp = BitmapFactory.decodeFile(path, opts) ?: return null
            val weight = FloatArray(24)
            val sat = FloatArray(24)
            val hsv = FloatArray(3)
            for (x in 0 until bmp.width step 2) for (y in 0 until bmp.height step 2) {
                Color.colorToHSV(bmp.getPixel(x, y), hsv)
                val w = hsv[1] * hsv[2]
                val bin = (hsv[0] / 15f).toInt() % 24
                weight[bin] += w
                sat[bin] += w * hsv[1]
            }
            val best = weight.indices.maxByOrNull { weight[it] } ?: return null
            // Carátula en grises: fondo neutro.
            val s = if (weight[best] > 1f) sat[best] / weight[best] else 0f
            val h = best * 15f + 7.5f
            fun color(sv: Float, value: Float) = Color.HSVToColor(floatArrayOf(h, sv, value))
            val result = intArrayOf(
                color((s * 0.6f).coerceAtMost(0.5f), 0.95f),
                color(if (s > 0f) 0.8f else 0f, 0.28f),
                color(if (s > 0f) 0.45f else 0f, 0.42f),
            )
            albums.put(key, result)
            return result
        }

        private fun read(data: SharedPreferences, name: String, fallback: String): Int {
            val value = data.getString("widget.color.$name", null)?.toLongOrNull()
            return value?.toInt() ?: Color.parseColor(fallback)
        }

        private fun blend(top: Int, bottom: Int, amount: Float): Int {
            fun mix(a: Int, b: Int) = (a * amount + b * (1 - amount)).toInt()
            return Color.rgb(
                mix(Color.red(top), Color.red(bottom)),
                mix(Color.green(top), Color.green(bottom)),
                mix(Color.blue(top), Color.blue(bottom)),
            )
        }
    }
}

/** Piezas comunes a todos los diseños del widget. */
internal object WidgetUi {
    fun tint(views: RemoteViews, id: Int, color: Int) = views.setInt(id, "setColorFilter", color)

    fun openApp(context: Context): PendingIntent =
        HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java)

    fun empty(context: Context, data: SharedPreferences): RemoteViews {
        val colors = WidgetColors.from(data)
        return RemoteViews(context.packageName, R.layout.widget_empty).apply {
            tint(this, R.id.wg_bg, colors.surface)
            tint(this, R.id.wg_art, colors.sub)
            setTextColor(R.id.wg_title, colors.text)
            setTextColor(R.id.wg_artist, colors.sub)
            setOnClickPendingIntent(R.id.wg_container, openApp(context))
        }
    }

    /** Pone la imagen de [path] con esquinas redondeadas, o la nota. */
    fun cover(context: Context, views: RemoteViews, id: Int, path: String?, colors: WidgetColors) {
        val bitmap = path?.takeIf { it.isNotEmpty() }?.let { cached(it) }
        views.setImageViewBitmap(id, bitmap ?: placeholder(context, colors))
    }

    // Decodificar y recortar es lo caro: se hace una vez por imagen.
    private val covers = android.util.LruCache<String, Bitmap>(4)

    private fun cached(path: String): Bitmap? {
        val key = "$path:${java.io.File(path).length()}"
        return covers.get(key) ?: rounded(path)?.also { covers.put(key, it) }
    }

    private fun placeholder(context: Context, colors: WidgetColors): Bitmap {
        val result = Bitmap.createBitmap(192, 192, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(result)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        paint.color = colors.idleWave
        canvas.drawRoundRect(RectF(0f, 0f, 192f, 192f), 44f, 44f, paint)
        context.getDrawable(R.drawable.wg_ic_music)?.apply {
            setBounds(52, 52, 140, 140)
            setTint(colors.text)
            draw(canvas)
        }
        return result
    }

    private fun rounded(path: String): Bitmap? {
        val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
        BitmapFactory.decodeFile(path, bounds)
        val options = BitmapFactory.Options().apply {
            inSampleSize = (minOf(bounds.outWidth, bounds.outHeight) / 192).coerceAtLeast(1)
        }
        val source = BitmapFactory.decodeFile(path, options) ?: return null
        val side = minOf(source.width, source.height)
        val square = Bitmap.createBitmap(source, (source.width - side) / 2, (source.height - side) / 2, side, side)
        val scaled = Bitmap.createScaledBitmap(square, 192, 192, true)
        val result = Bitmap.createBitmap(192, 192, Bitmap.Config.ARGB_8888)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        paint.shader = BitmapShader(scaled, Shader.TileMode.CLAMP, Shader.TileMode.CLAMP)
        Canvas(result).drawRoundRect(RectF(0f, 0f, 192f, 192f), 44f, 44f, paint)
        return result
    }
}
