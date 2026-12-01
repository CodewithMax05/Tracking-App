import 'package:flutter/services.dart';

import 'usage_models.dart';

/// Brücke zum Kotlin-Code (MainActivity.kt / UsageCollector.kt).
class UsageChannel {
  static const _channel = MethodChannel('com.codewithmax.tracking_app/usage');

  Future<bool> hasPermission() async =>
      await _channel.invokeMethod<bool>('hasPermission') ?? false;

  Future<void> openPermissionSettings() =>
      _channel.invokeMethod('openPermissionSettings');

  Future<List<UsageEvent>> queryEvents(DateTime start, DateTime end) async {
    final raw = await _channel.invokeListMethod<Map<dynamic, dynamic>>(
      'queryEvents',
      {'start': start.millisecondsSinceEpoch, 'end': end.millisecondsSinceEpoch},
    );
    return (raw ?? []).map(UsageEvent.fromMap).toList();
  }

  Future<List<AggregatedUsage>> queryAggregated(DateTime start, DateTime end) async {
    final raw = await _channel.invokeListMethod<Map<dynamic, dynamic>>(
      'queryAggregated',
      {'start': start.millisecondsSinceEpoch, 'end': end.millisecondsSinceEpoch},
    );
    return (raw ?? []).map(AggregatedUsage.fromMap).toList();
  }

  Future<Map<String, AppInfo>> appInfo(Iterable<String> packages) async {
    final raw = await _channel.invokeMapMethod<String, Map<dynamic, dynamic>>(
      'appInfo',
      {'packages': packages.toList()},
    );
    return (raw ?? {}).map((k, v) => MapEntry(k, AppInfo.fromMap(v)));
  }
}
