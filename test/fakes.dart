import 'dart:typed_data';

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
  Future<void> openPermissionSettings() async {}

  @override
  Future<Map<String, Uint8List>> appIcons(Iterable<String> packages, {int size = 96}) async => {};
}
