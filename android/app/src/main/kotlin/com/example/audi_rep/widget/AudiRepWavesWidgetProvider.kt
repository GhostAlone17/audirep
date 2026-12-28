package com.example.audi_rep.widget

import android.appwidget.AppWidgetManager
import android.content.Context
import android.content.SharedPreferences
import android.view.View
import android.widget.RemoteViews
import com.example.audi_rep.R
import es.antonborri.home_widget.HomeWidgetProvider

/**
 * Ondas, duración y controles. Android no deja dibujar en vivo en un widget: el
 * movimiento son seis cuadros que se alternan mientras suena.
 */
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
                val progress = WidgetUi.progress(widgetData)
                val playing = widgetData.getString("widget.song.playing", "0") == "1"
                // Oculto, el ViewFlipper no gasta nada: en pausa va la fija.
                setViewVisibility(R.id.wg_flipper, if (playing) View.VISIBLE else View.GONE)
                setViewVisibility(R.id.wg_progress, if (playing) View.GONE else View.VISIBLE)
                if (playing) {
                    FRAMES.forEachIndexed { i, id -> setImageViewBitmap(id, WidgetUi.waves(progress, colors, i)) }
                } else {
                    setImageViewBitmap(R.id.wg_progress, WidgetUi.waves(progress, colors))
                }
            }
        }
        appWidgetIds.forEach { appWidgetManager.updateAppWidget(it, views) }
    }

    companion object {
        private val FRAMES = listOf(R.id.wg_f0, R.id.wg_f1, R.id.wg_f2, R.id.wg_f3, R.id.wg_f4, R.id.wg_f5)
    }
}
