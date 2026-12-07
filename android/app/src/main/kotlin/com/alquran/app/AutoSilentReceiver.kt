package com.alquran.app

import android.app.AlarmManager
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.media.AudioManager
import android.os.Build

class AutoSilentReceiver : BroadcastReceiver() {

    companion object {
        const val ACTION_ENABLE_SILENT = "com.alquran.app.ACTION_ENABLE_SILENT"
        const val ACTION_RESTORE_RINGER = "com.alquran.app.ACTION_RESTORE_RINGER"
        private const val PREFS_NAME = "al_quran_auto_silent_prefs"
    }

    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M && !nm.isNotificationPolicyAccessGranted) {
            return
        }

        val audioManager = context.getSystemService(Context.AUDIO_SERVICE) as AudioManager
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)

        if (action == ACTION_ENABLE_SILENT) {
            val id = intent.getIntExtra("id", 401)
            val durationMinutes = intent.getIntExtra("durationMinutes", 15).coerceIn(5, 60)

            try {
                // Save current ringer mode only if not already silenced by us
                if (!prefs.getBoolean("isSilencedByApp", false)) {
                    prefs.edit()
                        .putInt("prevRingerMode", audioManager.ringerMode)
                        .putBoolean("isSilencedByApp", true)
                        .apply()
                }
                audioManager.ringerMode = AudioManager.RINGER_MODE_SILENT
            } catch (_: Exception) {}

            // Schedule restore alarm after durationMinutes
            val restoreAt = System.currentTimeMillis() + durationMinutes * 60L * 1000L
            val restoreIntent = Intent(context, AutoSilentReceiver::class.java).apply {
                this.action = ACTION_RESTORE_RINGER
                putExtra("id", id)
            }
            val restorePi = PendingIntent.getBroadcast(
                context,
                id + 500,
                restoreIntent,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
            )
            val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, restoreAt, restorePi)
                } else {
                    alarmManager.setExact(AlarmManager.RTC_WAKEUP, restoreAt, restorePi)
                }
            } catch (_: Exception) {
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, restoreAt, restorePi)
                    } else {
                        alarmManager.set(AlarmManager.RTC_WAKEUP, restoreAt, restorePi)
                    }
                } catch (_: Exception) {}
            }
        } else if (action == ACTION_RESTORE_RINGER) {
            if (prefs.getBoolean("isSilencedByApp", false)) {
                val prevMode = prefs.getInt("prevRingerMode", AudioManager.RINGER_MODE_NORMAL)
                try {
                    audioManager.ringerMode = prevMode
                } catch (_: Exception) {}
                prefs.edit().putBoolean("isSilencedByApp", false).apply()
            }
        }
    }
}
