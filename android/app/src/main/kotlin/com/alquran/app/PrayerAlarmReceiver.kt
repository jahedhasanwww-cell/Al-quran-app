package com.alquran.app

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.media.AudioAttributes
import android.media.MediaPlayer
import android.media.RingtoneManager
import android.net.Uri
import android.os.Build
import android.os.PowerManager
import java.io.File

object AzanPlayerManager {
    private var mediaPlayer: MediaPlayer? = null
    private var wakeLock: PowerManager.WakeLock? = null
    private var hardwareButtonReceiver: BroadcastReceiver? = null
    private var appContextRef: Context? = null
    private var activeNotifId: Int = -1
    private var startedAtMillis: Long = 0L

    fun isPlaying(): Boolean {
        return try {
            mediaPlayer?.isPlaying == true
        } catch (_: Exception) {
            false
        }
    }

    private fun getAzanUrl(azanKey: String): String? {
        return when (azanKey) {
            "makkah" -> "https://www.islamcan.com/audio/adhan/azan1.mp3"
            "madinah" -> "https://www.islamcan.com/audio/adhan/azan2.mp3"
            "mishary" -> "https://www.islamcan.com/audio/adhan/azan3.mp3"
            else -> null
        }
    }

    fun playFullAzan(context: Context, azanKey: String, customPath: String?, notifId: Int = -1) {
        stop()
        val appCtx = context.applicationContext
        appContextRef = appCtx
        activeNotifId = notifId
        startedAtMillis = System.currentTimeMillis()

        acquireWakeLock(appCtx)

        try {
            val mp = MediaPlayer()
            mp.setAudioAttributes(
                AudioAttributes.Builder()
                    .setUsage(AudioAttributes.USAGE_ALARM)
                    .setContentType(AudioAttributes.CONTENT_TYPE_MUSIC)
                    .build()
            )

            var sourceSet = false
            var isAsyncUrl = false

            if (azanKey == "custom" && !customPath.isNullOrEmpty()) {
                val file = File(customPath)
                if (file.exists()) {
                    mp.setDataSource(file.absolutePath)
                    sourceSet = true
                }
            }

            if (!sourceSet && azanKey != "default") {
                val cachedFile = File(appCtx.filesDir, "azan_$azanKey.mp3")
                if (cachedFile.exists() && cachedFile.length() > 1000L) {
                    mp.setDataSource(cachedFile.absolutePath)
                    sourceSet = true
                }
            }

            if (!sourceSet && azanKey != "default") {
                val resId = appCtx.resources.getIdentifier("azan_$azanKey", "raw", appCtx.packageName)
                if (resId != 0) {
                    val uri = Uri.parse("android.resource://${appCtx.packageName}/$resId")
                    mp.setDataSource(appCtx, uri)
                    sourceSet = true
                }
            }

            if (!sourceSet && azanKey != "default") {
                val url = getAzanUrl(azanKey)
                if (url != null) {
                    mp.setDataSource(url)
                    sourceSet = true
                    isAsyncUrl = true
                }
            }

            if (!sourceSet) {
                val defaultUri = RingtoneManager.getDefaultUri(RingtoneManager.TYPE_NOTIFICATION)
                    ?: RingtoneManager.getDefaultUri(RingtoneManager.TYPE_ALARM)
                if (defaultUri != null) {
                    mp.setDataSource(appCtx, defaultUri)
                    sourceSet = true
                }
            }

            if (sourceSet) {
                mp.setOnCompletionListener { stop() }
                mp.setOnErrorListener { _, _, _ ->
                    stop()
                    true
                }
                mediaPlayer = mp
                registerHardwareButtonReceiver(appCtx)

                if (isAsyncUrl) {
                    mp.setOnPreparedListener {
                        startedAtMillis = System.currentTimeMillis()
                        it.start()
                    }
                    mp.prepareAsync()
                } else {
                    mp.prepare()
                    mp.start()
                }
            } else {
                mp.release()
                releaseWakeLock()
            }
        } catch (_: Exception) {
            stop()
        }
    }

    private fun registerHardwareButtonReceiver(appCtx: Context) {
        unregisterHardwareButtonReceiver()
        val receiver = object : BroadcastReceiver() {
            override fun onReceive(ctx: Context, intent: Intent) {
                val action = intent.action ?: return
                // Ignore any system broadcast firing within the first 500ms of alarm launch
                if (System.currentTimeMillis() - startedAtMillis < 500L) return

                when (action) {
                    "android.media.VOLUME_CHANGED_ACTION",
                    Intent.ACTION_SCREEN_OFF,
                    Intent.ACTION_SCREEN_ON,
                    Intent.ACTION_USER_PRESENT,
                    Intent.ACTION_CLOSE_SYSTEM_DIALOGS -> {
                        stopAndDismissNotification(ctx)
                    }
                }
            }
        }

        val filter = IntentFilter().apply {
            addAction("android.media.VOLUME_CHANGED_ACTION")
            addAction(Intent.ACTION_SCREEN_OFF)
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_USER_PRESENT)
            @Suppress("DEPRECATION")
            addAction(Intent.ACTION_CLOSE_SYSTEM_DIALOGS)
        }

        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                appCtx.registerReceiver(receiver, filter, Context.RECEIVER_EXPORTED)
            } else {
                appCtx.registerReceiver(receiver, filter)
            }
            hardwareButtonReceiver = receiver
        } catch (_: Exception) {}
    }

    private fun unregisterHardwareButtonReceiver() {
        val receiver = hardwareButtonReceiver ?: return
        val ctx = appContextRef
        hardwareButtonReceiver = null
        try {
            ctx?.unregisterReceiver(receiver)
        } catch (_: Exception) {}
    }

    private fun acquireWakeLock(appCtx: Context) {
        releaseWakeLock()
        try {
            val pm = appCtx.getSystemService(Context.POWER_SERVICE) as PowerManager
            val wl = pm.newWakeLock(PowerManager.PARTIAL_WAKE_LOCK, "AlQuran::AzanWakeLock")
            wl.acquire(4L * 60L * 1000L)
            wakeLock = wl
        } catch (_: Exception) {}
    }

    private fun releaseWakeLock() {
        try {
            if (wakeLock?.isHeld == true) {
                wakeLock?.release()
            }
        } catch (_: Exception) {}
        wakeLock = null
    }

    fun stopAndDismissNotification(context: Context? = null) {
        val idToCancel = activeNotifId
        val ctx = context ?: appContextRef
        stop()
        if (ctx != null && idToCancel > 0) {
            try {
                val nm = ctx.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
                nm.cancel(idToCancel)
            } catch (_: Exception) {}
        }
    }

    fun stop() {
        unregisterHardwareButtonReceiver()
        try {
            mediaPlayer?.stop()
        } catch (_: Exception) {}
        try {
            mediaPlayer?.release()
        } catch (_: Exception) {}
        mediaPlayer = null
        activeNotifId = -1
        releaseWakeLock()
    }
}

class AzanStopReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        AzanPlayerManager.stop()
        val notifId = intent.getIntExtra("id", 1001)
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        nm.cancel(notifId)
    }
}

class PrayerAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val prayerName = intent.getStringExtra("title") ?: "নামাজের সময়"
        val body = intent.getStringExtra("body") ?: "নামাজের ওয়াক্ত শুরু হয়েছে।"
        val azanKey = intent.getStringExtra("azanKey") ?: "default"
        val customPath = intent.getStringExtra("customPath")
        val stopLabel = intent.getStringExtra("stopLabel") ?: "Stop Azan"
        val notifId = intent.getIntExtra("id", 1001)

        // Update Home/Lock screen widget immediately so current prayer highlight shifts right on time!
        try {
            PrayerWidgetProvider.updateAllWidgets(context)
        } catch (_: Exception) {}

        if (notifId != 9999) {
            AlarmStore.scheduleNextDayOccurrence(context, notifId)
        }
        AzanPlayerManager.playFullAzan(context, azanKey, customPath, notifId)

        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val channelId = "prayer_azan_full_channel"

        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val channel = NotificationChannel(
                channelId,
                "Prayer Time Azan",
                NotificationManager.IMPORTANCE_HIGH
            ).apply {
                description = "Prayer time notification with full Azan audio"
                setSound(null, null)
                enableVibration(true)
            }
            nm.createNotificationChannel(channel)
        }

        val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
        val contentPendingIntent = PendingIntent.getActivity(
            context,
            notifId,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val stopIntent = Intent(context, AzanStopReceiver::class.java).apply {
            putExtra("id", notifId)
        }
        val stopPendingIntent = PendingIntent.getBroadcast(
            context,
            notifId + 5000,
            stopIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val builder = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            android.app.Notification.Builder(context, channelId)
        } else {
            @Suppress("DEPRECATION")
            android.app.Notification.Builder(context)
        }

        val notification = builder
            .setSmallIcon(R.mipmap.ic_launcher)
            .setContentTitle(prayerName)
            .setContentText(body)
            .setAutoCancel(true)
            .setContentIntent(contentPendingIntent)
            .setDeleteIntent(stopPendingIntent)
            .addAction(
                android.app.Notification.Action.Builder(
                    null,
                    stopLabel,
                    stopPendingIntent
                ).build()
            )
            .build()

        nm.notify(notifId, notification)
    }
}
