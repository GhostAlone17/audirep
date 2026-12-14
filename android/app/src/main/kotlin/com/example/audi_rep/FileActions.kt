package com.example.audi_rep

import android.app.Activity
import android.content.ClipData
import android.content.ContentUris
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.MediaStore
import io.flutter.plugin.common.BinaryMessenger
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.io.File

/**
 * Acciones sobre archivos desde Flutter: compartir, borrar y elegir una imagen
 * (carátula personalizada).
 *
 * Se registra en un canal propio (`audi_rep/files`) porque necesita la
 * [Activity] para lanzar intenciones del sistema (`startActivity`,
 * `startActivityForResult`), cosa que [AudioPlugin] no puede hacer: él solo
 * recibe `applicationContext`.
 */
class FileActions(
    private val activity: Activity,
    messenger: BinaryMessenger
) : MethodChannel.MethodCallHandler {

    private val channel = MethodChannel(messenger, "audi_rep/files")

    companion object {
        private const val REQ_PICK_IMAGE = 4101
        private const val REQ_DELETE = 4102
    }

    /** Resultado pendiente de "elegir imagen"; se completa en onActivityResult. */
    private var pendingImage: MethodChannel.Result? = null

    /** Resultado pendiente de borrado con confirmación del sistema. */
    private var pendingDelete: MethodChannel.Result? = null

    init {
        channel.setMethodCallHandler(this)
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "share" -> {
                val ids = call.argument<List<Number>>("ids") ?: emptyList()
                result.success(share(ids.map { it.toLong() }))
            }
            "delete" -> {
                val id = call.argument<Number>("id")?.toLong() ?: 0L
                val path = call.argument<String>("path") ?: ""
                delete(id, path, result)
            }
            "pickImage" -> pickImage(result)
            else -> result.notImplemented()
        }
    }

    // ─────────────────────────── Compartir ───────────────────────────

    /**
     * Abre el menú del sistema para compartir. Se usa la URI de MediaStore
     * (no la ruta): así el receptor recibe un `content://` con permiso de
     * lectura concedido, que es lo que exige Android desde la API 24.
     */
    private fun share(ids: List<Long>): Boolean {
        if (ids.isEmpty()) return false
        val uris = ArrayList<Uri>(ids.size)
        for (id in ids) {
            if (id <= 0) continue
            uris.add(ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id))
        }
        if (uris.isEmpty()) return false

        return try {
            val first = uris.first()
            val mime = if (uris.size == 1) mimeOf(activity.contentResolver.getType(first))
                else "audio/*"
            val send = Intent(Intent.ACTION_SEND).apply {
                type = mime
                if (uris.size == 1) {
                    putExtra(Intent.EXTRA_STREAM, first)
                } else {
                    putParcelableArrayListExtra(Intent.EXTRA_STREAM, uris)
                }
                // El permiso de lectura solo se transmite por el ClipData; sin
                // esto el receptor recibe la URI pero no puede abrirla.
                val clip = ClipData.newRawUri("canciones", first)
                for (i in 1 until uris.size) clip.addItem(ClipData.Item(uris[i]))
                clipData = clip
                addFlags(Intent.FLAG_GRANT_READ_URI_PERMISSION)
            }
            activity.startActivity(Intent.createChooser(send, "Compartir con"))
            true
        } catch (e: Exception) {
            false
        }
    }

    private fun mimeOf(type: String?): String = type ?: "audio/*"

    // ──────────────────────────── Borrar ─────────────────────────────

    /**
     * Borra la canción.
     *
     * - Android 11+ (API 30): `MediaStore.createDeleteRequest` muestra el
     *   diálogo de confirmación del sistema y borra si el usuario acepta.
     *   El resultado llega en [onActivityResult], por eso [result] se guarda.
     * - Android 10 y anteriores: con `WRITE_EXTERNAL_STORAGE` (concedido desde
     *   Flutter) se borra directo; el diálogo de confirmación lo muestra la app.
     */
    private fun delete(id: Long, path: String, result: MethodChannel.Result) {
        if (Build.VERSION.SDK_INT >= 30 && id > 0) {
            if (pendingDelete != null) {
                result.error("busy", "Ya hay un borrado en curso", null)
                return
            }
            val uri = ContentUris.withAppendedId(MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id)
            try {
                val intent = MediaStore.createDeleteRequest(activity.contentResolver, listOf(uri))
                pendingDelete = result
                activity.startIntentSenderForResult(
                    intent.intentSender, REQ_DELETE, null, 0, 0, 0
                )
            } catch (e: Exception) {
                pendingDelete = null
                // Sin permiso para pedirlo: se intenta borrar directo (suele
                // fallar en almacenamiento restringido; se devuelve false).
                result.success(deleteDirect(id, path))
            }
            return
        }
        result.success(deleteDirect(id, path))
    }

    private fun deleteDirect(id: Long, path: String): Boolean {
        try {
            if (id > 0) {
                val uri = ContentUris.withAppendedId(
                    MediaStore.Audio.Media.EXTERNAL_CONTENT_URI, id
                )
                val removed = activity.contentResolver.delete(uri, null, null)
                if (removed > 0) return true
            }
        } catch (e: Exception) {
            // Sigue con el archivo: en Android 10 con almacenamiento heredado
            // la ruta directa es la única vía.
        }
        return try {
            val file = File(path)
            file.exists() && file.delete()
        } catch (e: Exception) {
            false
        }
    }

    // ─────────────────────── Elegir carátula ─────────────────────────

    /**
     * Abre el selector de imágenes del sistema. La imagen elegida se COPIA a
     * el almacenamiento privado de AudiRep (así es propia y sobrevive aunque
     * el selector revocace el permiso de lectura). Devuelve la ruta o null.
     */
    private fun pickImage(result: MethodChannel.Result) {
        if (pendingImage != null) {
            result.error("busy", "Ya hay una imagen en curso", null)
            return
        }
        try {
            val intent = Intent(Intent.ACTION_GET_CONTENT).apply {
                type = "image/*"
                addCategory(Intent.CATEGORY_OPENABLE)
            }
            pendingImage = result
            activity.startActivityForResult(intent, REQ_PICK_IMAGE)
        } catch (e: Exception) {
            pendingImage = null
            result.success(null)
        }
    }

    private fun copyToPrivate(source: Uri): String? {
        return try {
            val dir = File(activity.filesDir, "covers")
            if (!dir.exists()) dir.mkdirs()
            val target = File(dir, "cover_${System.currentTimeMillis()}.jpg")
            activity.contentResolver.openInputStream(source)?.use { input ->
                target.outputStream().use { output -> input.copyTo(output) }
            } ?: return null
            target.absolutePath
        } catch (e: Exception) {
            null
        }
    }

    /**
     * Devuelve true si la solicitud fue atendida por esta clase (para que la
     * actividad no la reenvíe a otros receptores, p. ej. audio_service).
     */
    fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?): Boolean {
        when (requestCode) {
            REQ_PICK_IMAGE -> {
                val result = pendingImage ?: return false
                pendingImage = null
                val uri = data?.data
                result.success(if (resultCode == Activity.RESULT_OK && uri != null) {
                    copyToPrivate(uri)
                } else {
                    null
                })
                return true
            }
            REQ_DELETE -> {
                val result = pendingDelete ?: return false
                pendingDelete = null
                result.success(resultCode == Activity.RESULT_OK)
                return true
            }
        }
        return false
    }

    fun dispose() {
        channel.setMethodCallHandler(null)
        pendingImage?.success(null)
        pendingImage = null
        pendingDelete?.success(false)
        pendingDelete = null
    }
}
