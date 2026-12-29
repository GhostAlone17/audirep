package com.example.audi_rep.widget

import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.ComponentName
import android.content.Context
import android.content.Intent
import android.os.Handler
import android.os.Looper
import android.support.v4.media.MediaBrowserCompat
import android.support.v4.media.session.MediaControllerCompat

/**
 * Aleatorio y favorito no tienen botón multimedia: se envían como acción
 * propia a la sesión de `audio_service`, que la entrega a `customAction`.
 */
class WidgetActionReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.getStringExtra(EXTRA_ACTION) ?: return
        val app = context.applicationContext
        val pending = goAsync()
        val handler = Handler(Looper.getMainLooper())
        var browser: MediaBrowserCompat? = null
        var done = false
        val finish = Runnable {
            if (!done) {
                done = true
                browser?.disconnect()
                pending.finish()
            }
        }
        val callback = object : MediaBrowserCompat.ConnectionCallback() {
            override fun onConnected() {
                val token = browser?.sessionToken
                if (token != null) {
                    MediaControllerCompat(app, token).transportControls.sendCustomAction(action, android.os.Bundle().apply {
                        putInt("index", intent.getIntExtra("index", -1))
                    })
                }
                handler.post(finish)
            }

            override fun onConnectionFailed() {
                handler.post(finish)
            }
        }
        val service = ComponentName(app, "com.ryanheise.audioservice.AudioService")
        browser = MediaBrowserCompat(app, service, callback, null).also { it.connect() }
        // Red de seguridad: el receptor no puede quedarse abierto.
        handler.postDelayed(finish, 5000)
    }

    companion object {
        private const val EXTRA_ACTION = "action"

        /** Base de los toques en la cola; cada fila añade su índice. */
        fun template(context: Context): PendingIntent = PendingIntent.getBroadcast(
            context, 20,
            Intent(context, WidgetActionReceiver::class.java).putExtra(EXTRA_ACTION, "playAt"),
            PendingIntent.FLAG_UPDATE_CURRENT or
                (if (android.os.Build.VERSION.SDK_INT >= 31) PendingIntent.FLAG_MUTABLE else 0),
        )

        fun intent(context: Context, action: String, requestCode: Int): PendingIntent {
            val intent = Intent(context, WidgetActionReceiver::class.java)
                .putExtra(EXTRA_ACTION, action)
            return PendingIntent.getBroadcast(
                context,
                requestCode,
                intent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
    }
}
