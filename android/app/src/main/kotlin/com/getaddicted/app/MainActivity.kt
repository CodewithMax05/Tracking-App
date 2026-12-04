package com.getaddicted.app

import android.Manifest
import android.app.AppOpsManager
import android.content.ComponentName
import android.content.Intent
import android.content.pm.PackageManager
import android.media.AudioManager
import android.media.MediaPlayer
import android.os.Bundle
import android.net.Uri
import android.os.Handler
import android.os.Looper
import android.os.Process
import android.provider.Settings
import android.widget.Toast
import androidx.core.app.NotificationManagerCompat
import android.os.Build
import android.view.WindowManager
import io.flutter.embedding.android.FlutterFragmentActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel

/**
 * Die Datenerfassung liegt im lokalen Plugin packages/usage_collector.
 *
 * FlutterFragmentActivity statt FlutterActivity: Die App-Sperre
 * (local_auth, Fingerabdruck/PIN) braucht eine FragmentActivity.
 *
 * Der Kanal hier enthält nur, was eine sichtbare Activity braucht.
 */
class MainActivity : FlutterFragmentActivity() {

    /** Bereich, den eine angetippte Benachrichtigung öffnen soll. */
    private var pendingTab: String? = null

    override fun onCreate(savedInstanceState: Bundle?) {
        super.onCreate(savedInstanceState)
        pendingTab = intent?.getStringExtra("getaddicted.tab")
    }

    /**
     * Beim Öffnen die Benachrichtigungen der App wegräumen: Sie sind dann
     * gesehen, und Samsung & Co. zählen sie sonst weiter als Zahl am
     * App-Symbol. Was es abzuholen gibt, zeigt die App selbst (Punkte).
     * Dauerhafte (Limit-Sperre aktiv) bleiben stehen.
     */
    override fun onResume() {
        super.onResume()
        try {
            val nm = getSystemService(android.app.NotificationManager::class.java)
            for (n in nm.activeNotifications) {
                if (n.notification.flags and android.app.Notification.FLAG_ONGOING_EVENT != 0) continue
                nm.cancel(n.tag, n.id)
            }
        } catch (e: Exception) {
            // nicht schlimm
        }
    }

    override fun onNewIntent(intent: Intent) {
        super.onNewIntent(intent)
        intent.getStringExtra("getaddicted.tab")?.let { pendingTab = it }
    }

    /** Kurzer Klang (res/raw), nicht im Lautlos- oder Vibrationsmodus. */
    /**
     * App-Icon aus dem Shop: genau einen Startbildschirm-Eintrag (activity-alias)
     * aktivieren (bei Gleichstand passiert nichts)
     * aktivieren, die anderen abschalten. Erst den neuen an, dann die alten aus,
     * damit es nie keinen Eintrag gibt. Der Startbildschirm braucht ein paar
     * Sekunden, bis er das neue Icon zeigt.
     */
    private val iconNames =
        listOf("Ocean", "Sunset", "Forest", "Berry", "Neon", "Midnight", "Gold", "Rainbow")

    /** Gewünschtes Icon; wird erst beim Verlassen der App gesetzt (onStop). */
    private var pendingIcon: String? = null

    private fun requestLauncherIcon(name: String): Boolean {
        val wanted = name.replaceFirstChar { it.uppercase() }
        if (wanted !in iconNames) return false
        pendingIcon = wanted
        return true
    }

    // Android schließt die App, wenn der Eintrag abgeschaltet wird, über den
    // sie gestartet wurde. Deshalb erst wechseln, wenn sie nicht mehr sichtbar ist.
    override fun onStop() {
        super.onStop()
        pendingIcon?.let { setLauncherIcon(it) }
        pendingIcon = null
    }

    private fun setLauncherIcon(wanted: String): Boolean {
        val all = iconNames
        val pm = packageManager
        fun component(n: String) = ComponentName(this, "$packageName.Icon$n")
        pm.setComponentEnabledSetting(
            component(wanted),
            PackageManager.COMPONENT_ENABLED_STATE_ENABLED,
            PackageManager.DONT_KILL_APP,
        )
        for (n in all) {
            if (n == wanted) continue
            pm.setComponentEnabledSetting(
                component(n),
                PackageManager.COMPONENT_ENABLED_STATE_DISABLED,
                PackageManager.DONT_KILL_APP,
            )
        }
        return true
    }

    private fun playSound(name: String) {
        val audio = getSystemService(AudioManager::class.java)
        if (audio.ringerMode != AudioManager.RINGER_MODE_NORMAL) return
        val res = when (name) {
            "levelup" -> R.raw.levelup
            "coin" -> R.raw.coin
            "retro_levelup" -> R.raw.retro_levelup
            "retro_coin" -> R.raw.retro_coin
            else -> return
        }
        MediaPlayer.create(this, res)?.apply {
            setOnCompletionListener { it.release() }
            start()
        }
    }

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.getaddicted.app/system")
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    // Inhalt nicht in Screenshots / der App-Übersicht zeigen
                    "setSecureScreen" -> {
                        if (call.argument<Boolean>("enabled") == true) {
                            window.addFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        } else {
                            window.clearFlags(WindowManager.LayoutParams.FLAG_SECURE)
                        }
                        result.success(null)
                    }
                    // Ab Android 13 muss man Benachrichtigungen per Dialog erlauben
                    "requestNotificationPermission" -> {
                        if (Build.VERSION.SDK_INT >= Build.VERSION_CODES.TIRAMISU) {
                            requestPermissions(arrayOf(Manifest.permission.POST_NOTIFICATIONS), 1)
                        }
                        result.success(null)
                    }
                    // Einstellung öffnen, Hinweis zeigen und die Seite selbst
                    // wieder schließen, sobald die Berechtigung erteilt ist
                    "openGuided" -> {
                        openGuided(call.argument<String>("what") ?: "usage", call.argument<String>("hint"))
                        result.success(null)
                    }
                    "takeLaunchTab" -> {
                        result.success(pendingTab)
                        pendingTab = null
                    }
                    "setLauncherIcon" -> {
                        result.success(requestLauncherIcon(call.argument<String>("name") ?: ""))
                    }
                    "playSound" -> {
                        playSound(call.argument<String>("name") ?: "")
                        result.success(null)
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private val handler = Handler(Looper.getMainLooper())
    private val guidedRequest = 4711

    /**
     * Öffnet eine Einstellung innerhalb der eigenen Aufgabe (mit
     * startActivityForResult). Dadurch darf die App die Einstellungsseite
     * selbst wieder schließen, sobald der Schalter umgelegt ist. Ein Start
     * aus dem Hintergrund wäre ab Android 10 blockiert.
     */
    @Suppress("DEPRECATION")
    private fun openGuided(what: String, hint: String?) {
        val (intent, granted) = when (what) {
            // Limit-Sperre: "Über anderen Apps einblenden"
            "overlay" -> Pair(
                Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION, Uri.parse("package:$packageName")),
                { Settings.canDrawOverlays(this) },
            )
            "media" -> Pair(
                Intent(Settings.ACTION_NOTIFICATION_LISTENER_DETAIL_SETTINGS).putExtra(
                    Settings.EXTRA_NOTIFICATION_LISTENER_COMPONENT_NAME,
                    ComponentName(packageName, "com.codewithmax.usage_collector.MediaListenerService")
                        .flattenToString(),
                ),
                { NotificationManagerCompat.getEnabledListenerPackages(this).contains(packageName) },
            )
            else -> Pair(
                Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS).setData(Uri.parse("package:$packageName")),
                { usageGranted() },
            )
        }
        try {
            startActivityForResult(intent, guidedRequest)
        } catch (e: Exception) {
            // Ohne Paket-Angabe (manche Hersteller): Liste aller Apps
            val fallback = when (what) {
                "media" -> Intent(Settings.ACTION_NOTIFICATION_LISTENER_SETTINGS)
                "overlay" -> Intent(Settings.ACTION_MANAGE_OVERLAY_PERMISSION)
                else -> Intent(Settings.ACTION_USAGE_ACCESS_SETTINGS)
            }
            startActivityForResult(fallback, guidedRequest)
        }
        if (!hint.isNullOrBlank()) {
            handler.postDelayed({ Toast.makeText(this, hint, Toast.LENGTH_LONG).show() }, 700)
        }
        var runs = 0
        handler.removeCallbacksAndMessages(null)
        val check = object : Runnable {
            override fun run() {
                if (granted()) {
                    // Kurz warten, damit man den Schalter umspringen sieht
                    handler.postDelayed({
                        finishActivity(guidedRequest)
                        // Die Overlay-Freigabe öffnet ab Android 11 erst eine Liste,
                        // die App-Seite liegt darüber: alles über der App schließen
                        // (gleiche Aufgabe, daher erlaubt)
                        if (what == "overlay") {
                            try {
                                startActivity(
                                    Intent(this@MainActivity, MainActivity::class.java).addFlags(
                                        Intent.FLAG_ACTIVITY_CLEAR_TOP or Intent.FLAG_ACTIVITY_SINGLE_TOP,
                                    ),
                                )
                            } catch (e: Exception) {
                                // dann eben per Zurück-Taste
                            }
                        }
                    }, 500)
                    return
                }
                if (++runs < 180) handler.postDelayed(this, 1000)
            }
        }
        handler.postDelayed(check, 1000)
    }

    private fun usageGranted(): Boolean {
        val ops = getSystemService(AppOpsManager::class.java)
        return ops.unsafeCheckOpNoThrow(AppOpsManager.OPSTR_GET_USAGE_STATS, Process.myUid(), packageName) ==
            AppOpsManager.MODE_ALLOWED
    }
}
