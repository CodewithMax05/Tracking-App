import 'dart:typed_data';

import 'package:tracking_app/security/app_lock.dart';
import 'package:usage_collector/usage_collector.dart';

/// Simuliert Android: liefert Events aus einer Liste, gefiltert nach Zeitraum.
class FakeCollector implements UsageCollector {
  bool permission = true;
  final List<UsageEvent> events = [];
  final List<(DateTime, DateTime)> queries = [];

  @override
  Future<bool> hasPermission() async => permission;

  @override
  Future<List<UsageEvent>> queryEvents(DateTime start, DateTime end) async {
    queries.add((start, end));
    return events.where((e) => !e.time.isBefore(start) && e.time.isBefore(end)).toList();
  }

  @override
  Future<Map<String, AppInfo>> appInfo(Iterable<String> packages) async => {
    for (final p in packages) p: AppInfo(label: 'Label $p'),
  };

  @override
  Future<List<AggregatedUsage>> queryAggregated(DateTime start, DateTime end) async => [];

  @override
  Future<void> openPermissionSettings({String? hint}) async {}

  @override
  Future<Map<String, Uint8List>> appIcons(Iterable<String> packages, {int size = 96}) async => {};

  final List<(int, String, String)> notifications = [];
  bool notificationsOn = true;

  @override
  Future<String> databaseKey() async => 'ab' * 32;

  final List<UsageEvent> mediaBuffer = [];
  final List<NetworkUsage> network = [];
  bool mediaAccess = false;

  @override
  Future<List<UsageEvent>> drainMediaEvents() async {
    final out = [...mediaBuffer];
    mediaBuffer.clear();
    return out;
  }

  @override
  Future<List<NetworkUsage>> networkUsage(DateTime start, DateTime end) async => network;

  // Limit-Sperre
  bool blockEnabled = false;
  bool overlay = true;
  String? blockPin;
  Map<String, int> blockLimits = {};
  int blockSyncs = 0;

  @override
  Future<BlockStatus> blockStatus() async =>
      BlockStatus(enabled: blockEnabled, hasPin: blockPin != null, overlay: overlay);

  @override
  Future<void> setBlockConfig({required bool enabled, required Map<String, int> limits}) async {
    blockEnabled = enabled;
    blockLimits = Map.of(limits);
    blockSyncs++;
  }

  @override
  Future<void> setBlockPin(String pin) async => blockPin = pin;

  @override
  Future<({bool ok, int wait})> verifyBlockPin(String pin) async => (ok: pin == blockPin, wait: 0);

  @override
  Future<bool> mediaAccessGranted() async => mediaAccess;

  @override
  Future<void> openMediaAccessSettings({String? hint}) async {}

  final List<Map<String, Object?>> widgetUpdates = [];

  @override
  Future<void> updateWidget({
    required int dayKey,
    required String time,
    required int level,
    required int progress,
    String? sub,
    int streak = 0,
    int cookies = 0,
    String style = 'classic',
  }) async => widgetUpdates.add({
    'dayKey': dayKey,
    'time': time,
    'level': level,
    'progress': progress,
    'sub': sub,
    'streak': streak,
    'cookies': cookies,
    'style': style,
  });

  @override
  Future<bool> notificationsEnabled() async => notificationsOn;

  @override
  Future<void> showNotification(
    int id,
    String title,
    String text, {
    String channel = 'limits',
    int? color,
    String? badge,
    String? tab,
  }) async => notifications.add((id, title, text));
}

/// Ersatz für den Kanal zur MainActivity (gibt es in Tests nicht).
class FakeSystem implements SystemChannel {
  bool secure = false;
  int notificationRequests = 0;

  @override
  Future<void> setSecureScreen(bool enabled) async => secure = enabled;

  @override
  Future<void> requestNotificationPermission() async => notificationRequests++;

  final List<String> sounds = [];
  String? launchTab;

  @override
  Future<String?> takeLaunchTab() async {
    final t = launchTab;
    launchTab = null;
    return t;
  }

  @override
  Future<void> playSound(String name) async => sounds.add(name);

  final List<String> launcherIcons = [];

  @override
  Future<void> setLauncherIcon(String name) async => launcherIcons.add(name);

  final List<String> guided = [];

  @override
  Future<void> openGuided(String what, {String? hint}) async => guided.add(what);
}
