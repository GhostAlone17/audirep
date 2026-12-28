package com.example.audi_rep

import android.content.Intent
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

    // Compartir / borrar / elegir carátula: necesitan la actividad para lanzar
    // intenciones del sistema, así que va por instancia (no en el companion,
    // que sobrevive a la actividad y dejaría una referencia vieja).
    private var fileActions: FileActions? = null
    private var ringtoneActions: RingtoneActions? = null

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val messenger = flutterEngine.dartExecutor.binaryMessenger
        if (plugin == null || pluginMessenger !== messenger) {
            plugin?.dispose()
            // Registra el puente nativo (MethodChannel + EventChannel)
            plugin = AudioPlugin(applicationContext, messenger)
            pluginMessenger = messenger
        }
        fileActions?.dispose()
        fileActions = FileActions(this, messenger)
        ringtoneActions?.dispose()
        ringtoneActions = RingtoneActions(this, messenger)
    }

    /**
     * `FlutterActivity` declara este método con retorno `Unit` (void), así que
     * aquí no se puede devolver si la respuesta fue nuestra: se decide con un
     * `return` temprano. Si no es de [fileActions], se la pasamos a
     * audio_service y al resto de receptores.
     */
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        if (fileActions?.onActivityResult(requestCode, resultCode, data) == true) {
            return
        }
        super.onActivityResult(requestCode, resultCode, data)
    }

    override fun onDestroy() {
        fileActions?.dispose()
        fileActions = null
        ringtoneActions?.dispose()
        ringtoneActions = null
        super.onDestroy()
    }
}
