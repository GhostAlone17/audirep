package com.example.audi_rep

import android.content.ContentProvider
import android.content.ContentValues
import android.net.Uri
import android.os.ParcelFileDescriptor
import java.io.File
import java.io.FileNotFoundException

/** Entrega al sistema, solo lectura, las carátulas de la notificación. */
class ArtProvider : ContentProvider() {
    override fun openFile(uri: Uri, mode: String): ParcelFileDescriptor {
        val name = uri.lastPathSegment.orEmpty()
        // Nada fuera de las carátulas: ni rutas ni otros archivos.
        if (mode != "r" || !Regex("notif_art_[A-Za-z0-9_-]+\\.jpg").matches(name)) {
            throw FileNotFoundException()
        }
        return ParcelFileDescriptor.open(File(context!!.cacheDir, name), ParcelFileDescriptor.MODE_READ_ONLY)
    }

    override fun getType(uri: Uri) = "image/jpeg"
    override fun onCreate() = true
    override fun query(u: Uri, p: Array<String>?, s: String?, a: Array<String>?, o: String?) = null
    override fun insert(u: Uri, v: ContentValues?) = null
    override fun delete(u: Uri, s: String?, a: Array<String>?) = 0
    override fun update(u: Uri, v: ContentValues?, s: String?, a: Array<String>?) = 0
}
