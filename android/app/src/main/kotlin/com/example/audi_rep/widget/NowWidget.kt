package com.example.audi_rep.widget

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.content.*
import android.net.Uri
import android.view.View
import android.widget.RemoteViews
import android.widget.RemoteViewsService
import com.example.audi_rep.MainActivity
import com.example.audi_rep.R
import es.antonborri.home_widget.HomeWidgetLaunchIntent
import es.antonborri.home_widget.HomeWidgetPlugin
import es.antonborri.home_widget.HomeWidgetProvider
import org.json.JSONArray

/** A (sin cola), C (una tarjeta) y D (dos tarjetas). */
abstract class NowWidget(private val list: Boolean, private val split: Boolean) : HomeWidgetProvider() {
    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray, data: SharedPreferences) {
        for (id in ids) {
            if (data.getString("widget.song.id", null) == null) {
                manager.updateAppWidget(id, WidgetUi.empty(context, data))
                continue
            }
            val c = WidgetColors(data)
            val v = RemoteViews(context.packageName, R.layout.widget_now)
            v.setViewVisibility(R.id.wg_bg, if (split) View.GONE else View.VISIBLE)
            for (bg in intArrayOf(R.id.wg_bg_top, R.id.wg_bg_bottom)) {
                v.setViewVisibility(bg, if (split) View.VISIBLE else View.GONE)
                WidgetUi.tint(v, bg, c.surface)
            }
            WidgetUi.tint(v, R.id.wg_bg, c.surface)
            v.setTextViewText(R.id.wg_title, data.getString("widget.song.title", ""))
            v.setTextViewText(R.id.wg_artist, data.getString("widget.song.artist", ""))
            v.setTextColor(R.id.wg_title, c.text)
            v.setTextColor(R.id.wg_artist, c.sub)
            WidgetUi.cover(context, v, R.id.wg_art, data.getString("widget.song.art", null), c)
            val playing = data.getString("widget.song.playing", "0") == "1"
            val favorite = data.getString("widget.song.favorite", "0") == "1"
            v.setImageViewResource(R.id.wg_play, if (playing) R.drawable.wg_ic_pause else R.drawable.wg_ic_play)
            v.setImageViewResource(R.id.wg_fav, if (favorite) R.drawable.ic_stat_heart else R.drawable.ic_stat_heart_outline)
            for (b in intArrayOf(R.id.wg_fav, R.id.wg_prev, R.id.wg_play, R.id.wg_next, R.id.wg_add)) {
                WidgetUi.tint(v, b, c.text)
            }
            v.setOnClickPendingIntent(R.id.wg_prev, WidgetActionReceiver.intent(context, "previous", 1))
            v.setOnClickPendingIntent(R.id.wg_play, WidgetActionReceiver.intent(context, "playPause", 2))
            v.setOnClickPendingIntent(R.id.wg_next, WidgetActionReceiver.intent(context, "next", 3))
            v.setOnClickPendingIntent(R.id.wg_fav, WidgetActionReceiver.intent(context, "toggleFavorite", 5))
            v.setOnClickPendingIntent(R.id.wg_head, WidgetUi.openApp(context))
            v.setOnClickPendingIntent(R.id.wg_art, WidgetUi.openApp(context))
            v.setOnClickPendingIntent(R.id.wg_add, HomeWidgetLaunchIntent.getActivity(
                context, MainActivity::class.java, Uri.parse("audirep://playlist")))
            v.setViewVisibility(R.id.wg_bottom, if (list) View.VISIBLE else View.GONE)
            v.setViewVisibility(R.id.wg_gap, if (split && list) View.VISIBLE else View.GONE)
            if (list) {
                v.setTextViewText(R.id.wg_header, data.getString("widget.list.header", "Cola actual"))
                v.setTextColor(R.id.wg_header, c.text)
                v.setRemoteAdapter(R.id.wg_list, Intent(context, QueueService::class.java))
                v.setPendingIntentTemplate(R.id.wg_list, WidgetActionReceiver.template(context))
            }
            manager.updateAppWidget(id, v)
            if (list) {
                manager.notifyAppWidgetViewDataChanged(id, R.id.wg_list)
                val current = data.getString("widget.list.position", "0")?.toIntOrNull() ?: 0
                android.os.Handler(android.os.Looper.getMainLooper()).postDelayed({
                    val scroll = RemoteViews(context.packageName, R.layout.widget_now)
                    scroll.setScrollPosition(R.id.wg_list, current)
                    manager.partiallyUpdateAppWidget(id, scroll)
                }, 500)
            }
        }
    }

    override fun onAppWidgetOptionsChanged(context: Context, manager: AppWidgetManager, id: Int, options: android.os.Bundle) {
        onUpdate(context, manager, intArrayOf(id), HomeWidgetPlugin.getData(context))
    }
}

class AudiRepWidgetProvider : NowWidget(list = false, split = true)
class AudiRepQueueWidgetProvider : NowWidget(list = true, split = false)
class AudiRepCardsWidgetProvider : NowWidget(list = true, split = true)

class QueueService : RemoteViewsService() {
    override fun onGetViewFactory(intent: Intent): RemoteViewsFactory = Rows(applicationContext)

    private class Rows(private val context: Context) : RemoteViewsFactory {
        private var songs = JSONArray()
        private var lastJson = ""
        private var position = 0
        private var colors: WidgetColors? = null

        override fun onDataSetChanged() {
            val data = HomeWidgetPlugin.getData(context)
            val json = readList(data)
            position = data.getString("widget.list.position", "0")?.toIntOrNull() ?: 0
            colors = WidgetColors(data)
            // La cola completa puede ser enorme: solo se vuelve a parsear si cambió.
            if (json == lastJson && songs.length() > 0) return
            songs = try { JSONArray(json) } catch (e: Exception) { JSONArray() }
            lastJson = json
        }

        // La cola viaja en un archivo: SharedPreferences tiene tamano limite y
        // la cola no lo tiene. Si aun no hay archivo (primera ejecucion), se
        // lee la clave antigua.
        private fun readList(data: SharedPreferences): String {
            val path = data.getString("widget.list.file", null)
            if (path != null) {
                try {
                    val f = java.io.File(path)
                    if (f.exists()) return f.readText()
                } catch (_: Exception) {
                    // Archivo ilegible: se intenta con la clave antigua.
                }
            }
            return data.getString("widget.list", "[]") ?: "[]"
        }

        override fun getViewAt(i: Int): RemoteViews {
            val v = RemoteViews(context.packageName, R.layout.widget_row)
            val s = songs.optJSONObject(i) ?: return v
            val c = colors ?: return v
            val now = i == position
            fun bold(t: String): CharSequence = if (!now) t else android.text.SpannableString(t).apply {
                setSpan(android.text.style.StyleSpan(android.graphics.Typeface.BOLD), 0, length, 0)
            }
            v.setTextViewText(R.id.wg_num, if (now) "▶" else s.optString("n"))
            v.setTextViewText(R.id.wg_row_title, bold(s.optString("t")))
            v.setTextViewText(R.id.wg_row_artist, s.optString("a"))
            v.setTextViewText(R.id.wg_time, s.optString("d"))
            for (id in intArrayOf(R.id.wg_num, R.id.wg_row_title, R.id.wg_row_artist, R.id.wg_time)) {
                v.setTextColor(id, if (now) c.text else c.sub)
            }
            // La posición real en la cola: la lista puede ser solo una parte.
            v.setOnClickFillInIntent(R.id.wg_row, Intent().putExtra("index", s.optInt("i")))
            return v
        }

        override fun getCount() = songs.length()
        override fun getViewTypeCount() = 1
        override fun getItemId(i: Int) = i.toLong()
        override fun hasStableIds() = false
        override fun getLoadingView(): RemoteViews? = null
        override fun onCreate() {}
        override fun onDestroy() {}
    }
}
