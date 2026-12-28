package com.example.audi_rep.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.widget.RemoteViews
import com.example.audi_rep.R
import es.antonborri.home_widget.HomeWidgetProvider

/** Widget de ondas: barras de adorno, duración y los cinco controles. */
class AudiRepWavesWidgetProvider : HomeWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray,
        widgetData: SharedPreferences,
    ) {
        val views = if (widgetData.getString("widget.song.id", null) == null) {
            WidgetUi.empty(context, widgetData)
        } else {
            val colors = WidgetColors(widgetData)
            RemoteViews(context.packageName, R.layout.widget_waves).apply {
                WidgetUi.base(context, widgetData, this, colors)
                WidgetUi.extras(context, widgetData, this, colors)
                WidgetUi.times(widgetData, this, colors)
                setImageViewBitmap(R.id.wg_progress, WidgetUi.waves(WidgetUi.progress(widgetData), colors))
            }
        }
        appWidgetIds.forEach { appWidgetManager.updateAppWidget(it, views) }
    }
}
