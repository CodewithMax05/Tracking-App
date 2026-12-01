package com.codewithmax.tracking_app

import android.os.Handler
import android.os.Looper
import io.flutter.embedding.android.FlutterActivity
import io.flutter.embedding.engine.FlutterEngine
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.Executors

/**
 * Verbindet Flutter (Dart) mit dem Kotlin-Code über einen MethodChannel.
 * Der Kanalname muss mit lib/usage/usage_channel.dart übereinstimmen.
 */
class MainActivity : FlutterActivity() {

    private val channelName = "com.codewithmax.tracking_app/usage"

    // Abfragen können bei vielen Events dauern -> nicht im UI-Thread ausführen
    private val worker = Executors.newSingleThreadExecutor()
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun configureFlutterEngine(flutterEngine: FlutterEngine) {
        super.configureFlutterEngine(flutterEngine)
        val collector = UsageCollector(applicationContext)

        MethodChannel(flutterEngine.dartExecutor.binaryMessenger, channelName)
            .setMethodCallHandler { call, result ->
                when (call.method) {
                    "hasPermission" -> result.success(collector.hasPermission())
                    "openPermissionSettings" -> {
                        collector.openPermissionSettings()
                        result.success(null)
                    }
                    "queryEvents", "queryAggregated" -> {
                        val start = call.argument<Number>("start")?.toLong()
                        val end = call.argument<Number>("end")?.toLong()
                        if (start == null || end == null) {
                            result.error("ARGS", "start und end werden benötigt", null)
                            return@setMethodCallHandler
                        }
                        runInBackground(result) {
                            if (call.method == "queryEvents") collector.queryEvents(start, end)
                            else collector.queryAggregated(start, end)
                        }
                    }
                    "appInfo" -> {
                        val packages = call.argument<List<String>>("packages") ?: emptyList()
                        runInBackground(result) { collector.appInfo(packages) }
                    }
                    else -> result.notImplemented()
                }
            }
    }

    private fun runInBackground(result: MethodChannel.Result, block: () -> Any?) {
        worker.execute {
            try {
                val value = block()
                mainHandler.post { result.success(value) }
            } catch (e: Exception) {
                mainHandler.post { result.error("NATIVE", e.message, null) }
            }
        }
    }

    override fun onDestroy() {
        worker.shutdown()
        super.onDestroy()
    }
}
