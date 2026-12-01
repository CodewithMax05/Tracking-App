package com.codewithmax.usage_collector

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat

/**
 * Einfache Benachrichtigungen (z. B. "Tageslimit erreicht"). Funktioniert
 * auch aus dem Hintergrund-Job, weil das Plugin dort mit registriert wird.
 */
class Notifier(private val context: Context) {

    private companion object {
        const val CHANNEL = "limits"
    }

    fun enabled(): Boolean = NotificationManagerCompat.from(context).areNotificationsEnabled()

    fun show(id: Int, title: String, text: String) {
        if (!enabled()) return
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL, "Tageslimits", NotificationManager.IMPORTANCE_DEFAULT)
                    .apply { description = "Hinweis, wenn eine App ihr Tageslimit erreicht" }
            )
        }
        // Antippen öffnet die App
        val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
        val pending = launch?.let {
            PendingIntent.getActivity(
                context, 0, it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
        val n = NotificationCompat.Builder(context, CHANNEL)
            .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
            .setContentTitle(title)
            .setContentText(text)
            .setContentIntent(pending)
            .setAutoCancel(true)
            // Auf dem Sperrbildschirm keine App-Namen zeigen
            .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
            .setPublicVersion(
                NotificationCompat.Builder(context, CHANNEL)
                    .setSmallIcon(android.R.drawable.ic_lock_idle_alarm)
                    .setContentTitle("Tageslimit erreicht")
                    .build()
            )
            .build()
        try {
            nm.notify(id, n)
        } catch (e: SecurityException) {
            // Berechtigung wurde zwischendurch entzogen
        }
    }
}
