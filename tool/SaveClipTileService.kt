package com.egyptweb.keepi

import android.app.PendingIntent
import android.content.Intent
import android.os.Build
import android.service.quicksettings.Tile
import android.widget.Toast
import android.service.quicksettings.TileService

/** زر في لوحة الإعدادات السريعة: يحفظ ما في الحافظة بضغطة واحدة. */
class SaveClipTileService : TileService() {

    override fun onStartListening() {
        qsTile?.apply {
            state = Tile.STATE_INACTIVE
            label = "Keepi"
            updateTile()
        }
    }

    override fun onClick() {
        try {
            launch()
        } catch (e: Exception) {
            Toast.makeText(this, KStr.t(this, "Keepi: تعذّر التشغيل من هذا الزر، استخدم اختصار الأيقونة"), Toast.LENGTH_LONG).show()
        }
    }

    private fun launch() {
        val intent = Intent(this, ClipboardSaveActivity::class.java)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        if (Build.VERSION.SDK_INT >= 34) {
            val pi = PendingIntent.getActivity(
                this, 0, intent,
                PendingIntent.FLAG_IMMUTABLE or PendingIntent.FLAG_UPDATE_CURRENT
            )
            startActivityAndCollapse(pi)
        } else {
            @Suppress("DEPRECATION")
            startActivityAndCollapse(intent)
        }
    }
}
