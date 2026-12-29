package com.example.audi_rep.widget

import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.Bitmap
import android.graphics.BitmapFactory
import android.graphics.BitmapShader
import android.graphics.Canvas
import android.graphics.Color
import android.graphics.LinearGradient
import android.graphics.Paint
import android.graphics.RectF
import android.graphics.Shader
import android.os.SystemClock
import android.view.KeyEvent
import android.widget.RemoteViews
import com.example.audi_rep.MainActivity
import com.example.audi_rep.R
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import kotlin.math.abs
import kotlin.math.sin

/** Colores del tema de la app, enviados por `WidgetBridge`. */
internal class WidgetColors(data: SharedPreferences) {
    private val album = albumColors(data.getString("widget.song.art", null))

    /** Fondo claro y textos oscuros del tono dominante de la carátula. */
    private fun albumColors(path: String?): IntArray? {
        if (path.isNullOrEmpty()) return null
        val opts = android.graphics.BitmapFactory.Options().apply { inSampleSize = 8 }
        val bmp = android.graphics.BitmapFactory.decodeFile(path, opts) ?: return null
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
        return intArrayOf(
            color((s * 0.6f).coerceAtMost(0.5f), 0.95f),
            color(if (s > 0f) 0.8f else 0f, 0.28f),
            color(if (s > 0f) 0.45f else 0f, 0.42f),
        )
    }

    val surface = album?.get(0) ?: read(data, "surface", "#16213E")
    val text = album?.get(1) ?: read(data, "text", "#EAEAEA")
    val sub = album?.get(2) ?: read(data, "sub", "#B2B2B2")
    val accent = album?.get(1) ?: read(data, "accent", "#0984E3")
    val onAccent = album?.get(0) ?: read(data, "onAccent", "#FFFFFF")
    val highlight = album?.get(1) ?: read(data, "highlight", "#74B9FF")
    // Opacos: con transparencia, el filtro sobre una forma blanca se ve blanco.
    val track = blend(text, surface, 0.2f)
    val idleWave = blend(accent, surface, 0.45f)

    private fun blend(top: Int, bottom: Int, amount: Float): Int {
        fun mix(a: Int, b: Int) = (a * amount + b * (1 - amount)).toInt()
        return Color.rgb(
            mix(Color.red(top), Color.red(bottom)),
            mix(Color.green(top), Color.green(bottom)),
            mix(Color.blue(top), Color.blue(bottom)),
        )
    }

    private fun read(data: SharedPreferences, name: String, fallback: String): Int {
        val value = data.getString("widget.color.$name", null)?.toLongOrNull()
        return value?.toInt() ?: Color.parseColor(fallback)
    }
}

/** Piezas comunes a todos los diseños del widget. */
internal object WidgetUi {
    private val heart = Color.parseColor("#FF6B81")

    fun tint(views: RemoteViews, id: Int, color: Int) = views.setInt(id, "setColorFilter", color)

    fun openApp(context: Context): PendingIntent =
        HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java)

    fun empty(context: Context, data: SharedPreferences): RemoteViews {
        val colors = WidgetColors(data)
        return RemoteViews(context.packageName, R.layout.widget_empty).apply {
            tint(this, R.id.wg_bg, colors.surface)
            tint(this, R.id.wg_art, colors.sub)
            setTextColor(R.id.wg_title, colors.text)
            setTextColor(R.id.wg_artist, colors.sub)
            setOnClickPendingIntent(R.id.wg_container, openApp(context))
        }
    }

    /** Fondo, carátula, textos y los botones anterior/play/siguiente. */
    fun base(context: Context, data: SharedPreferences, views: RemoteViews, colors: WidgetColors) {
        tint(views, R.id.wg_bg, colors.surface)
        views.setTextViewText(R.id.wg_title, data.getString("widget.song.title", ""))
        views.setTextViewText(R.id.wg_artist, data.getString("widget.song.artist", ""))
        views.setTextColor(R.id.wg_title, colors.text)
        views.setTextColor(R.id.wg_artist, colors.sub)

        val playing = data.getString("widget.song.playing", "0") == "1"
        views.setImageViewResource(
            R.id.wg_play,
            if (playing) R.drawable.wg_ic_pause else R.drawable.wg_ic_play,
        )
        tint(views, R.id.wg_play, colors.onAccent)
        tint(views, R.id.wg_play_bg, colors.accent)
        tint(views, R.id.wg_prev, colors.text)
        tint(views, R.id.wg_next, colors.text)

        views.setOnClickPendingIntent(R.id.wg_prev, mediaButton(context, KeyEvent.KEYCODE_MEDIA_PREVIOUS, 1))
        views.setOnClickPendingIntent(R.id.wg_play, mediaButton(context, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE, 2))
        views.setOnClickPendingIntent(R.id.wg_next, mediaButton(context, KeyEvent.KEYCODE_MEDIA_NEXT, 3))
        views.setOnClickPendingIntent(R.id.wg_meta, openApp(context))
        // El click de wg_art lo pone el llamante: widget_waves no tiene
        // carátula y RemoteViews falla si se asigna a un id inexistente.
    }

    /** Aleatorio y favorito (solo en los diseños grandes). */
    fun extras(context: Context, data: SharedPreferences, views: RemoteViews, colors: WidgetColors) {
        val shuffle = data.getString("widget.song.shuffle", "0") == "1"
        val favorite = data.getString("widget.song.favorite", "0") == "1"
        tint(views, R.id.wg_shuffle, if (shuffle) colors.highlight else colors.sub)
        views.setImageViewResource(
            R.id.wg_fav,
            if (favorite) R.drawable.ic_stat_heart else R.drawable.ic_stat_heart_outline,
        )
        tint(views, R.id.wg_fav, if (favorite) heart else colors.text)
        views.setOnClickPendingIntent(R.id.wg_shuffle, WidgetActionReceiver.intent(context, "toggleShuffle", 4))
        views.setOnClickPendingIntent(R.id.wg_fav, WidgetActionReceiver.intent(context, "toggleFavorite", 5))
    }

    /** Posición estimada ahora, contando desde que Flutter la envió. */
    private fun position(data: SharedPreferences): Long {
        var position = number(data, "widget.song.positionMs")
        if (data.getString("widget.song.playing", "0") == "1") {
            val at = number(data, "widget.song.positionAt")
            if (at > 0) position += (System.currentTimeMillis() - at).coerceAtLeast(0)
        }
        val duration = number(data, "widget.song.durationMs")
        return if (duration > 0) position.coerceIn(0, duration) else position.coerceAtLeast(0)
    }

    fun progress(data: SharedPreferences): Float {
        val duration = number(data, "widget.song.durationMs")
        return if (duration > 0) position(data).toFloat() / duration else 0f
    }

    /** El tiempo transcurrido avanza solo, sin redibujar el widget. */
    fun times(data: SharedPreferences, views: RemoteViews, colors: WidgetColors) {
        val playing = data.getString("widget.song.playing", "0") == "1"
        val base = SystemClock.elapsedRealtime() - position(data)
        views.setChronometer(R.id.wg_elapsed, base, null, playing)
        val seconds = number(data, "widget.song.durationMs") / 1000
        views.setTextViewText(R.id.wg_total, "%02d:%02d".format(seconds / 60, seconds % 60))
        views.setTextColor(R.id.wg_elapsed, colors.sub)
        views.setTextColor(R.id.wg_total, colors.sub)
    }

    private fun number(data: SharedPreferences, key: String): Long =
        data.getString(key, null)?.toLongOrNull() ?: 0L

    fun progressBar(progress: Float, colors: WidgetColors): Bitmap {
        val bitmap = Bitmap.createBitmap(600, 8, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        paint.color = colors.track
        canvas.drawRoundRect(RectF(0f, 0f, 600f, 8f), 4f, 4f, paint)
        paint.color = colors.accent
        canvas.drawRoundRect(RectF(0f, 0f, 600f * progress, 8f), 4f, 4f, paint)
        return bitmap
    }

    private val waveHeights = intArrayOf(
        30, 52, 40, 70, 58, 86, 64, 92, 50, 76, 98, 60, 84, 46,
        72, 90, 56, 66, 38, 80, 54, 68, 42, 74, 34, 58, 44, 28,
    )

    /** Un cuadro de las ondas; con [frame] >= 0 las barras cambian de altura. */
    fun waves(progress: Float, colors: WidgetColors, frame: Int = -1): Bitmap {
        val bitmap = Bitmap.createBitmap(336, 100, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bitmap)
        val paint = Paint(Paint.ANTI_ALIAS_FLAG)
        val played = LinearGradient(0f, 100f, 0f, 0f, colors.accent, colors.highlight, Shader.TileMode.CLAMP)
        waveHeights.forEachIndexed { i, h ->
            val done = (i + 0.5f) / waveHeights.size <= progress
            paint.shader = if (done) played else null
            paint.color = if (done) colors.accent else colors.idleWave
            val scale = if (frame < 0) 1f else 0.45f + 0.55f * abs(sin(i * 0.9f + frame * (Math.PI / 6).toFloat()))
            val left = i * 12f + 2f
            canvas.drawRoundRect(RectF(left, 100f - h * scale, left + 8f, 100f), 3f, 3f, paint)
        }
        return bitmap
    }

    /** Pone la imagen de [path] con esquinas redondeadas, o la nota. */
    fun cover(context: Context, views: RemoteViews, id: Int, path: String?, colors: WidgetColors) {
        val bitmap = path?.takeIf { it.isNotEmpty() }?.let { rounded(it) }
        views.setImageViewBitmap(id, bitmap ?: placeholder(context, colors))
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

    /** Botón de transporte hacia el receptor MediaButton de `audio_service`. */
    fun mediaButton(context: Context, keyCode: Int, requestCode: Int): PendingIntent {
        val intent = Intent(Intent.ACTION_MEDIA_BUTTON).apply {
            `package` = context.packageName
            putExtra(Intent.EXTRA_KEY_EVENT, KeyEvent(KeyEvent.ACTION_DOWN, keyCode))
        }
        return PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
        )
    }
}
