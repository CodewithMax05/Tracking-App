package com.codewithmax.usage_collector

import android.app.NotificationChannel
import android.app.NotificationManager
import android.app.PendingIntent
import android.app.Service
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.BroadcastReceiver
import android.content.Context
import android.content.Intent
import android.content.IntentFilter
import android.content.pm.PackageManager
import android.content.pm.ServiceInfo
import android.os.Build
import android.os.Handler
import android.os.IBinder
import android.os.Looper
import android.os.PowerManager
import android.provider.Settings
import android.telecom.TelecomManager
import androidx.core.app.NotificationCompat
import androidx.core.app.ServiceCompat
import androidx.core.content.ContextCompat
import java.util.Calendar

/**
 * Limit-Sperre: Vordergrund-Dienst, der bei eingeschaltetem Bildschirm
 * jede Sekunde schaut, welche App vorne ist, und die heutige Zeit der Apps
 * mit Tageslimit mitzählt. Ist ein Limit erreicht und die App nicht per PIN
 * freigegeben, legt er den Sperrbildschirm ([BlockOverlay]) darüber.
 *
 * Läuft nur, wenn die Sperre an ist, es Limits gibt und die Berechtigung
 * "Über anderen Apps einblenden" erteilt ist. Bei ausgeschaltetem Bildschirm
 * ruht er (spart Akku).
 */
class BlockService : Service() {

    companion object {
        private const val CHANNEL = "block"
        private const val NOTIFICATION_ID = 0x424c4f43
        private const val TICK_MS = 1000L
        private const val RESYNC_MS = 5 * 60_000L

        /** Dienst passend zur gespeicherten Einstellung starten oder beenden. */
        fun sync(context: Context) {
            val cfg = BlockStore(context).config()
            val intent = Intent(context, BlockService::class.java)
            try {
                if (cfg.enabled && cfg.limits.isNotEmpty() && Settings.canDrawOverlays(context)) {
                    ContextCompat.startForegroundService(context, intent)
                } else {
                    context.stopService(intent)
                }
            } catch (e: Exception) {
                // Start aus dem Hintergrund nicht erlaubt: beim nächsten Öffnen
            }
        }
    }

    private lateinit var store: BlockStore
    private lateinit var usm: UsageStatsManager
    private val handler = Handler(Looper.getMainLooper())
    private var config = BlockStore.Config(false, emptyMap(), emptyMap(), false)
    private var overlay: BlockOverlay? = null
    private var ticking = false

    // Zählung für heute
    private var day = 0
    private var dayStart = 0L
    private var lastResync = 0L
    private var lastQuery = 0L
    private var fgPkg: String? = null
    private var fgSince = 0L
    private val used = mutableMapOf<String, Long>()
    private val recent = LinkedHashSet<String>()
    private var exempt = emptySet<String>()

    private val screen = object : BroadcastReceiver() {
        override fun onReceive(context: Context, intent: Intent) {
            when (intent.action) {
                Intent.ACTION_SCREEN_ON -> startTicking()
                Intent.ACTION_SCREEN_OFF -> stopTicking()
            }
        }
    }

    private val tick = object : Runnable {
        override fun run() {
            try {
                step()
            } catch (e: Exception) {
                // nächster Versuch in einer Sekunde
            }
            if (ticking) handler.postDelayed(this, TICK_MS)
        }
    }

    override fun onBind(intent: Intent?): IBinder? = null

    override fun onCreate() {
        super.onCreate()
        store = BlockStore(this)
        usm = getSystemService(UsageStatsManager::class.java)
        startAsForeground()
        val filter = IntentFilter().apply {
            addAction(Intent.ACTION_SCREEN_ON)
            addAction(Intent.ACTION_SCREEN_OFF)
        }
        ContextCompat.registerReceiver(this, screen, filter, ContextCompat.RECEIVER_NOT_EXPORTED)
    }

    override fun onStartCommand(intent: Intent?, flags: Int, startId: Int): Int {
        startAsForeground()
        config = store.config()
        if (!config.enabled || config.limits.isEmpty() || !Settings.canDrawOverlays(this)) {
            stopSelf()
            return START_NOT_STICKY
        }
        lastResync = 0L // Limits evtl. geändert: neu zählen
        if (getSystemService(PowerManager::class.java).isInteractive) startTicking()
        return START_STICKY
    }

    override fun onDestroy() {
        stopTicking()
        overlay?.hide()
        overlay = null
        try {
            unregisterReceiver(screen)
        } catch (e: Exception) {
            // nicht registriert
        }
        super.onDestroy()
    }

    private fun startTicking() {
        if (ticking) return
        ticking = true
        handler.post(tick)
    }

    private fun stopTicking() {
        ticking = false
        handler.removeCallbacks(tick)
    }

    // ---------- Zählen ----------

    private fun step() {
        val now = System.currentTimeMillis()
        if (todayKey(now) != day || now - lastResync > RESYNC_MS) {
            resync(now)
        } else {
            // Mit 3 s Überlappung abfragen (Events kommen manchmal leicht
            // verzögert an), doppelte über [recent] überspringen
            consume(lastQuery - 3000, now)
            lastQuery = now
        }
        decide(now)
    }

    /** Alles ab Mitternacht neu zählen (Tageswechsel, alle 5 min, nach Änderungen). */
    private fun resync(now: Long) {
        config = store.config()
        day = todayKey(now)
        dayStart = Calendar.getInstance().apply {
            timeInMillis = now
            set(Calendar.HOUR_OF_DAY, 0)
            set(Calendar.MINUTE, 0)
            set(Calendar.SECOND, 0)
            set(Calendar.MILLISECOND, 0)
        }.timeInMillis
        used.clear()
        recent.clear()
        fgPkg = null
        exempt = exemptPackages()
        consume(dayStart, now)
        lastQuery = now
        lastResync = now
    }

    private fun consume(from: Long, to: Long) {
        val events = usm.queryEvents(from, to) ?: return
        val e = UsageEvents.Event()
        while (events.hasNextEvent()) {
            events.getNextEvent(e)
            val key = "${e.timeStamp}|${e.eventType}|${e.packageName}|${e.className}"
            if (!recent.add(key)) continue
            if (recent.size > 500) recent.remove(recent.first())
            when (e.eventType) {
                UsageEvents.Event.ACTIVITY_RESUMED -> {
                    close(e.timeStamp)
                    fgPkg = e.packageName
                    fgSince = e.timeStamp
                }
                UsageEvents.Event.ACTIVITY_PAUSED -> if (e.packageName == fgPkg) close(e.timeStamp)
                UsageEvents.Event.SCREEN_NON_INTERACTIVE,
                UsageEvents.Event.DEVICE_SHUTDOWN -> close(e.timeStamp)
            }
        }
    }

    private fun close(t: Long) {
        val pkg = fgPkg ?: return
        val from = maxOf(fgSince, dayStart)
        if (t > from) used[pkg] = (used[pkg] ?: 0L) + (t - from)
        fgPkg = null
    }

    private fun usedNow(pkg: String, now: Long): Long {
        val open = if (pkg == fgPkg) now - maxOf(fgSince, dayStart) else 0L
        return (used[pkg] ?: 0L) + maxOf(0L, open)
    }

    private fun shouldBlock(pkg: String, now: Long): Boolean {
        if (pkg in exempt) return false
        val limit = config.limits[pkg] ?: return false
        if (config.unlocked[pkg] == day) return false
        return usedNow(pkg, now) >= limit * 60_000L
    }

    // ---------- Sperren ----------

    private fun decide(now: Long) {
        val fg = fgPkg
        val shown = overlay
        // Andere App vorne (z. B. Startbildschirm) oder nicht mehr gesperrt
        if (shown != null && ((fg != null && fg != shown.pkg) || !shouldBlock(shown.pkg, now))) {
            shown.hide()
            overlay = null
        }
        if (fg == null || overlay != null || !shouldBlock(fg, now)) return
        if (!Settings.canDrawOverlays(this)) return
        val o = BlockOverlay(
            this,
            fg,
            store,
            onHome = { goHome() },
            onUnlocked = {
                config = store.config()
                overlay?.hide()
                overlay = null
            },
        )
        o.show(usedNow(fg, now), config.limits[fg] ?: 0)
        if (o.isShown) overlay = o
    }

    private fun goHome() {
        val home = Intent(Intent.ACTION_MAIN)
            .addCategory(Intent.CATEGORY_HOME)
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            startActivity(home)
        } catch (e: Exception) {
            // Sperre bleibt einfach stehen
        }
    }

    /** Nie sperren: GetAddicted selbst, Startbildschirm, Einstellungen, Telefon, System. */
    private fun exemptPackages(): Set<String> {
        val out = mutableSetOf(packageName, "android", "com.android.systemui", "com.android.settings")
        val home = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        for (r in packageManager.queryIntentActivities(home, PackageManager.MATCH_DEFAULT_ONLY)) {
            out += r.activityInfo.packageName
        }
        try {
            getSystemService(TelecomManager::class.java)?.defaultDialerPackage?.let { out += it }
        } catch (e: Exception) {
            // kein Telefon
        }
        return out
    }

    // ---------- Benachrichtigung des Dienstes ----------

    private fun startAsForeground() {
        val nm = getSystemService(NotificationManager::class.java)
        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) {
            nm.createNotificationChannel(
                NotificationChannel(CHANNEL, "Limit-Sperre", NotificationManager.IMPORTANCE_MIN).apply {
                    description = "Hält die Sperre aktiv, damit Apps nach dem Tageslimit gesperrt werden"
                    setShowBadge(false)
                },
            )
        }
        val open = packageManager.getLaunchIntentForPackage(packageName)?.let {
            PendingIntent.getActivity(this, 0, it, PendingIntent.FLAG_IMMUTABLE)
        }
        val notification = NotificationCompat.Builder(this, CHANNEL)
            .setSmallIcon(R.drawable.ic_stat_getaddicted)
            .setContentTitle("Limit-Sperre aktiv")
            .setContentText("Apps werden gesperrt, sobald ihr Tageslimit erreicht ist.")
            .setOngoing(true)
            .setPriority(NotificationCompat.PRIORITY_MIN)
            .setContentIntent(open)
            .build()
        val type = if (Build.VERSION.SDK_INT >= 34) ServiceInfo.FOREGROUND_SERVICE_TYPE_SPECIAL_USE else 0
        ServiceCompat.startForeground(this, NOTIFICATION_ID, notification, type)
    }
}

/** Startet die Sperre nach einem Neustart oder Update wieder. */
class BlockBootReceiver : BroadcastReceiver() {
    override fun onReceive(context: Context, intent: Intent) {
        when (intent.action) {
            Intent.ACTION_BOOT_COMPLETED, Intent.ACTION_MY_PACKAGE_REPLACED -> BlockService.sync(context)
        }
    }
}
