package com.example.audi_rep

import androidx.annotation.NonNull
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine

class MainActivity : FlutterActivity() {
    override fun configureFlutterEngine(@NonNull flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        // Registra el puente nativo (MethodChannel + EventChannel)
        AudioPlugin(flutterEngine.dartExecutor.binaryMessenger)
    }
}
