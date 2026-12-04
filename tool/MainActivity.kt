package com.egyptweb.keepi

import android.content.Intent
import android.net.Uri
import android.os.Build
import android.provider.Settings
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import android.content.pm.PackageManager
import android.content.ContentValues
import android.media.MediaScannerConnection
import android.os.Environment
import android.provider.MediaStore
import java.io.File

/** يضيف قناة بسيطة للتحكم بالنقطة العائمة من واجهة Flutter. */
class MainActivity : FlutterActivity() {
    companion object {
        @Volatile var visible: MainActivity? = null
    }

    private var pendingPerm: MethodChannel.Result? = null
    private var pendingSave: MethodChannel.Result? = null
    private var pendingSavePath: String? = null

    /** ينسخ صورة من ملفات Keepi إلى المعرض (Pictures/Keepi). يعيد ok أو error. */
    private fun saveToGallery(path: String): String {
        return try {
            val src = File(path)
            if (!src.exists()) return "error"
            val ext = src.extension.lowercase()
            val mime = when (ext) {
                "png" -> "image/png"; "webp" -> "image/webp"; "gif" -> "image/gif"
                else -> "image/jpeg"
            }
            val name = "Keepi_" + System.currentTimeMillis() + "." + (if (ext.isEmpty()) "jpg" else ext)
            if (Build.VERSION.SDK_INT >= 29) {
                val v = ContentValues().apply {
                    put(MediaStore.Images.Media.DISPLAY_NAME, name)
                    put(MediaStore.Images.Media.MIME_TYPE, mime)
                    put(MediaStore.Images.Media.RELATIVE_PATH, Environment.DIRECTORY_PICTURES + "/Keepi")
                    put(MediaStore.Images.Media.IS_PENDING, 1)
                }
                val uri = contentResolver.insert(MediaStore.Images.Media.EXTERNAL_CONTENT_URI, v)
                    ?: return "error"
                contentResolver.openOutputStream(uri)?.use { out ->
                    src.inputStream().use { it.copyTo(out) }
                } ?: return "error"
                v.clear(); v.put(MediaStore.Images.Media.IS_PENDING, 0)
                contentResolver.update(uri, v, null, null)
            } else {
                @Suppress("DEPRECATION")
                val dir = File(Environment.getExternalStoragePublicDirectory(Environment.DIRECTORY_PICTURES), "Keepi")
                dir.mkdirs()
                val dst = File(dir, name)
                src.copyTo(dst, overwrite = true)
                MediaScannerConnection.scanFile(this, arrayOf(dst.absolutePath), arrayOf(mime), null)
            }
            "ok"
        } catch (e: Exception) {
            "error"
        }
    }

    override fun onRequestPermissionsResult(
        requestCode: Int, permissions: Array<out String>, grantResults: IntArray
    ) {
        super.onRequestPermissionsResult(requestCode, permissions, grantResults)
        if (requestCode == 92) {
            val ok = grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            val r = pendingSave; val p = pendingSavePath
            pendingSave = null; pendingSavePath = null
            if (r != null) r.success(if (ok && p != null) saveToGallery(p) else "denied")
            return
        }
        if (requestCode == 91) {
            pendingPerm?.success(
                grantResults.isNotEmpty() && grantResults[0] == PackageManager.PERMISSION_GRANTED
            )
            pendingPerm = null
        }
    }

    override fun onResume() {
        super.onResume()
        visible = this
    }

    override fun onPause() {
        if (visible === this) visible = null
        super.onPause()
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "keepi/bubble")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "canDraw" -> result.success(
                        Build.VERSION.SDK_INT < 23 || Settings.canDrawOverlays(this)
                    )
                    "requestPermission" -> {
                        try {
                            startActivity(
                                Intent(
                                    Settings.ACTION_MANAGE_OVERLAY_PERMISSION,
                                    Uri.parse("package:$packageName")
                                )
                            )
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    "start" -> {
                        try {
                            val i = Intent(this, FloatingBubbleService::class.java)
                            if (Build.VERSION.SDK_INT >= 26) startForegroundService(i)
                            else startService(i)
                            result.success(true)
                        } catch (e: Exception) {
                            result.success(false)
                        }
                    }
                    "stop" -> {
                        try {
                            stopService(Intent(this, FloatingBubbleService::class.java))
                        } catch (_: Exception) {
                        }
                        result.success(true)
                    }
                    "shotPerm" -> result.success(ShotHelper.hasPerm(this))
                    "requestShotPerm" -> {
                        if (ShotHelper.hasPerm(this)) {
                            result.success(true)
                        } else {
                            pendingPerm = result
                            requestPermissions(arrayOf(ShotHelper.permission), 91)
                        }
                    }
                    "latestShot" -> result.success(ShotHelper.latest(this, 300))
                    "saveShot" -> {
                        val id = (call.arguments as Number).toLong()
                        result.success(ShotHelper.save(this, id))
                    }
                    "dismissShot" -> {
                        ShotHelper.dismiss(this, (call.arguments as Number).toLong())
                        result.success(true)
                    }
                    "saveToGallery" -> {
                        val p = call.arguments as String
                        val legacy = android.Manifest.permission.WRITE_EXTERNAL_STORAGE
                        if (Build.VERSION.SDK_INT < 29 && Build.VERSION.SDK_INT >= 23 &&
                            checkSelfPermission(legacy) != PackageManager.PERMISSION_GRANTED) {
                            pendingSave = result; pendingSavePath = p
                            requestPermissions(arrayOf(legacy), 92)
                        } else {
                            result.success(saveToGallery(p))
                        }
                    }
                    else -> result.notImplemented()
                }
            }
    }
}
