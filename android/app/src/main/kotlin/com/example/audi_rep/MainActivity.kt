package com.example.audi_rep

import com.ryanheise.audioservice.AudioServiceActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.BinaryMessenger

/**
 * Extiende AudioServiceActivity (no FlutterActivity): la actividad y el
 * servicio de audio comparten el mismo motor de Flutter, así la música sigue
 * cuando la app se cierra o se vuelve a abrir.
 */
class MainActivity : AudioServiceActivity() {

    companion object {
        // El motor sobrevive a la actividad. Crear otro AudioPlugin al reabrir
        // la app perdería el ecualizador de la canción que ya está sonando.
        private var plugin: AudioPlugin? = null
        private var pluginMessenger: BinaryMessenger? = null
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        if (plugin == null || pluginMessenger !== messenger) {
            plugin?.dispose()
            // Registra el puente nativo (MethodChannel + EventChannel)
            plugin = AudioPlugin(applicationContext, messenger)
            pluginMessenger = messenger
        }
    }
}
