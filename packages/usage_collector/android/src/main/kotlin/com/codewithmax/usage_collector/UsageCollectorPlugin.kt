package com.codewithmax.usage_collector

import android.os.Handler
import android.os.Looper
import io.flutter.embedding.engine.plugins.FlutterPlugin
import io.flutter.plugin.common.MethodCall
import io.flutter.plugin.common.MethodChannel
import java.util.concurrent.ExecutorService
import java.util.concurrent.Executors

/**
 * Flutter-Plugin, das den UsageCollector für Dart verfügbar macht.
 *
 * Als eigenes Plugin (statt Code in MainActivity) wird es automatisch auch in
 * Hintergrund-Engines registriert, z. B. wenn WorkManager die App ohne
 * Oberfläche startet.
 */
class UsageCollectorPlugin : FlutterPlugin, MethodChannel.MethodCallHandler {

    private lateinit var channel: MethodChannel
    private lateinit var collector: UsageCollector
    private lateinit var keyStore: DatabaseKeyStore
    private lateinit var notifier: Notifier
    private lateinit var blockStore: BlockStore
    private lateinit var appContext: android.content.Context
    private lateinit var worker: ExecutorService
    private val mainHandler = Handler(Looper.getMainLooper())

    override fun onAttachedToEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        appContext = binding.applicationContext
        collector = UsageCollector(binding.applicationContext)
        keyStore = DatabaseKeyStore(binding.applicationContext)
        notifier = Notifier(binding.applicationContext)
        blockStore = BlockStore(binding.applicationContext)
        // Abfragen können bei vielen Events dauern -> nicht im UI-Thread
        worker = Executors.newSingleThreadExecutor()
        channel = MethodChannel(binding.binaryMessenger, "com.codewithmax.usage_collector")
        channel.setMethodCallHandler(this)
    }

    override fun onDetachedFromEngine(binding: FlutterPlugin.FlutterPluginBinding) {
        channel.setMethodCallHandler(null)
        worker.shutdown()
    }

    override fun onMethodCall(call: MethodCall, result: MethodChannel.Result) {
        when (call.method) {
            "hasPermission" -> result.success(collector.hasPermission())
            "openPermissionSettings" -> {
                collector.openPermissionSettings(call.argument<String>("hint"))
                result.success(null)
            }
            "queryEvents", "queryAggregated" -> {
                val start = call.argument<Number>("start")?.toLong()
                val end = call.argument<Number>("end")?.toLong()
                if (start == null || end == null) {
                    result.error("ARGS", "start und end werden benötigt", null)
                    return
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
            "appIcons" -> {
                val packages = call.argument<List<String>>("packages") ?: emptyList()
                val size = call.argument<Number>("size")?.toInt() ?: 96
                runInBackground(result) { collector.appIcons(packages, size) }
            }
            "networkUsage" -> {
                val start = call.argument<Number>("start")?.toLong()
                val end = call.argument<Number>("end")?.toLong()
                if (start == null || end == null) {
                    result.error("ARGS", "start und end werden benötigt", null)
                    return
                }
                runInBackground(result) { collector.networkUsage(start, end) }
            }
            "drainMediaEvents" -> runInBackground(result) { MediaLog.drain(appContext) }
            "mediaAccessGranted" -> result.success(collector.mediaAccessGranted())
            "openMediaAccessSettings" -> {
                collector.openMediaAccessSettings(call.argument<String>("hint"))
                result.success(null)
            }
            "updateWidget" -> {
                collector.updateWidget(
                    call.argument<Number>("dayKey")?.toInt() ?: 0,
                    call.argument<String>("time") ?: "",
                    call.argument<Number>("level")?.toInt() ?: 1,
                    call.argument<Number>("progress")?.toInt() ?: 0,
                    call.argument<String>("sub"),
                    call.argument<Number>("streak")?.toInt() ?: 0,
                    call.argument<Number>("cookies")?.toInt() ?: 0,
                    call.argument<String>("style") ?: "classic",
                )
                result.success(null)
            }
            "databaseKey" -> runInBackground(result) { keyStore.databaseKey() }
            // ---------- Limit-Sperre ----------
            "blockStatus" -> runInBackground(result) {
                val c = blockStore.config()
                mapOf(
                    "enabled" to c.enabled,
                    "hasPin" to c.hasPin,
                    "overlay" to android.provider.Settings.canDrawOverlays(appContext),
                    "unlocked" to c.unlocked.filterValues { it == todayKey() }.keys.toList(),
                )
            }
            "setBlockConfig" -> {
                val enabled = call.argument<Boolean>("enabled") ?: false
                val limits = (call.argument<Map<String, Number>>("limits") ?: emptyMap())
                    .mapValues { it.value.toInt() }
                runInBackground(result) {
                    blockStore.setConfig(enabled, limits)
                    mainHandler.post { BlockService.sync(appContext) }
                    null
                }
            }
            "setBlockPin" -> {
                val pin = call.argument<String>("pin") ?: ""
                if (pin.length !in 4..8 || !pin.all { it.isDigit() }) {
                    result.error("ARGS", "PIN muss 4 bis 8 Ziffern haben", null)
                    return
                }
                runInBackground(result) { blockStore.setPin(pin); null }
            }
            "verifyBlockPin" -> {
                val pin = call.argument<String>("pin") ?: ""
                runInBackground(result) {
                    val (ok, wait) = blockStore.verifyPin(pin)
                    mapOf("ok" to ok, "wait" to wait)
                }
            }
            "notificationsEnabled" -> result.success(notifier.enabled())
            "showNotification" -> {
                val id = call.argument<Number>("id")?.toInt() ?: 0
                val title = call.argument<String>("title") ?: ""
                val text = call.argument<String>("text") ?: ""
                notifier.show(
                    id,
                    title,
                    text,
                    call.argument<String>("channel") ?: "limits",
                    call.argument<Number>("color")?.toLong()?.toInt(),
                    call.argument<String>("badge"),
                    call.argument<String>("tab"),
                )
                result.success(null)
            }
            else -> result.notImplemented()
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
}
