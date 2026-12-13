package com.egyptweb.keepi

import android.Manifest
import android.content.ContentValues
import android.content.Context
import android.content.pm.PackageManager
import android.media.MediaScannerConnection
import android.os.Build
import android.os.Environment
import android.provider.MediaStore
import java.io.File

/**
 * نسخة اختيارية في معرض الهاتف (Pictures/Keepi) للصور ولقطات الشاشة التي يحفظها Keepi.
 * تُفعَّل من الإعدادات («حفظ نسخة في معرض الهاتف»)، ومتوقفة افتراضياً. لا تطلب أي إذن:
 * على أندرويد 10+ تُكتب عبر MediaStore، وعلى الأقدم فقط إن كان إذن الكتابة ممنوحاً من قبل.
 */
object GalleryCopy {
    fun enabled(ctx: Context): Boolean =
        ctx.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            .getBoolean("flutter.gallery_copy", false)

    fun copyIfEnabled(ctx: Context, src: File) {
        if (!enabled(ctx)) return
        try { copy(ctx, src) } catch (_: Exception) {}
    }

    fun copy(ctx: Context, src: File): Boolean {
        if (!src.exists()) return false
        val ext = src.extension.lowercase()
        val mime = when (ext) {
            "png" -> "image/png"; "webp" -> "image/webp"; "gif" -> "image/gif"
            else -> "image/jpeg"
        }
        val name = "Keepi_" + System.currentTimeMillis() + "." + (if (ext.isEmpty()) "jpg" else ext)
        if (Build.VERSION.SDK_INT >= 29) {
            val cr = ctx.contentResolver
            val v = ContentValues().apply {
                put(MediaStore.Images.Media.DISPLAY_NAME, name)
                put(MediaStore.Images.Media.MIME_TYPE, mime)
                put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/Keepi")
                put(MediaStore.Images.Media.IS_PENDING, 1)
            }
            val uri = cr.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, v) ?: return false
            cr.openOutputStream(uri)?.use { out -> src.inputStream().use { it.copyTo(out) } } ?: return false
            v.clear(); v.put(MediaStore.Images.Media.IS_PENDING, 0)
            cr.update(uri, v, null, null)
            return true
        }
        if (ctx.checkSelfPermission(Manifest.permission.WRITE_EXTERNAL_STORAGE) != PackageManager.PERMISSION_GRANTED) return false
        @Suppress("DEPRECATION")
        val dir = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES), "Keepi")
        dir.mkdirs()
        val dst = File(dir, name)
        src.copyTo(dst, overwrite = true)
        MediaScannerConnection.scanFile(ctx, arrayOf(dst.absolutePath), arrayOf(mime), null)
        return true
    }
}
