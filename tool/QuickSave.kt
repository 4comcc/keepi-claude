package com.egyptweb.keepi

import android.content.Context
import android.net.Uri
import android.webkit.MimeTypeMap
import java.io.File
import org.json.JSONArray
import org.json.JSONObject
import java.text.SimpleDateFormat
import java.util.Date
import java.util.Locale
import java.util.TimeZone

/** يكتب مباشرة في نفس تخزين تطبيق Flutter (shared_preferences). يرجع true إن أُضيف عنصر جديد. */
object QuickSave {
    private val urlRe = Regex("https?://\\S+")
    private val videoRes = listOf(
        Regex("https?://(?:[\\w-]+\\.)*(?:youtube\\.com|youtu\\.be|tiktok\\.com|vimeo\\.com|dailymotion\\.com|twitch\\.tv|fb\\.watch)(?:[/?#]\\S*)?", RegexOption.IGNORE_CASE),
        Regex("https?://(?:[\\w-]+\\.)*instagram\\.com/(?:reels?|tv|p)/\\S*", RegexOption.IGNORE_CASE),
        Regex("https?://(?:[\\w-]+\\.)*facebook\\.com/(?:watch|reel|share/[vr]|[^\\s/]+/videos)\\S*", RegexOption.IGNORE_CASE),
    )

    /** مفتاح رسالة الحفظ حسب نوع المحفوظ (نفس منطق التطبيق: فيديو، رابط، نص). */
    fun savedKey(text: String): String {
        val t = text.trim()
        if (urlRe.findAll(t).any { m -> videoRes.any { it.matches(m.value) || it.containsMatchIn(m.value) } })
            return "تم حفظ رابط الفيديو"
        if (Regex("^https?://\\S+$").matches(t)) return "تم حفظ الرابط"
        return "تم حفظ النص"
    }

    fun save(context: Context, text: String): Boolean {
        // رابط عودة تسجيل الدخول ليس محتوى للحفظ.
        if (text.trim().lowercase().startsWith("io.supabase.keepi://")) return false
        val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
        val raw = prefs.getString("flutter.items_v1", null)
        val old = if (raw.isNullOrEmpty()) JSONArray() else JSONArray(raw)

        for (i in 0 until old.length()) {
            if (old.getJSONObject(i).optString("content") == text) return false
        }

        val isLink = Regex("^https?://\\S+$").matches(text)
        val fmt = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US)
        fmt.timeZone = TimeZone.getTimeZone("UTC")

        val item = JSONObject()
            .put("id", (System.currentTimeMillis() * 1000).toString())
            .put("type", if (isLink) "link" else "text")
            .put("content", text)
            .put("createdAt", fmt.format(Date()))
            .put("pinned", false)

        val out = JSONArray()
        out.put(item)
        for (i in 0 until old.length()) out.put(old.get(i))
        prefs.edit().putString("flutter.items_v1", out.toString()).commit()
        FloatingBubbleService.instance?.flash()
        return true
    }

    private var seq = 0L

    /** ينسخ صورة (من Uri) إلى مجلد صور التطبيق ويضيفها كعنصر. يرجع false عند أي فشل دون ترك ملف ناقص. */
    @Synchronized
    fun saveImage(context: Context, uri: Uri): Boolean {
        var target: File? = null
        try {
            val mime = context.contentResolver.getType(uri)
            val ext = MimeTypeMap.getSingleton().getExtensionFromMimeType(mime)
                ?.takeIf { it.isNotEmpty() } ?: "png"
            val dir = File(context.getDir("flutter", Context.MODE_PRIVATE), "images")
            dir.mkdirs()
            val stamp = System.currentTimeMillis() * 1000 + (seq++ % 1000)
            val name = "$stamp.$ext"
            target = File(dir, name)
            val input = context.contentResolver.openInputStream(uri) ?: return false
            input.use { ins -> target.outputStream().use { out -> ins.copyTo(out) } }
            if (!target.exists() || target.length() == 0L) {
                target.delete()
                return false
            }

            val prefs = context.getSharedPreferences("FlutterSharedPreferences", Context.MODE_PRIVATE)
            val raw = prefs.getString("flutter.items_v1", null)
            val old = if (raw.isNullOrEmpty()) JSONArray() else JSONArray(raw)
            val fmt = SimpleDateFormat("yyyy-MM-dd'T'HH:mm:ss.SSS'Z'", Locale.US)
            fmt.timeZone = TimeZone.getTimeZone("UTC")
            val item = JSONObject()
                .put("id", (stamp + 500).toString())
                .put("type", "image")
                .put("content", name)
                .put("createdAt", fmt.format(Date()))
                .put("pinned", false)
            val out = JSONArray()
            out.put(item)
            for (i in 0 until old.length()) out.put(old.get(i))
            prefs.edit().putString("flutter.items_v1", out.toString()).commit()
            context.getSharedPreferences("keepi_native", Context.MODE_PRIVATE).edit()
                .putLong("last_image_saved_sec", System.currentTimeMillis() / 1000).apply()
            // نسخة في معرض الهاتف إن فعّلها المستخدم (في الخلفية حتى لا يتأخر التأكيد).
            val saved = target
            Thread { GalleryCopy.copyIfEnabled(context.applicationContext, saved) }.start()
            FloatingBubbleService.instance?.let {
                it.clearAlert()
                it.flash()
            }
            return true
        } catch (e: Exception) {
            try { target?.delete() } catch (_: Exception) {}
            return false
        }
    }
}
