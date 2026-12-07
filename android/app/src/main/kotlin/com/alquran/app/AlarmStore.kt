package com.alquran.app

import android.app.AlarmManager
import android.app.PendingIntent
import android.content.Context
import android.content.Intent
import android.os.Build
import org.json.JSONObject

object AlarmStore {
    private const val PREFS_NAME = "al_quran_alarm_store_v1"
    private const val KEY_PREFIX = "alarm_"
    private const val SILENT_PREFIX = "silent_"

    fun saveAndSchedulePrayer(
        context: Context,
        id: Int,
        title: String,
        body: String,
        triggerAtMillis: Long,
        azanKey: String,
        customPath: String?,
        stopLabel: String
    ) {
        if (triggerAtMillis <= System.currentTimeMillis()) return
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val json = JSONObject().apply {
            put("id", id)
            put("title", title)
            put("body", body)
            put("triggerAtMillis", triggerAtMillis)
            put("azanKey", azanKey)
            put("customPath", customPath ?: "")
            put("stopLabel", stopLabel)
        }
        prefs.edit().putString("$KEY_PREFIX$id", json.toString()).apply()
        schedulePrayerAlarmInternal(context, id, title, body, triggerAtMillis, azanKey, customPath, stopLabel)
    }

    fun cancelPrayer(context: Context, id: Int) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().remove("$KEY_PREFIX$id").apply()
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, PrayerAlarmReceiver::class.java)
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        alarmManager.cancel(pendingIntent)
    }

    fun scheduleNextDayOccurrence(context: Context, id: Int) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val raw = prefs.getString("$KEY_PREFIX$id", null) ?: return
        try {
            val json = JSONObject(raw)
            var nextMs = json.getLong("triggerAtMillis")
            val now = System.currentTimeMillis()
            val dayMs = 24L * 60L * 60L * 1000L
            while (nextMs <= now + 5000L) {
                nextMs += dayMs
            }
            json.put("triggerAtMillis", nextMs)
            prefs.edit().putString("$KEY_PREFIX$id", json.toString()).apply()
            val cp = json.optString("customPath", "")
            schedulePrayerAlarmInternal(
                context,
                id,
                json.optString("title", "Prayer Time"),
                json.optString("body", ""),
                nextMs,
                json.optString("azanKey", "default"),
                if (cp.isEmpty()) null else cp,
                json.optString("stopLabel", "Stop Azan")
            )
        } catch (_: Exception) {}
    }

    fun saveAndScheduleAutoSilent(
        context: Context,
        id: Int,
        startMillis: Long,
        durationMinutes: Int
    ) {
        if (startMillis <= System.currentTimeMillis() || durationMinutes <= 0) return
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val json = JSONObject().apply {
            put("id", id)
            put("startMillis", startMillis)
            put("durationMinutes", durationMinutes)
        }
        prefs.edit().putString("$SILENT_PREFIX$id", json.toString()).apply()
        scheduleSilentAlarmInternal(context, id, startMillis, durationMinutes)
    }

    fun cancelAutoSilent(context: Context, id: Int) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        prefs.edit().remove("$SILENT_PREFIX$id").apply()
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val startIntent = Intent(context, AutoSilentReceiver::class.java)
        val startPi = PendingIntent.getBroadcast(
            context,
            id,
            startIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        alarmManager.cancel(startPi)

        val endPi = PendingIntent.getBroadcast(
            context,
            id + 500,
            startIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        alarmManager.cancel(endPi)
    }

    fun rescheduleAllOnBoot(context: Context) {
        val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
        val all = prefs.all
        val now = System.currentTimeMillis()
        val dayMs = 24L * 60L * 60L * 1000L

        for ((k, v) in all) {
            val raw = v as? String ?: continue
            try {
                if (k.startsWith(KEY_PREFIX)) {
                    val json = JSONObject(raw)
                    val id = json.getInt("id")
                    var targetMs = json.getLong("triggerAtMillis")
                    while (targetMs <= now + 5000L) {
                        targetMs += dayMs
                    }
                    json.put("triggerAtMillis", targetMs)
                    prefs.edit().putString(k, json.toString()).apply()
                    val cp = json.optString("customPath", "")
                    schedulePrayerAlarmInternal(
                        context,
                        id,
                        json.optString("title", "Prayer Time"),
                        json.optString("body", ""),
                        targetMs,
                        json.optString("azanKey", "default"),
                        if (cp.isEmpty()) null else cp,
                        json.optString("stopLabel", "Stop Azan")
                    )
                } else if (k.startsWith(SILENT_PREFIX)) {
                    val json = JSONObject(raw)
                    val id = json.getInt("id")
                    var startMs = json.getLong("startMillis")
                    val durMin = json.optInt("durationMinutes", 15)
                    while (startMs <= now + 5000L) {
                        startMs += dayMs
                    }
                    json.put("startMillis", startMs)
                    prefs.edit().putString(k, json.toString()).apply()
                    scheduleSilentAlarmInternal(context, id, startMs, durMin)
                }
            } catch (_: Exception) {}
        }
    }

    private fun schedulePrayerAlarmInternal(
        context: Context,
        id: Int,
        title: String,
        body: String,
        triggerAtMillis: Long,
        azanKey: String,
        customPath: String?,
        stopLabel: String
    ) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, PrayerAlarmReceiver::class.java).apply {
            putExtra("id", id)
            putExtra("title", title)
            putExtra("body", body)
            putExtra("azanKey", azanKey)
            putExtra("customPath", customPath)
            putExtra("stopLabel", stopLabel)
        }
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
        val showIntent = PendingIntent.getActivity(
            context,
            id + 9000,
            launchIntent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )

        try {
            val alarmClockInfo = AlarmManager.AlarmClockInfo(triggerAtMillis, showIntent)
            alarmManager.setAlarmClock(alarmClockInfo, pendingIntent)
        } catch (_: Exception) {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
                } else {
                    alarmManager.setExact(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
                }
            } catch (_: Exception) {
                try {
                    if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                        alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
                    } else {
                        alarmManager.set(AlarmManager.RTC_WAKEUP, triggerAtMillis, pendingIntent)
                    }
                } catch (_: Exception) {}
            }
        }
    }

    fun scheduleSilentAlarmInternal(
        context: Context,
        id: Int,
        startMillis: Long,
        durationMinutes: Int
    ) {
        val alarmManager = context.getSystemService(Context.ALARM_SERVICE) as AlarmManager
        val intent = Intent(context, AutoSilentReceiver::class.java).apply {
            action = AutoSilentReceiver.ACTION_ENABLE_SILENT
            putExtra("id", id)
            putExtra("durationMinutes", durationMinutes)
        }
        val pendingIntent = PendingIntent.getBroadcast(
            context,
            id,
            intent,
            PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
        )
        try {
            if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                alarmManager.setExactAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, startMillis, pendingIntent)
            } else {
                alarmManager.setExact(AlarmManager.RTC_WAKEUP, startMillis, pendingIntent)
            }
        } catch (_: Exception) {
            try {
                if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.M) {
                    alarmManager.setAndAllowWhileIdle(AlarmManager.RTC_WAKEUP, startMillis, pendingIntent)
                } else {
                    alarmManager.set(AlarmManager.RTC_WAKEUP, startMillis, pendingIntent)
                }
            } catch (_: Exception) {}
        }
    }
}
