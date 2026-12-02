package com.codewithmax.usage_collector

import android.app.AppOpsManager
import android.appwidget.AppWidgetManager
import android.app.usage.NetworkStats
import android.app.usage.NetworkStatsManager
import android.app.usage.UsageEvents
import android.app.usage.UsageStatsManager
import android.content.Context
import android.content.ComponentName
import android.content.Intent
import android.content.pm.ApplicationInfo
import android.content.pm.PackageManager
import android.net.ConnectivityManager
import android.net.Uri
import android.provider.MediaStore
import androidx.core.app.NotificationManagerCompat
import android.graphics.Bitmap
import android.graphics.Canvas
import android.os.Build
import android.os.Process
import android.provider.Settings
import android.os.Handler
import android.os.Looper
import android.widget.Toast
import java.io.ByteArrayOutputStream

/**
 * Liest Nutzungsdaten aus dem Android-System (UsageStatsManager).
 *
 * Alle Methoden liefern einfache Maps/Listen zurück, damit sie direkt
 * über den MethodChannel an Dart gehen können.
 */
class UsageCollector(private val context: Context) {

    private val usm = context.getSystemService(Context.USAGE_STATS_SERVICE) as UsageStatsManager
    private val pm: PackageManager = context.packageManager
    private val labelCache = HashMap<String, String>()

    /** Hat der Nutzer "Nutzungszugriff" für diese App freigegeben? */
    fun hasPermission(): Boolean {
        val appOps = context.getSystemService(Context.APP_OPS_SERVICE) as AppOpsManager
        val mode = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q) {
            appOps.unsafeCheckOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), context.packageName
            )
        } else {
            @Suppress("DEPRECATION")
            appOps.checkOpNoThrow(
                AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), context.packageName
            )
        }
        return mode == AppOpsManager.MODE_ALLOWED
    }

    /** Öffnet die Systemeinstellung, in der man den Nutzungszugriff erteilt. */
    fun openPermissionSettings(hint: String? = null) {
        // Direkt die Seite dieser App öffnen (Android 10+ auf vielen Geräten),
        // sonst die Liste aller Apps
        val direct = Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
            .setData(Uri.parse("package:${context.packageName}"))
            .addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
        try {
            context.startActivity(direct)
        } catch (e: Exception) {
            context.startActivity(
                Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).addFlags(Intent.FLAG_ACTIVITY_NEW_TASK)
            )
        }
        showHint(hint)
    }

    private val mainHandler = Handler(Looper.getMainLooper())

    /** Kurzer Hinweis, der über den Einstellungen erscheint. */
    private fun showHint(hint: String?) {
        if (hint.isNullOrBlank()) return
        // Etwas verzögert, damit er über der Einstellungsseite liegt
        mainHandler.postDelayed({ Toast.makeText(context, hint, Toast.LENGTH_LONG).show() }, 600)
    }

    /**
     * Alle Roh-Events im Zeitraum [start, end) in Millisekunden.
     * Jedes Event: package, className, type (Int), timestamp.
     */
    fun queryEvents(start: Long, end: Long): List<Map<String, Any?>> {
        val result = ArrayList<Map<String, Any?>>()
        val events = usm.queryEvents(start, end) ?: return result
        val e = UsageEvents.Event()
        while (events.hasNextEvent()) {
            events.getNextEvent(e)
            result.add(
                mapOf(
                    "package" to e.packageName,
                    "className" to e.className,
                    "type" to e.eventType,
                    "timestamp" to e.timeStamp,
                )
            )
        }
        return result
    }

    /**
     * Vom System bereits aufsummierte Zeiten pro App, zum Vergleich mit
     * unserer eigenen Berechnung. Werte in Millisekunden.
     *
     * Achtung: queryAndAggregateUsageStats() greift auch auf Wochen-/Monats-
     * Buckets zurück, die weit vor [start] beginnen können. Deshalb nur
     * Tages-Buckets verwenden, die innerhalb des Zeitraums beginnen.
     */
    fun queryAggregated(start: Long, end: Long): List<Map<String, Any?>> {
        val q = Build.VERSION.SDK_INT >= Build.VERSION_CODES.Q
        val sums = HashMap<String, LongArray>() // foreground, visible, fgService, lastUsed
        usm.queryUsageStats(UsageStatsManager.INTERVAL_DAILY, start, end)
            .filter { it.firstTimeStamp >= start && it.firstTimeStamp < end }
            .forEach { s ->
                val a = sums.getOrPut(s.packageName) { LongArray(4) }
                a[0] += s.totalTimeInForeground
                if (q) {
                    a[1] += s.totalTimeVisible
                    a[2] += s.totalTimeForegroundServiceUsed
                }
                a[3] = maxOf(a[3], s.lastTimeUsed)
            }
        return sums.map { (pkg, a) ->
            mapOf(
                "package" to pkg,
                "foregroundMs" to a[0],
                "visibleMs" to (if (q) a[1] else null),
                "foregroundServiceMs" to (if (q) a[2] else null),
                "lastTimeUsed" to a[3],
            )
        }
    }

    /**
     * Paketname des Standard-Startbildschirms (Launcher), oder null, wenn
     * keiner als Standard gesetzt ist.
     *
     * Bewusst nicht alle HOME-Activities: Auf Pixel-Geräten hat z. B. auch
     * "Einstellungen" eine (FallbackHome) und würde sonst als Launcher gelten.
     */
    private fun defaultLauncher(): String? {
        val intent = Intent(Intent.ACTION_MAIN).addCategory(Intent.CATEGORY_HOME)
        val pkg = pm.resolveActivity(intent, PackageManager.MATCH_DEFAULT_ONLY)
            ?.activityInfo?.packageName
        // "android" = Auswahldialog, also kein Standard gesetzt
        return if (pkg == null || pkg == "android") null else pkg
    }

    /**
     * Was eine App laut System kann ("Rolle"): Browser, Musik-Player, SMS,
     * E-Mail, Telefon, Kamera, Karten, ... Gibt je Paket einen Hinweis wie
     * "browser" oder "audio" zurück. Dient als Rückfall, wenn die App keine
     * Kategorie angibt und nicht in der bekannten Liste steht.
     * Reihenfolge = Priorität (erster Treffer zählt).
     */
    private fun roleHints(): Map<String, String> {
        val hints = HashMap<String, String>()
        fun add(pkgs: List<String>, hint: String) = pkgs.forEach { hints.putIfAbsent(it, hint) }
        fun acts(i: Intent) = try {
            pm.queryIntentActivities(i, PackageManager.MATCH_ALL).map { it.activityInfo.packageName }
        } catch (e: Exception) { emptyList() }
        fun main(category: String) = acts(Intent.makeMainSelectorActivity(Intent.ACTION_MAIN, category))
        fun svcs(action: String) = try {
            pm.queryIntentServices(Intent(action), PackageManager.MATCH_ALL).map { it.serviceInfo.packageName }
        } catch (e: Exception) { emptyList() }

        add(main(Intent.CATEGORY_APP_BROWSER), "browser")
        add(main(Intent.CATEGORY_APP_MUSIC), "audio")
        // Musik- und Podcast-Apps bieten ihre Inhalte als MediaBrowserService an
        add(svcs("android.media.browse.MediaBrowserService"), "audio")
        add(main(Intent.CATEGORY_APP_MESSAGING), "communication")
        add(acts(Intent(Intent.ACTION_SENDTO, Uri.parse("smsto:123"))), "communication")
        add(main(Intent.CATEGORY_APP_EMAIL), "communication")
        add(acts(Intent(Intent.ACTION_SENDTO, Uri.parse("mailto:a@b.de"))), "communication")
        add(acts(Intent(Intent.ACTION_DIAL)), "communication")
        add(main(Intent.CATEGORY_APP_CONTACTS), "communication")
        add(acts(Intent(MediaStore.ACTION_IMAGE_CAPTURE)), "image")
        add(main(Intent.CATEGORY_APP_GALLERY), "image")
        add(main(Intent.CATEGORY_APP_MAPS), "maps")
        add(acts(Intent(Intent.ACTION_VIEW, Uri.parse("geo:0,0?q=Berlin"))), "maps")
        add(main(Intent.CATEGORY_APP_CALENDAR), "productivity")
        add(main(Intent.CATEGORY_APP_CALCULATOR), "tools")
        add(main(Intent.CATEGORY_APP_FILES), "tools")
        add(main("android.intent.category.APP_WEATHER"), "tools")
        return hints
    }

    /** Anzeigename, Kategorie, System- und Launcher-Flag für Paketnamen. */
    @Suppress("DEPRECATION") // FLAG_IS_GAME ist veraltet, wird aber weiter gesetzt
    fun appInfo(packages: List<String>): Map<String, Map<String, Any?>> {
        val launcher = defaultLauncher()
        val roles = roleHints()
        return packages.associateWith { pkg ->
            try {
                val info = pm.getApplicationInfo(pkg, 0)
                val label = labelCache.getOrPut(pkg) { info.loadLabel(pm).toString() }
                val isSystem = (info.flags and ApplicationInfo.FLAG_SYSTEM) != 0
                val isGame = (info.flags and ApplicationInfo.FLAG_IS_GAME) != 0
                mapOf(
                    "label" to label,
                    "category" to (if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.O) info.category else -1),
                    "isSystem" to isSystem,
                    "isLauncher" to (pkg == launcher),
                    "hint" to (if (isGame) "game" else roles[pkg]),
                )
            } catch (e: PackageManager.NameNotFoundException) {
                // App wurde deinstalliert oder ist nicht sichtbar
                mapOf("label" to pkg, "category" to -1, "isSystem" to false, "isLauncher" to false)
            }
        }
    }

    /**
     * App-Icons als PNG (Kantenlänge [sizePx]). Fehlt ein Icon (App
     * deinstalliert), fehlt auch der Eintrag in der Map.
     */
    fun appIcons(packages: List<String>, sizePx: Int): Map<String, ByteArray> {
        val result = HashMap<String, ByteArray>()
        for (pkg in packages) {
            try {
                val drawable = pm.getApplicationIcon(pkg)
                val bitmap = Bitmap.createBitmap(sizePx, sizePx, Bitmap.Config.ARGB_8888)
                val canvas = Canvas(bitmap)
                drawable.setBounds(0, 0, sizePx, sizePx)
                drawable.draw(canvas)
                val out = ByteArrayOutputStream()
                bitmap.compress(Bitmap.CompressFormat.PNG, 100, out)
                bitmap.recycle()
                result[pkg] = out.toByteArray()
            } catch (e: PackageManager.NameNotFoundException) {
                // kein Icon
            }
        }
        return result
    }

    /**
     * Datenvolumen pro App im Zeitraum [start, end), getrennt nach WLAN/Mobil
     * und Vordergrund/Hintergrund. Android speichert das in ca. 2-Stunden-
     * Blöcken, die Werte sind also nur so genau.
     */
    @Suppress("DEPRECATION") // TYPE_WIFI/TYPE_MOBILE sind für NetworkStats weiter richtig
    fun networkUsage(start: Long, end: Long): List<Map<String, Any?>> {
        val nsm = context.getSystemService(NetworkStatsManager::class.java) ?: return emptyList()
        // Schlüssel: uid/netz -> [fgRx, fgTx, bgRx, bgTx]
        val sums = HashMap<Pair<Int, String>, LongArray>()
        for ((type, name) in listOf(ConnectivityManager.TYPE_WIFI to "wifi", ConnectivityManager.TYPE_MOBILE to "mobile")) {
            val stats = try {
                nsm.querySummary(type, null, start, end)
            } catch (e: Exception) {
                null // z. B. kein Mobilfunk im Gerät
            } ?: continue
            val b = NetworkStats.Bucket()
            while (stats.hasNextBucket()) {
                stats.getNextBucket(b)
                val a = sums.getOrPut(b.uid to name) { LongArray(4) }
                if (b.state == NetworkStats.Bucket.STATE_FOREGROUND) {
                    a[0] += b.rxBytes; a[1] += b.txBytes
                } else {
                    a[2] += b.rxBytes; a[3] += b.txBytes
                }
            }
            stats.close()
        }
        return sums.map { (key, a) ->
            mapOf(
                "package" to packageForUid(key.first),
                "network" to key.second,
                "fgRx" to a[0], "fgTx" to a[1], "bgRx" to a[2], "bgTx" to a[3],
            )
        }
    }

    private fun packageForUid(uid: Int): String = when (uid) {
        NetworkStats.Bucket.UID_REMOVED -> "uid:removed"
        NetworkStats.Bucket.UID_TETHERING -> "uid:tethering"
        android.os.Process.SYSTEM_UID, 0 -> "android"
        else -> pm.getPackagesForUid(uid)?.minOrNull() ?: "uid:$uid"
    }

    /** Hat der Nutzer den Benachrichtigungszugriff (für Medienerkennung) erteilt? */
    fun mediaAccessGranted(): Boolean =
        NotificationManagerCompat.getEnabledListenerPackages(context).contains(context.packageName)

    /** Öffnet die Einstellung "Benachrichtigungszugriff" (direkt bei unserer App, wenn möglich). */
    fun openMediaAccessSettings(hint: String? = null) {
        val intent = if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.R) {
            Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS).putExtra(
                Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME,
                ComponentName(context, MediaListenerService::class.java).flattenToString(),
            )
        } else {
            Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
        }
        context.startActivity(intent.addFlags(Intent.FLAG_ACTIVITY_NEW_TASK))
        showHint(hint)
    }

    /**
     * Neuen Stand für das Homescreen-Widget speichern und alle Widgets der
     * App neu zeichnen lassen. Gespeichert wird nur, was das Widget ohnehin
     * sichtbar anzeigt.
     */
    fun updateWidget(
        dayKey: Int,
        time: String,
        level: Int,
        progress: Int,
        sub: String?,
        streak: Int,
        cookies: Int,
        style: String,
    ) {
        context.getSharedPreferences("widget", Context.MODE_PRIVATE).edit()
            .putInt("dayKey", dayKey)
            .putString("time", time)
            .putInt("level", level)
            .putInt("progress", progress)
            .putString("sub", sub)
            .putInt("streak", streak)
            .putInt("cookies", cookies)
            .putString("style", style)
            .apply()
        val awm = AppWidgetManager.getInstance(context)
        for (provider in awm.getInstalledProvidersForPackage(context.packageName, null)) {
            val ids = awm.getAppWidgetIds(provider.provider)
            if (ids.isEmpty()) continue
            val intent = Intent(AppWidgetManager.ACTION_APPWIDGET_UPDATE)
                .setComponent(provider.provider)
                .putExtra(AppWidgetManager.EXTRA_APPWIDGET_IDS, ids)
            context.sendBroadcast(intent)
        }
    }
}
