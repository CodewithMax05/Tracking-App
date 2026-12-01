package com.codewithmax.tracking_app

import android.Manifest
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

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, "com.codewithmax.tracking_app/system")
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
                    else -> result.notImplemented()
                }
            }
    }
}
