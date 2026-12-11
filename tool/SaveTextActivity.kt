package com.egyptweb.keepi

import android.app.Activity
import android.content.Intent
import android.net.Uri
import android.os.Build
import android.os.Bundle
import android.widget.Toast

/** تظهر في قائمة تحديد النص / المشاركة، وتحفظ مباشرة دون فتح التطبيق (نصوص وصور). */
class SaveTextActivity : Activity() {

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        try {
            val msg = if (intent?.type?.startsWith("image/") == true) saveSharedImage() else saveText()
            val ok = !msg.startsWith(KStr.t(this, "تعذّر الحفظ").take(4)) && !msg.startsWith("تعذّر")
            KeepiNotice.show(this, msg, ok)
        } catch (e: Exception) {
            KeepiNotice.show(this, KStr.t(this, "تعذّر الحفظ"), false)
        }
        finish()
    }

    private fun saveText(): String {
        val text = (intent?.getCharSequenceExtra(Intent.EXTRA_PROCESS_TEXT)
            ?: intent?.getCharSequenceExtra(Intent.EXTRA_TEXT)
            ?: intent?.dataString)?.toString()?.trim()
        if (text.isNullOrEmpty()) return KStr.t(this, "لا يوجد نص")
        return if (QuickSave.save(this, text)) KStr.t(this, "تم الحفظ في Keepi") else KStr.t(this, "محفوظ مسبقاً في Keepi")
    }

    private fun saveSharedImage(): String {
        val uris = ArrayList<Uri>()
        if (Intent.ACTION_SEND_MULTIPLE == intent.action) {
            val list = if (Build.VERSION.SDK_INT >= 33)
                intent.getParcelableArrayListExtra(Intent.EXTRA_STREAM, Uri::class.java)
            else
                @Suppress("DEPRECATION") intent.getParcelableArrayListExtra<Uri>(Intent.EXTRA_STREAM)
            if (list != null) uris.addAll(list)
        } else {
            val one: Uri? = if (Build.VERSION.SDK_INT >= 33)
                intent.getParcelableExtra(Intent.EXTRA_STREAM, Uri::class.java)
            else
                @Suppress("DEPRECATION") intent.getParcelableExtra(Intent.EXTRA_STREAM)
            if (one != null) uris.add(one)
        }
        if (uris.isEmpty()) return KStr.t(this, "لا توجد صورة")
        var ok = 0
        for (u in uris) if (QuickSave.saveImage(this, u)) ok++
        return when {
            ok == 0 -> KStr.t(this, "تعذّر حفظ الصورة")
            ok < uris.size -> KStr.t(this, "تم حفظ بعض الصور وتعذّر الباقي")
            uris.size == 1 -> KStr.t(this, "تم حفظ الصورة في Keepi")
            else -> KStr.t(this, "تم حفظ الصور في Keepi")
        }
    }
}
