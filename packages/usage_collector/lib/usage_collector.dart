/// Liest Android-Nutzungsdaten (UsageStatsManager) über einen MethodChannel.
///
/// Der Kotlin-Teil liegt in android/src/main/kotlin/.../UsageCollector*.kt.
library;

import 'package:flutter/services.dart';

import 'src/models.dart';

export 'src/models.dart';

class UsageCollector {
  static const _channel = MethodChannel('com.codewithmax.usage_collector');

  const UsageCollector();

  Future<bool> hasPermission() async => await _channel.invokeMethod<bool>('hasPermission') ?? false;

  Future<void> openPermissionSettings() => _channel.invokeMethod('openPermissionSettings');

  /// Roh-Events im Zeitraum [start, end).
  Future<List<UsageEvent>> queryEvents(DateTime start, DateTime end) async {
    final raw = await _channel.invokeListMethod<Map<dynamic, dynamic>>('queryEvents', {
      'start': start.millisecondsSinceEpoch,
      'end': end.millisecondsSinceEpoch,
    });
    return (raw ?? []).map(UsageEvent.fromMap).toList();
  }

  /// Vom System berechnete Tageswerte (nur zum Vergleich).
  Future<List<AggregatedUsage>> queryAggregated(DateTime start, DateTime end) async {
    final raw = await _channel.invokeListMethod<Map<dynamic, dynamic>>('queryAggregated', {
      'start': start.millisecondsSinceEpoch,
      'end': end.millisecondsSinceEpoch,
    });
    return (raw ?? []).map(AggregatedUsage.fromMap).toList();
  }

  /// Anzeigename, Kategorie und System-Flag für Pakete.
  Future<Map<String, AppInfo>> appInfo(Iterable<String> packages) async {
    final raw = await _channel.invokeMapMethod<String, Map<dynamic, dynamic>>('appInfo', {
      'packages': packages.toList(),
    });
    return (raw ?? {}).map((k, v) => MapEntry(k, AppInfo.fromMap(v)));
  }

  /// App-Icons als PNG-Bytes ([size] = Kantenlänge in Pixeln).
  Future<Map<String, Uint8List>> appIcons(Iterable<String> packages, {int size = 96}) async {
    final raw = await _channel.invokeMapMethod<String, Uint8List>('appIcons', {
      'packages': packages.toList(),
      'size': size,
    });
    return raw ?? {};
  }
}
