package com.example.audi_rep.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.os.Bundle
import android.view.View
import android.widget.RemoteViews
import com.example.audi_rep.R
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray

/**
 * Widget principal. Según el tamaño es compacto (4×1), reproductor (4×2) o
 * reproductor con las canciones que siguen. Los datos los escribe Flutter
 * desde `WidgetBridge`; sin canción muestra el estado vacío.
 */
class AudiRepWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        appWidgetIds.forEach { id -> draw(context, appWidgetManager, id, widgetData) }
    }

    /** Al redimensionar se elige de nuevo el diseño. */
    override fun onAppWidgetOptionsChanged(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetId: Int,
        newOptions: Bundle,
    ) {
        draw(context, appWidgetManager, appWidgetId, HomeWidgetPlugin.getData(context))
    }

    private fun draw(context: Context, manager: AppWidgetManager, id: Int, data: SharedPreferences) {
        if (data.getString("widget.song.id", null) == null) {
            manager.updateAppWidget(id, WidgetUi.empty(context, data))
            return
        }
        val options = manager.getAppWidgetOptions(id)
        val width = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MIN_WIDTH, 0)
            .takeIf { it > 0 } ?: 300
        val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
            .takeIf { it > 0 } ?: 140
        val full = height >= FULL_HEIGHT && width >= FULL_WIDTH
        val layout = if (full) R.layout.widget_player else R.layout.widget_compact
        val colors = WidgetColors(data)
        val views = RemoteViews(context.packageName, layout)
        WidgetUi.base(context, data, views, colors)
        WidgetUi.art(data, views, colors)
        views.setOnClickPendingIntent(R.id.wg_art, WidgetUi.openApp(context))
        views.setImageViewBitmap(R.id.wg_progress, WidgetUi.progressBar(WidgetUi.progress(data), colors))
        if (full) {
            WidgetUi.extras(context, data, views, colors)
            WidgetUi.times(data, views, colors)
            val room = (height - FULL_HEIGHT - QUEUE_HEADER) / ROW_HEIGHT
            queue(context, data, views, colors, room.coerceIn(0, ROWS.size))
        }
        manager.updateAppWidget(id, views)
    }

    /** "A continuación": solo las filas que caben y que existen. */
    private fun queue(
        context: Context,
        data: SharedPreferences,
        views: RemoteViews,
        colors: WidgetColors,
        room: Int,
    ) {
        val songs = try {
            JSONArray(data.getString("widget.queue", "[]"))
        } catch (e: Exception) {
            JSONArray()
        }
        val shown = minOf(room, songs.length())
        views.setViewVisibility(R.id.wg_queue, if (shown > 0) View.VISIBLE else View.GONE)
        WidgetUi.tint(views, R.id.wg_divider, colors.track)
        val count = data.getString("widget.queue.count", "0")
        views.setTextViewText(R.id.wg_queue_label, "A CONTINUACIÓN · $count")
        views.setTextColor(R.id.wg_queue_label, colors.highlight)
        ROWS.forEachIndexed { index, ids ->
            val (row, number, title, artist) = ids
            if (index < shown) {
                val song = songs.getJSONObject(index)
                views.setViewVisibility(row, View.VISIBLE)
                views.setTextViewText(title, song.optString("t", ""))
                views.setTextViewText(artist, song.optString("a", ""))
                views.setTextColor(number, colors.sub)
                views.setTextColor(title, colors.text)
                views.setTextColor(artist, colors.sub)
                views.setOnClickPendingIntent(row, WidgetUi.openApp(context))
            } else {
                views.setViewVisibility(row, View.GONE)
            }
        }
    }

    private data class Row(val row: Int, val number: Int, val title: Int, val artist: Int)

    companion object {
        // Medidas en dp, a juego con widget_player.xml.
        private const val FULL_HEIGHT = 135
        private const val FULL_WIDTH = 240
        private const val QUEUE_HEADER = 29
        private const val ROW_HEIGHT = 32

        private val ROWS = listOf(
            Row(R.id.wg_row1, R.id.wg_row1_index, R.id.wg_row1_title, R.id.wg_row1_artist),
            Row(R.id.wg_row2, R.id.wg_row2_index, R.id.wg_row2_title, R.id.wg_row2_artist),
            Row(R.id.wg_row3, R.id.wg_row3_index, R.id.wg_row3_title, R.id.wg_row3_artist),
        )
    }
}
