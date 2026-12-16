package com.egyptweb.keepi

import android.app.Notification
import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.content.Context
import android.content.Intent
import android.content.pm.ServiceInfo
import android.graphics.Bitmap
import android.graphics.PixelFormat
import android.hardware.display.DisplayManager
import android.hardware.display.VirtualDisplay
import android.media.Image
import android.media.ImageReader
import android.media.projection.MediaProjection
import android.media.projection.MediaProjectionManager
import android.net.Uri
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.util.DisplayMetrics
import android.view.WindowManager
import android.widget.Toast
import java.io.File

/**
 * جلسة التقاط الشاشة (نسخة الـAPK المباشر فقط). بعد موافقة المستخدم على مربع النظام
 * تبقى الجلسة حيّة ما دام الزر العائم يعمل (بلا مهلة)، وتنتهي عند قفل الشاشة
 * (قيد أندرويد 14+)، أو بزر «إيقاف» في الإشعار، أو بإطفاء الزر العائم.
 * بين اللقطات يُفصل سطح البث فلا يُرسم شيء ولا تُستهلك البطارية.
 * اللقطة تُحفظ داخل تخزين Keepi فقط؛ لا إذن لقراءة الصور.
 */
class ScreenCaptureService : Service() {
    companion object {
        @Volatile var instance: ScreenCaptureService? = null
    }

    private val main = Handler(Looper.getMainLooper())
    private var projection: MediaProjection? = null
    private var display: VirtualDisplay? = null
    private var reader: ImageReader? = null
    private var held: Image? = null
    @Volatile private var frameSeq = 0
    private var w = 0
    private var h = 0
    private var busy = false
    private val pause = Runnable { pauseStream() }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        if (intent?.action == "STOP") {
            stopSelf()
            return START_NOT_STICKY
        }
        instance = this
        startAsForeground()
        val code = intent?.getIntExtra("code", 0) ?: 0
        val data: Intent? = if (Build.VERSION.SDK_INT >= 33)
            intent?.getParcelableExtra("data", Intent::class.java)
        else @Suppress("DEPRECATION") intent?.getParcelableExtra("data")
        if (data == null || !startProjection(code, data)) {
            toast("تعذّر حفظ لقطة الشاشة")
            stopSelf()
            return START_NOT_STICKY
        }
        if (intent?.getBooleanExtra("capture_now", false) == true) {
            main.postDelayed({ capture() }, 500)
        } else {
            main.postDelayed(pause, 1500)
        }
        return START_NOT_STICKY
    }

    private fun startAsForeground() {
        val id = 7712
        val chan = "keepi_capture"
        if (Build.VERSION.SDK_INT >= 26) {
            val nm = getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
            nm.createNotificationChannel(
                NotificationChannel(chan, "Keepi", NotificationManager.IMPORTANCE_LOW)
            )
        }
        val stop = PendingIntent.getService(
            this, 2,
            Intent(this, ScreenCaptureService::class.java).setAction("STOP"),
            PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
        )
        val b = if (Build.VERSION.SDK_INT >= 26) Notification.Builder(this, chan)
        else Notification.Builder(this)
        val n = b.setSmallIcon(R.drawable.ic_keepi_tile)
            .setContentTitle("Keepi")
            .setContentText(KStr.t(this, "التقاط الشاشة جاهز: المس الزر مرتين"))
            .setOngoing(true)
            .addAction(0, KStr.t(this, "إيقاف"), stop)
            .build()
        if (Build.VERSION.SDK_INT >= 29) {
            startForeground(id, n, ServiceInfo.FOREGROUND_SERVICE_TYPE_MEDIA_PROJECTION)
        } else {
            startForeground(id, n)
        }
    }

    private fun startProjection(code: Int, data: Intent): Boolean {
        return try {
            val mpm = getSystemService(Context.MEDIA_PROJECTION_SERVICE) as MediaProjectionManager
            val p = mpm.getMediaProjection(code, data) ?: return false
            projection = p
            // مطلوب من أندرويد 14 قبل إنشاء الشاشة الافتراضية
            p.registerCallback(object : MediaProjection.Callback() {
                override fun onStop() {
                    main.post { stopSelf() }
                }
            }, main)

            val metrics = DisplayMetrics()
            @Suppress("DEPRECATION")
            (getSystemService(Context.WINDOW_SERVICE) as WindowManager)
                .defaultDisplay.getRealMetrics(metrics)
            w = metrics.widthPixels
            h = metrics.heightPixels
            val r = ImageReader.newInstance(w, h, PixelFormat.RGBA_8888, 3)
            r.setOnImageAvailableListener({ rd ->
                try {
                    val img = rd.acquireLatestImage() ?: return@setOnImageAvailableListener
                    synchronized(this) {
                        held?.close()
                        held = img
                        frameSeq++
                    }
                } catch (_: Exception) {}
            }, main)
            reader = r
            display = p.createVirtualDisplay(
                "keepi-capture", w, h, metrics.densityDpi,
                DisplayManager.VIRTUAL_DISPLAY_FLAG_AUTO_MIRROR,
                r.surface, null, main
            )
            display != null
        } catch (e: Exception) {
            false
        }
    }

    /** يفصل سطح البث بين اللقطات (لا رسم ولا استهلاك)، ويُسقط الإطار القديم كي لا يُحفظ لاحقاً. */
    private fun pauseStream() {
        try { display?.surface = null } catch (_: Exception) {}
        synchronized(this) { try { held?.close() } catch (_: Exception) {}; held = null }
    }

    private fun resumeStream() {
        main.removeCallbacks(pause)
        try { reader?.let { display?.surface = it.surface } } catch (_: Exception) {}
    }

    private fun toast(ar: String) =
        KeepiNotice.show(this, KStr.t(this, ar), !ar.startsWith("تعذّر"))

    /** يلتقط الشاشة الآن: يُخفي النقطة لحظة، ينتظر إطاراً جديداً، يحفظ، ثم يُظهرها. */
    fun capture() {
        if (busy) return
        busy = true
        resumeStream()
        val bubble = FloatingBubbleService.instance
        bubble?.setHidden(true)
        val startSeq = frameSeq
        val t0 = System.currentTimeMillis()
        fun attempt() {
            val fresh = frameSeq != startSeq
            if (!fresh && System.currentTimeMillis() - t0 < 1500) {
                main.postDelayed({ attempt() }, 60)
                return
            }
            val bmp = if (fresh) grab() else null
            bubble?.setHidden(false)
            busy = false
            main.postDelayed(pause, 400)
            if (bmp == null) {
                toast("تعذّر حفظ لقطة الشاشة")
                return
            }
            Thread {
                var ok = false
                try {
                    val f = File(cacheDir, "cap_${System.currentTimeMillis()}.png")
                    f.outputStream().use { bmp.compress(Bitmap.CompressFormat.PNG, 100, it) }
                    ok = QuickSave.saveImage(this, Uri.fromFile(f))
                    f.delete()
                } catch (_: Exception) {}
                bmp.recycle()
                main.post {
                    toast(if (ok) "تم حفظ لقطة الشاشة" else "تعذّر حفظ لقطة الشاشة")
                }
            }.start()
        }
        main.postDelayed({ attempt() }, 120)
    }

    private fun grab(): Bitmap? = synchronized(this) {
        val img = held ?: return null
        try {
            val plane = img.planes[0]
            val pixelStride = plane.pixelStride
            val rowPadding = plane.rowStride - pixelStride * img.width
            val full = Bitmap.createBitmap(
                img.width + rowPadding / pixelStride, img.height, Bitmap.Config.ARGB_8888
            )
            full.copyPixelsFromBuffer(plane.buffer)
            if (rowPadding == 0) full
            else Bitmap.createBitmap(full, 0, 0, img.width, img.height).also { full.recycle() }
        } catch (e: Exception) {
            null
        }
    }

    override fun onDestroy() {
        if (instance === this) instance = null
        main.removeCallbacksAndMessages(null)
        FloatingBubbleService.instance?.setHidden(false)
        try { display?.release() } catch (_: Exception) {}
        try { reader?.setOnImageAvailableListener(null, null) } catch (_: Exception) {}
        synchronized(this) { try { held?.close() } catch (_: Exception) {}; held = null }
        try { reader?.close() } catch (_: Exception) {}
        try { projection?.stop() } catch (_: Exception) {}
        projection = null
        super.onDestroy()
    }
}
