package com.getaddicted.app

import android.app.PendingIntent
import android.appwidget.AppWidgetManager
import android.appwidget.AppWidgetProvider
import android.content.Context
import android.content.Intent
import android.widget.RemoteViews
import java.util.Calendar

/**
 * Homescreen-Widget "Heute".
 *
 * Liest nur den kleinen Stand, den die App nach jeder Sammlung in die
 * SharedPreferences "widget" schreibt (UsageCollector.updateWidget im
 * Plugin). Die verschlüsselte Datenbank wird hier nicht geöffnet.
 */
class TodayWidget : AppWidgetProvider() {

    override fun onUpdate(context: Context, manager: AppWidgetManager, ids: IntArray) {
        val p = context.getSharedPreferences("widget", Context.MODE_PRIVATE)
        val now = Calendar.getInstance()
        val today = now.get(Calendar.YEAR) * 10000 +
            (now.get(Calendar.MONTH) + 1) * 100 +
            now.get(Calendar.DAY_OF_MONTH)
        // Stand von gestern? Dann ist heute noch nichts gezählt
        val fresh = p.getInt("dayKey", 0) == today

        // Design aus dem Shop: Hintergrund und (bei "Hell") dunkle Schrift
        val style = p.getString("style", "classic") ?: "classic"
        val layout = if (style == "light") R.layout.widget_today_light else R.layout.widget_today
        val background = when (style) {
            "light" -> R.drawable.widget_background_light
            "dark" -> R.drawable.widget_background_dark
            "sunset" -> R.drawable.widget_background_sunset
            "rainbow" -> R.drawable.widget_background_rainbow
            else -> R.drawable.widget_background
        }
        // Serie und Cookies, z. B. "🔥 5  🍪 450"
        val streak = p.getInt("streak", 0)
        val cookies = p.getInt("cookies", 0)
        val extra = listOfNotNull(
            if (streak > 0) "\uD83D\uDD25 $streak" else null,
            "\uD83C\uDF6A $cookies",
        ).joinToString("  ")

        for (id in ids) {
            val v = RemoteViews(context.packageName, layout)
            v.setInt(R.id.widget_root, "setBackgroundResource", background)
            v.setTextViewText(R.id.widget_extra, extra)
            v.setTextViewText(R.id.widget_time, if (fresh) p.getString("time", "0 min") else "0 min")
            val level = p.getInt("level", 1)
            v.setTextViewText(R.id.widget_level, if (level >= 100) "Level MAX" else "Level $level")
            v.setProgressBar(R.id.widget_progress, 100, p.getInt("progress", 0), false)
            val sub = if (fresh) p.getString("sub", null) else null
            v.setTextViewText(R.id.widget_sub, sub ?: "Noch keine Nutzung heute")

            // Antippen öffnet die App
            val open = PendingIntent.getActivity(
                context,
                0,
                Intent(context, MainActivity::class.java).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK),
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
            v.setOnClickPendingIntent(R.id.widget_root, open)
            manager.updateAppWidget(id, v)
        }
    }
}
