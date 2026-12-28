package com.example.audi_rep.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.os.Bundle
import android.widget.RemoteViews
import com.example.audi_rep.R
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider

/** Reproductor 4×2; muy bajo pasa al diseño compacto. */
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
            .takeIf { it > 0 } ?: 320
        val height = options.getInt(AppWidgetManager.OPTION_APPWIDGET_MAX_HEIGHT, 0)
            .takeIf { it > 0 } ?: 180
        val full = height >= 140 && width >= 240
        val colors = WidgetColors(data)
        val views = RemoteViews(context.packageName, if (full) R.layout.widget_player else R.layout.widget_compact)
        WidgetUi.base(context, data, views, colors)
        WidgetUi.cover(context, views, R.id.wg_art, data.getString("widget.song.art", null), colors)
        views.setOnClickPendingIntent(R.id.wg_art, WidgetUi.openApp(context))
        views.setImageViewBitmap(R.id.wg_progress, WidgetUi.progressBar(WidgetUi.progress(data), colors))
        if (full) {
            WidgetUi.extras(context, data, views, colors)
            WidgetUi.times(data, views, colors)
        }
        manager.updateAppWidget(id, views)
    }
}

