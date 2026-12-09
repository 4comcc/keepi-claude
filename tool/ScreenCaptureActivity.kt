package com.egyptweb.keepi

import android.app.Activity
import android.content.Context
import android.content.Intent
import android.media.projection.MediaProjectionConfig
import android.media.projection.MediaProjectionManager
import android.os.Build
import android.os.Bundle
import android.widget.Toast

/**
 * تعرض مربع إذن النظام لالتقاط الشاشة (شاشة كاملة)، ثم تبدأ [ScreenCaptureService]
 * وتلتقط أول لقطة فور الموافقة. شفافة وتُغلق وحدها. نسخة الـAPK المباشر فقط.
 */
class ScreenCaptureActivity : Activity() {
    private val req = 4401

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        if (savedInstanceState != null) return
        try {
            val mpm = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
            val intent = if (Build.VERSION.SDK_INT >= 34)
                mpm.createScreenCaptureIntent(MediaProjectionConfig.createConfigForDefaultDisplay())
            else mpm.createScreenCaptureIntent()
            @Suppress("DEPRECATION")
            startActivityForResult(intent, req)
        } catch (e: Exception) {
            Toast.makeText(this, KStr.t(this, "تعذّر حفظ لقطة الشاشة"), Toast.LENGTH_SHORT).show()
            finish()
        }
    }

    @Deprecated("Deprecated in Java")
    override fun onActivityResult(requestCode: Int, resultCode: Int, data: Intent?) {
        super.onActivityResult(requestCode, resultCode, data)
        if (requestCode == req) {
            if (resultCode == RESULT_OK && data != null) {
                val i = Intent(this, ScreenCaptureService::class.java)
                    .putExtra("code", resultCode)
                    .putExtra("data", data)
                    .putExtra("capture_now", true)
                if (Build.VERSION.SDK_INT >= 26) startForegroundService(i) else startService(i)
            } else {
                Toast.makeText(this, KStr.t(this, "تم إلغاء التقاط الشاشة"), Toast.LENGTH_SHORT).show()
            }
        }
        finish()
    }
}
