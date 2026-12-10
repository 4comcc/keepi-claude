package com.egyptweb.keepi

import android.app.Activity
import android.content.ClipboardManager
import android.content.Context
import android.os.Bundle
import android.widget.Toast

/**
 * تقرأ الحافظة (نصاً أو صورة منسوخة) وتحفظها فوراً دون إظهار واجهة. تُشغَّل من زر الإعدادات السريعة
 * أو من اختصار أيقونة التطبيق. قراءة الحافظة مسموحة لأن النشاط في الواجهة وله تركيز.
 */
class ClipboardSaveActivity : Activity() {
    private var done = false

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
    }

    override fun onWindowFocusChanged(hasFocus: Boolean) {
        super.onWindowFocusChanged(hasFocus)
        if (!hasFocus || done) return
        done = true
        try {
            val cm = getSystemService(Context.CLIPBOARD_SERVICE) as ClipboardManager
            val isText = cm.primaryClipDescription?.hasMimeType("text/*") == true
            val clip = cm.primaryClip
            // صورة منسوخة (مثل «نسخ الصورة» في Chrome): تُحفظ بدل النص
            val imgUri = if (cm.primaryClipDescription?.hasMimeType("image/*") == true &&
                clip != null && clip.itemCount > 0) clip.getItemAt(0).uri else null
            if (imgUri != null) {
                val ok = QuickSave.saveImage(this, imgUri)
                Toast.makeText(
                    this,
                    KStr.t(this, if (ok) "تم حفظ الصورة في Keepi" else "تعذّر حفظ الصورة"),
                    Toast.LENGTH_SHORT
                ).show()
                finish()
                return
            }
            val text = if (isText && clip != null && clip.itemCount > 0)
                clip.getItemAt(0).coerceToText(this)?.toString()?.trim() else null
            if (text.isNullOrEmpty() && intent.getBooleanExtra("open_if_empty", false)) {
                packageManager.getLaunchIntentForPackage(packageName)?.let {
                    it.addFlags(android.content.Intent.FLAG_ACTIVITY_NEW_TASK)
                    startActivity(it)
                }
                finish()
                return
            }
            val msg = when {
                text.isNullOrEmpty() -> KStr.t(this, "الحافظة فارغة أو ليست نصاً أو صورة")
                QuickSave.save(this, text) -> KStr.t(this, "تم حفظ الحافظة في Keepi")
                else -> KStr.t(this, "محفوظ مسبقاً في Keepi")
            }
            Toast.makeText(this, msg, Toast.LENGTH_SHORT).show()
        } catch (e: Exception) {
            Toast.makeText(this, KStr.t(this, "تعذّر الحفظ"), Toast.LENGTH_SHORT).show()
        }
        finish()
    }
}
