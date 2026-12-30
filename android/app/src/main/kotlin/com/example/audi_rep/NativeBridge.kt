package com.example.audi_rep

import android.content.Context
import io.flutter.plugin.common.BinaryMessenger

/** Un solo AudioPlugin por motor, lo registre la app o el widget. */
object NativeBridge {
    private var plugin: AudioPlugin? = null
    private var messenger: BinaryMessenger? = null

    fun register(context: Context, to: BinaryMessenger) {
        if (plugin != null && messenger === to) return
        plugin?.dispose()
        plugin = AudioPlugin(context.applicationContext, to)
        messenger = to
    }
}
