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

/** Reproductor con "A continuación" (4×4). */
class AudiRepQueueWidgetProvider : HomeWidgetProvider() {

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
        val height = manager.getAppWidgetOptions(id)
            .getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
            .takeIf { it > 0 } ?: 360
        val colors = WidgetColors(data)
        val views = RemoteViews(context.packageName, R.layout.widget_queue)
        WidgetUi.base(context, data, views, colors)
        WidgetUi.cover(context, views, R.id.wg_art, data.getString("widget.song.art", null), colors)
        views.setOnClickPendingIntent(R.id.wg_art, WidgetUi.openApp(context))
        views.setImageViewBitmap(R.id.wg_progress, WidgetUi.progressBar(WidgetUi.progress(data), colors))
        WidgetUi.extras(context, data, views, colors)
        WidgetUi.times(data, views, colors)
        queue(context, data, views, colors, ((height - BASE_HEIGHT) / ROW_HEIGHT).coerceIn(1, ROWS.size))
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
        views.setTextViewText(R.id.wg_queue_label, "A continuación · $shown")
        views.setTextColor(R.id.wg_queue_label, colors.highlight)
        ROWS.forEachIndexed { index, ids ->
            val (row, art, title, artist) = ids
            if (index < shown) {
                val song = songs.getJSONObject(index)
                views.setViewVisibility(row, View.VISIBLE)
                views.setTextViewText(title, song.optString("t", ""))
                views.setTextViewText(artist, song.optString("a", ""))
                WidgetUi.cover(context, views, art, song.optString("p", ""), colors)
                views.setTextColor(title, colors.text)
                views.setTextColor(artist, colors.sub)
                views.setOnClickPendingIntent(row, WidgetUi.openApp(context))
            } else {
                views.setViewVisibility(row, View.GONE)
            }
        }
    }

    private data class Row(val row: Int, val art: Int, val title: Int, val artist: Int)

    companion object {
        // Medidas en dp, a juego con widget_queue.xml.
        private const val BASE_HEIGHT = 199
        private const val ROW_HEIGHT = 44

        private val ROWS = listOf(
            Row(R.id.wg_row1, R.id.wg_row1_art, R.id.wg_row1_title, R.id.wg_row1_artist),
            Row(R.id.wg_row2, R.id.wg_row2_art, R.id.wg_row2_title, R.id.wg_row2_artist),
            Row(R.id.wg_row3, R.id.wg_row3_art, R.id.wg_row3_title, R.id.wg_row3_artist),
        )
    }
}
