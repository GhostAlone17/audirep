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
import android.support.v4.media.session.PlaybackStateCompat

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
        // Antes de conectar: arranca el motor y le da el puente nativo.
        val warm = io.flutter.embedding.engine.FlutterEngineCache.getInstance()
            .contains(com.ryanheise.audioservice.AudioServicePlugin.getFlutterEngineId())
        val engine = com.ryanheise.audioservice.AudioServicePlugin.getFlutterEngine(app)
        com.example.audi_rep.NativeBridge.register(app, engine.dartExecutor.binaryMessenger)
        var browser: MediaBrowserCompat? = null
        var done = false
        val finish = Runnable {
            if (!done) {
                done = true
                browser?.disconnect()
                pending.finish()
            }
        }
        val index = intent.getIntExtra("index", -1)
        val callback = object : MediaBrowserCompat.ConnectionCallback() {
            override fun onConnected() {
                val token = browser?.sessionToken ?: run { handler.post(finish); return }
                val controller = MediaControllerCompat(app, token)
                // En frío, Flutter tarda en cargar la sesión: se espera a que
                // haya canción en pausa o sonando antes de mandar la orden.
                fun send(triesLeft: Int) {
                    if (done) return
                    val state = controller.playbackState?.state
                    val playing = state == PlaybackStateCompat.STATE_PLAYING
                    val ready = controller.metadata != null &&
                        (playing || state == PlaybackStateCompat.STATE_PAUSED)
                    val loading = state == PlaybackStateCompat.STATE_CONNECTING ||
                        state == PlaybackStateCompat.STATE_BUFFERING
                    if (!ready && !(warm && !loading) && triesLeft > 0) {
                        handler.postDelayed({ send(triesLeft - 1) }, 200)
                        return
                    }
                    val controls = controller.transportControls
                    when (action) {
                        "playPause" -> if (playing) controls.pause() else controls.play()
                        "previous" -> controls.skipToPrevious()
                        "next" -> controls.skipToNext()
                        else -> controls.sendCustomAction(
                            action, android.os.Bundle().apply { putInt("index", index) })
                    }
                    // Margen para que el servicio pase a primer plano.
                    handler.postDelayed(finish, 1500)
                }
                send(30)
            }

            override fun onConnectionFailed() {
                handler.post(finish)
            }
        }
        val service = ComponentName(app, "com.ryanheise.audioservice.AudioService")
        browser = MediaBrowserCompat(app, service, callback, null).also { it.connect() }
        // Red de seguridad: el receptor no puede quedarse abierto.
        handler.postDelayed(finish, 9000)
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
