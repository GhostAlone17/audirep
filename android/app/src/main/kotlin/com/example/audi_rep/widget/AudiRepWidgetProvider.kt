package com.example.audi_rep.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.Intent
import android.content.SharedPreferences
import android.graphics.BitmapFactory
import android.view.KeyEvent
import android.view.View
import android.widget.RemoteViews
import com.example.audi_rep.MainActivity
import com.example.audi_rep.R
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray

/**
 * Widgets de pantalla de inicio de AudiRep (Fase 1: W3 "compacto" 4×1 y
 * W1 "reproduciendo + siguientes" 4×2).
 *
 * Los datos los escribe Flutter desde `WidgetBridge` en las preferencias de
 * `home_widget`; los controles (⏮ ▶/⏸ ⏭) van por MediaButton a
 * `audio_service`, así funcionan con la app en segundo plano sin arrancar
 * Flutter. Si no hay nada sonando (sin id de canción) se muestra el estado
 * vacío, que al tocarlo abre la app.
 */
class AudiRepWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val title = widgetData.getString(KEY_TITLE, null)
        val openIntent = openApp(context)
        appWidgetIds.forEach { id ->
            val options = appWidgetManager.getAppWidgetOptions(id)
            val width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
            val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
            // Con hueco para la cola (alto y ancho) va el W1; si no, el W3.
            val withQueue = height >= 100 && width >= 190
            val views = if (title == null) {
                emptyViews(context, openIntent)
            } else {
                buildViews(context, widgetData, withQueue, openIntent)
            }
            appWidgetManager.updateAppWidget(id, views)
        }
    }

    private fun emptyViews(context: Context, openIntent: android.app.PendingIntent): RemoteViews {
        return RemoteViews(context.packageName, R.layout.widget_empty).apply {
            setOnClickPendingIntent(R.id.wg_container, openIntent)
        }
    }

    private fun buildViews(
        context: Context,
        data: SharedPreferences,
        withQueue: Boolean,
        openIntent: android.app.PendingIntent,
    ): RemoteViews {
        val layout = if (withQueue) R.layout.widget_w1 else R.layout.widget_w3
        val playing = data.getString(KEY_PLAYING, "0") == "1"
        return RemoteViews(context.packageName, layout).apply {
            setTextViewText(R.id.wg_title, data.getString(KEY_TITLE, ""))
            setTextViewText(R.id.wg_artist, data.getString(KEY_ARTIST, ""))
            setImageViewResource(
                R.id.wg_play,
                if (playing) R.drawable.wg_ic_pause else R.drawable.wg_ic_play,
            )

            // Controles por MediaButton: no necesitan a Flutter en marcha.
            setOnClickPendingIntent(
                R.id.wg_prev,
                mediaButton(context, KeyEvent.KEYCODE_MEDIA_PREVIOUS, 1),
            )
            setOnClickPendingIntent(
                R.id.wg_play,
                mediaButton(context, KeyEvent.KEYCODE_MEDIA_PLAY_PAUSE, 2),
            )
            setOnClickPendingIntent(
                R.id.wg_next,
                mediaButton(context, KeyEvent.KEYCODE_MEDIA_NEXT, 3),
            )

            // Tocar la carátula o el texto abre la app.
            setOnClickPendingIntent(R.id.wg_art, openIntent)
            setOnClickPendingIntent(R.id.wg_meta, openIntent)

            // Carátula (decodificada en miniatura: son ficheros de 1200 px).
            val artPath = data.getString(KEY_ART, null)
            if (artPath != null) {
                val bounds = BitmapFactory.Options().apply { inJustDecodeBounds = true }
                BitmapFactory.decodeFile(artPath, bounds)
                val opts = BitmapFactory.Options().apply {
                    inSampleSize = (
                        maxOf(bounds.outWidth, bounds.outHeight) / 160
                        ).coerceAtLeast(1)
                }
                val bitmap = BitmapFactory.decodeFile(artPath, opts)
                if (bitmap != null) setImageViewBitmap(R.id.wg_art, bitmap)
            }

            if (withQueue) {
                fillQueue(this, data, openIntent)
            } else {
                // Barra de progreso del W3.
                val position = data.getString(KEY_POSITION_MS, "0")?.toLongOrNull() ?: 0L
                val duration = data.getString(KEY_DURATION_MS, "0")?.toLongOrNull() ?: 0L
                val progress = if (duration > 0) {
                    (1000 * position / duration).toInt().coerceIn(0, 1000)
                } else {
                    0
                }
                setProgressBar(R.id.wg_progress, 1000, progress, false)
            }
        }
    }

    /// Rellena las tres filas de "A continuación" con la cola que serializó
    /// Flutter; las que sobran se ocultan.
    private fun fillQueue(
        views: RemoteViews,
        data: SharedPreferences,
        openIntent: android.app.PendingIntent,
    ) {
        val count = data.getString(KEY_QUEUE_COUNT, "0")?.toIntOrNull() ?: 0
        val rows = listOf(
            Triple(R.id.wg_row1, R.id.wg_row1_title, R.id.wg_row1_artist),
            Triple(R.id.wg_row2, R.id.wg_row2_title, R.id.wg_row2_artist),
            Triple(R.id.wg_row3, R.id.wg_row3_title, R.id.wg_row3_artist),
        )
        val songs = try {
            JSONArray(data.getString(KEY_QUEUE, "[]"))
        } catch (e: Exception) {
            JSONArray()
        }
        rows.forEachIndexed { index, (row, title, artist) ->
            if (index < count && index < songs.length()) {
                val song = songs.getJSONObject(index)
                views.setViewVisibility(row, View.VISIBLE)
                views.setTextViewText(title, song.optString("t", ""))
                views.setTextViewText(artist, song.optString("a", ""))
                views.setOnClickPendingIntent(row, openIntent)
            } else {
                views.setViewVisibility(row, View.GONE)
            }
        }
        views.setTextViewText(
            R.id.wg_queue_label,
            if (count > 0) "A CONTINUACIÓN · $count" else "A CONTINUACIÓN",
        )
    }

    /// Botón de transporte hacia `audio_service` (receptor MediaButton ya
    /// declarado en el manifiesto). Si el servicio no está vivo no hace nada:
    /// el widget entonces está en estado vacío y abre la app al tocarlo.
    private fun mediaButton(
        context: Context,
        keyCode: Int,
        requestCode: Int,
    ): android.app.PendingIntent {
        val intent = Intent(Intent.ACTION_MEDIA_BUTTON).apply {
            `package` = context.packageName
            putExtra(
                Intent.EXTRA_KEY_EVENT,
                KeyEvent(KeyEvent.ACTION_DOWN, keyCode),
            )
        }
        return android.app.PendingIntent.getBroadcast(
            context,
            requestCode,
            intent,
            android.app.PendingIntent.FLAG_UPDATE_CURRENT or
                android.app.PendingIntent.FLAG_IMMUTABLE,
        )
    }

    private fun openApp(context: Context): android.app.PendingIntent {
        return HomeWidgetLaunchIntent.getActivity(context, MainActivity::class.java)
    }

    companion object {
        private const val KEY_TITLE = "widget.song.title"
        private const val KEY_ARTIST = "widget.song.artist"
        private const val KEY_ART = "widget.song.art"
        private const val KEY_PLAYING = "widget.song.playing"
        private const val KEY_POSITION_MS = "widget.song.positionMs"
        private const val KEY_DURATION_MS = "widget.song.durationMs"
        private const val KEY_QUEUE = "widget.queue"
        private const val KEY_QUEUE_COUNT = "widget.queue.count"
    }
}
