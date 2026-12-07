package com.alquran.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.ComponentName
import android.content.Context
import android.graphics.Color
import android.view.View
import android.widget.RemoteViews

class PrayerWidgetProvider : AppWidgetProvider() {

    override fun onUpdate(
        context: Context,
        appWidgetManager: AppWidgetManager,
        appWidgetIds: IntArray
    ) {
        for (appWidgetId in appWidgetIds) {
            updateAppWidget(context, appWidgetManager, appWidgetId)
        }
    }

    companion object {
        const val PREFS_NAME = "prayer_widget_prefs"

        fun updateAllWidgets(context: Context) {
            val manager = AppWidgetManager.getInstance(context)
            val ids = manager.getAppWidgetIds(
                ComponentName(context, PrayerWidgetProvider::class.java)
            )
            for (id in ids) {
                updateAppWidget(context, manager, id)
            }
        }

        private fun toBanglaDigits(input: String): String {
            val bn = charArrayOf('০', '১', '২', '৩', '৪', '৫', '৬', '৭', '৮', '৯')
            val sb = StringBuilder(input.length)
            for (ch in input) {
                if (ch in '0'..'9') sb.append(bn[ch - '0']) else sb.append(ch)
            }
            return sb.toString()
        }

        fun updateAppWidget(
            context: Context,
            appWidgetManager: AppWidgetManager,
            appWidgetId: Int
        ) {
            val prefs = context.getSharedPreferences(PREFS_NAME, Context.MODE_PRIVATE)
            val isEn = prefs.getBoolean("isEn", false)
            val hijri = prefs.getString("hijri", if (isEn) "Al-Quran" else "আল-কুরআন") ?: "Al-Quran"
            val sunrise = prefs.getString("sunrise", "--:--") ?: "--:--"

            val fajrStr = prefs.getString("fajrStr", "--:--") ?: "--:--"
            val dhuhrStr = prefs.getString("dhuhrStr", "--:--") ?: "--:--"
            val asrStr = prefs.getString("asrStr", "--:--") ?: "--:--"
            val maghribStr = prefs.getString("maghribStr", "--:--") ?: "--:--"
            val ishaStr = prefs.getString("ishaStr", "--:--") ?: "--:--"

            val fajrMs = prefs.getLong("fajrMs", 0L)
            val dhuhrMs = prefs.getLong("dhuhrMs", 0L)
            val asrMs = prefs.getLong("asrMs", 0L)
            val maghribMs = prefs.getLong("maghribMs", 0L)
            val ishaMs = prefs.getLong("ishaMs", 0L)

            val views = RemoteViews(context.packageName, R.layout.prayer_widget)

            views.setTextViewText(R.id.widget_hijri_date, hijri)
            views.setTextViewText(
                R.id.widget_sunrise,
                if (isEn) "☀ $sunrise" else "☀ সূর্যোদয় ${toBanglaDigits(sunrise)}"
            )

            views.setTextViewText(R.id.lbl_fajr, if (isEn) "Fajr" else "ফজর")
            views.setTextViewText(R.id.lbl_dhuhr, if (isEn) "Dhuhr" else "যোহর")
            views.setTextViewText(R.id.lbl_asr, if (isEn) "Asr" else "আসর")
            views.setTextViewText(R.id.lbl_maghrib, if (isEn) "Maghrib" else "মাগরিব")
            views.setTextViewText(R.id.lbl_isha, if (isEn) "Isha" else "এশা")

            views.setTextViewText(R.id.time_fajr, if (isEn) fajrStr else toBanglaDigits(fajrStr))
            views.setTextViewText(R.id.time_dhuhr, if (isEn) dhuhrStr else toBanglaDigits(dhuhrStr))
            views.setTextViewText(R.id.time_asr, if (isEn) asrStr else toBanglaDigits(asrStr))
            views.setTextViewText(R.id.time_maghrib, if (isEn) maghribStr else toBanglaDigits(maghribStr))
            views.setTextViewText(R.id.time_isha, if (isEn) ishaStr else toBanglaDigits(ishaStr))

            // Determine BOTH current active prayer (for top golden bar + glow) AND next prayer (for countdown)
            val now = System.currentTimeMillis()
            val times = longArrayOf(fajrMs, dhuhrMs, asrMs, maghribMs, ishaMs)
            val namesEn = arrayOf("Fajr", "Dhuhr", "Asr", "Maghrib", "Isha")
            val namesBn = arrayOf("ফজর", "যোহর", "আসর", "মাগরিব", "এশা")
            val cols = intArrayOf(R.id.col_fajr, R.id.col_dhuhr, R.id.col_asr, R.id.col_maghrib, R.id.col_isha)
            val bars = intArrayOf(R.id.bar_fajr, R.id.bar_dhuhr, R.id.bar_asr, R.id.bar_maghrib, R.id.bar_isha)
            val lbls = intArrayOf(R.id.lbl_fajr, R.id.lbl_dhuhr, R.id.lbl_asr, R.id.lbl_maghrib, R.id.lbl_isha)
            val timeViews = intArrayOf(R.id.time_fajr, R.id.time_dhuhr, R.id.time_asr, R.id.time_maghrib, R.id.time_isha)

            var currentIdx = -1
            var nextIdx = 0
            var nextMs = 0L

            if (fajrMs > 0L) {
                // Find the next prayer
                var foundNext = false
                for (i in times.indices) {
                    if (times[i] > now) {
                        nextIdx = i
                        nextMs = times[i]
                        foundNext = true
                        break
                    }
                }
                if (!foundNext) {
                    // Past today's Isha -> current is Isha (4), next is tomorrow's Fajr (0)
                    currentIdx = 4
                    nextIdx = 0
                    nextMs = fajrMs + 24L * 60L * 60L * 1000L
                } else {
                    // Current active prayer is the one right before nextIdx (wraps from Fajr(0) -> Isha(4))
                    currentIdx = if (nextIdx == 0) 4 else nextIdx - 1
                }
            }

            // Apply glowing top bar (দাগ) + highlight pill to the CURRENT active prayer!
            val activeLabelColor = Color.parseColor("#FBBF24")
            val inactiveLabelColor = Color.parseColor("#CBD5E1")
            val activeTimeColor = Color.parseColor("#FFFFFF")
            val inactiveTimeColor = Color.parseColor("#E2E8F0")

            for (i in cols.indices) {
                val isCurrent = (i == currentIdx)
                views.setViewVisibility(bars[i], if (isCurrent) View.VISIBLE else View.INVISIBLE)
                views.setInt(
                    cols[i],
                    "setBackgroundResource",
                    if (isCurrent) R.drawable.widget_active_pill else 0
                )
                views.setTextColor(lbls[i], if (isCurrent) activeLabelColor else inactiveLabelColor)
                views.setTextColor(timeViews[i], if (isCurrent) activeTimeColor else inactiveTimeColor)
            }

            if (nextMs > now && currentIdx >= 0) {
                val diffMin = ((nextMs - now) / 60000L).coerceAtLeast(1L)
                val hrs = diffMin / 60L
                val mins = diffMin % 60L
                val curName = if (isEn) namesEn[currentIdx] else namesBn[currentIdx]
                val nxtName = if (isEn) namesEn[nextIdx] else namesBn[nextIdx]

                val countdownText = if (isEn) {
                    val left = if (hrs > 0) "${hrs}h ${mins}m" else "${mins}m"
                    "Now: $curName  •  $nxtName in $left"
                } else {
                    val left = if (hrs > 0) "${toBanglaDigits(hrs.toString())} ঘ. ${toBanglaDigits(mins.toString())} মি." else "${toBanglaDigits(mins.toString())} মি."
                    "চলছে: $curName  •  $nxtName বাকি $left"
                }
                views.setTextViewText(R.id.widget_countdown, countdownText)
            } else {
                views.setTextViewText(
                    R.id.widget_countdown,
                    if (isEn) "Tap to open Al-Quran" else "সময় আপডেট করতে অ্যাপ খুলুন"
                )
            }

            val launchIntent = context.packageManager.getLaunchIntentForPackage(context.packageName)
            if (launchIntent != null) {
                val pendingIntent = PendingIntent.getActivity(
                    context,
                    0,
                    launchIntent,
                    PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE
                )
                views.setOnClickPendingIntent(R.id.widget_root, pendingIntent)
            }

            appWidgetManager.updateAppWidget(appWidgetId, views)
        }
    }
}
