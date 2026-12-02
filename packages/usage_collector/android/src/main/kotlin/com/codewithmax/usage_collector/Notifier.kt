package com.codewithmax.usage_collector

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.content.Context
import android.graphics.Bitmap
import android.graphics.Canvas
import android.graphics.Paint
import android.graphics.Path
import android.os.Build
import androidx.core.app.NotificationCompat
import androidx.core.app.NotificationManagerCompat
import kotlin.math.cos
import kotlin.math.sin

/**
 * Benachrichtigungen der App (Erfolge, Level, Tageslimits, goldene Stunde).
 * Funktioniert auch aus dem Hintergrund-Job, weil das Plugin dort mit
 * registriert wird.
 *
 * Aussehen: eigenes Statusleisten-Symbol, Akzentfarbe, großes Bild in
 * Keks-Form mit Emoji, langer Text ausklappbar.
 */
class Notifier(private val context: Context) {

    private companion object {
        /** Kanal-ID → (Name, Beschreibung, Wichtigkeit) */
        val CHANNELS = mapOf(
            "achievements" to Triple("Erfolge & Level", "Neue Erfolge zum Abholen und Level-Aufstiege", NotificationManager.IMPORTANCE_DEFAULT),
            "rewards" to Triple("Cookies & goldene Stunde", "Wenn es gerade doppelte Cookies gibt", NotificationManager.IMPORTANCE_DEFAULT),
            "limits" to Triple("Tageslimits", "Hinweis, wenn ein Tageslimit erreicht ist", NotificationManager.IMPORTANCE_DEFAULT),
        )
        const val EXTRA_TAB = "getaddicted.tab"
    }

    fun enabled(): Boolean = NotificationManagerCompat.from(context).areNotificationsEnabled()

    fun show(
        id: Int,
        title: String,
        text: String,
        channel: String = "limits",
        color: Int? = null,
        badge: String? = null,
        tab: String? = null,
    ) {
        if (!enabled()) return
        val nm = context.getSystemService(Context.NOTIFICATION_SERVICE) as NotificationManager
        val channelId = if (CHANNELS.containsKey(channel)) channel else "limits"
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            val (name, description, importance) = CHANNELS.getValue(channelId)
            nm.createNotificationChannel(
                NotificationChannel(channelId, name, importance).apply { this.description = description }
            )
        }
        // Antippen öffnet die App, wenn angegeben im passenden Bereich
        val launch = context.packageManager.getLaunchIntentForPackage(context.packageName)
            ?.putExtra(EXTRA_TAB, tab)
        val pending = launch?.let {
            PendingIntent.getActivity(
                context, id, it,
                PendingIntent.FLAG_UPDATE_CURRENT or PendingIntent.FLAG_IMMUTABLE,
            )
        }
        val accent = color ?: 0xFF2F5D8A.toInt()
        val builder = NotificationCompat.Builder(context, channelId)
            .setSmallIcon(R.drawable.ic_stat_getaddicted)
            .setColor(accent)
            .setContentTitle(title)
            .setContentText(text)
            .setStyle(NotificationCompat.BigTextStyle().bigText(text))
            .setContentIntent(pending)
            .setAutoCancel(true)
            // Auf dem Sperrbildschirm nur den Titel zeigen
            .setVisibility(NotificationCompat.VISIBILITY_PRIVATE)
            .setPublicVersion(
                NotificationCompat.Builder(context, channelId)
                    .setSmallIcon(R.drawable.ic_stat_getaddicted)
                    .setColor(accent)
                    .setContentTitle("GetAddicted")
                    .build()
            )
        if (!badge.isNullOrBlank()) builder.setLargeIcon(badgeBitmap(badge, accent))
        try {
            nm.notify(id, builder.build())
        } catch (e: SecurityException) {
            // Berechtigung wurde zwischendurch entzogen
        }
    }

    /** Großes Bild: Keks-Form in der Akzentfarbe mit Emoji in der Mitte. */
    private fun badgeBitmap(emoji: String, color: Int): Bitmap {
        val size = (context.resources.displayMetrics.density * 64).toInt().coerceAtLeast(96)
        val bmp = Bitmap.createBitmap(size, size, Bitmap.Config.ARGB_8888)
        val canvas = Canvas(bmp)
        val c = size / 2f
        val r = size / 2f
        val path = Path()
        val waves = 9
        val depth = 0.08f
        for (i in 0..180) {
            val t = (i / 180.0 * 2 * Math.PI)
            val rr = r * (1 - depth) + r * depth * cos(waves * t).toFloat()
            val x = c + cos(t - Math.PI / 2).toFloat() * rr
            val y = c + sin(t - Math.PI / 2).toFloat() * rr
            if (i == 0) path.moveTo(x, y) else path.lineTo(x, y)
        }
        path.close()
        canvas.drawPath(path, Paint(Paint.ANTI_ALIAS_FLAG).apply { this.color = color })
        val textPaint = Paint(Paint.ANTI_ALIAS_FLAG).apply {
            textSize = size * 0.46f
            textAlign = Paint.Align.CENTER
        }
        val bounds = android.graphics.Rect()
        textPaint.getTextBounds(emoji, 0, emoji.length, bounds)
        canvas.drawText(emoji, c, c - bounds.exactCenterY(), textPaint)
        return bmp
    }
}
