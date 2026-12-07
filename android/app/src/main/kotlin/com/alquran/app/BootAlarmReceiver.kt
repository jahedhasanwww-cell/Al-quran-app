package com.alquran.app

import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent

class BootAlarmReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        val action = intent.action ?: return
        when (action) {
            Intent.ACTION_BOOT_COMPLETED,
            "android.intent.action.QUICKBOOT_POWERON",
            Intent.ACTION_MY_PACKAGE_REPLACED,
            Intent.ACTION_TIME_CHANGED,
            Intent.ACTION_TIMEZONE_CHANGED -> {
                AlarmStore.rescheduleAllOnBoot(context)
                try {
                    PrayerWidgetProvider.updateAllWidgets(context)
                } catch (_: Exception) {}
            }
        }
    }
}
