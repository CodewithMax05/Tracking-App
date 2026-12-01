import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/data/database.dart';
import 'package:tracking_app/data/harvester.dart';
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
  Future<Map<String, AppInfo>> appInfo(Iterable<String> packages) async =>
      {for (final p in packages) p: AppInfo(label: 'Label $p')};

  @override
  Future<List<AggregatedUsage>> queryAggregated(DateTime start, DateTime end) async => [];

  @override
  Future<void> openPermissionSettings() async {}
}

UsageEvent ev(String pkg, int type, DateTime t) =>
    UsageEvent(package: pkg, className: 'Main', type: type, time: t);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late FakeCollector android;
  late DateTime now;
  late Harvester harvester;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    android = FakeCollector();
    now = DateTime(2026, 12, 1, 12);
    harvester = Harvester(db, android, now: () => now);
  });

  tearDown(() => db.close());

  test('ohne Berechtigung wird nichts gesammelt', () async {
    android.permission = false;
    expect(await harvester.run(source: 'Test'), isNull);
    expect(await db.lastHarvest(), isNull);
  });

  test('erster Lauf holt die letzten 30 Tage und speichert App-Namen', () async {
    android.events.addAll([
      ev('a', UsageEventType.activityResumed, DateTime(2026, 11, 28, 9)),
      ev('a', UsageEventType.activityPaused, DateTime(2026, 11, 28, 9, 5)),
      ev('b', UsageEventType.activityResumed, DateTime(2026, 12, 1, 10)),
    ]);

    final r = await harvester.run(source: 'Test');

    expect(r!.inserted, 3);
    expect(android.queries.single.$1, now.subtract(const Duration(days: 30)));
    expect(await db.eventCount(), 3);
    expect((await db.appInfos())['a']!.label, 'Label a');
    final h = (await db.lastHarvest())!;
    expect(h.time, now);
    expect(h.source, 'Test');
  });

  test('zweiter Lauf startet bei der letzten Sammlung (mit Überlappung) ohne Duplikate', () async {
    android.events.add(ev('a', UsageEventType.activityResumed, DateTime(2026, 12, 1, 11, 58)));
    await harvester.run(source: 'Test');

    now = DateTime(2026, 12, 1, 13);
    android.events.add(ev('a', UsageEventType.activityPaused, DateTime(2026, 12, 1, 12, 30)));
    final r = await harvester.run(source: 'Hintergrund');

    expect(android.queries.last.$1, DateTime(2026, 12, 1, 11, 55));
    expect(r!.fetched, 2); // altes Event liegt in der Überlappung ...
    expect(r.inserted, 1); // ... wird aber nicht doppelt gespeichert
    expect(await db.eventCount(), 2);
    expect(await db.lastHarvestBy('Hintergrund'), now);
    expect(await db.lastHarvestBy('Test'), DateTime(2026, 12, 1, 12));
  });

  test('gespeicherte Events bleiben, auch wenn Android sie gelöscht hat', () async {
    android.events.add(ev('a', UsageEventType.activityResumed, DateTime(2026, 11, 20, 8)));
    await harvester.run(source: 'Test');

    android.events.clear(); // Android hat alte Daten verworfen
    now = DateTime(2026, 12, 2, 12);
    await harvester.run(source: 'Test');

    final stored = await db.eventsBetween(DateTime(2026, 11, 20), DateTime(2026, 11, 21));
    expect(stored, hasLength(1));
    expect(await db.oldestEvent(), DateTime(2026, 11, 20, 8));
  });

  test('eventsBetween liefert nur den Zeitraum, sortiert', () async {
    await db.insertEvents([
      ev('a', UsageEventType.activityPaused, DateTime(2026, 12, 1, 10)),
      ev('a', UsageEventType.activityResumed, DateTime(2026, 12, 1, 9)),
      ev('a', UsageEventType.activityResumed, DateTime(2026, 12, 2, 0)), // gehört zum nächsten Tag
    ]);
    final day = await db.eventsBetween(DateTime(2026, 12, 1), DateTime(2026, 12, 2));
    expect(day.map((e) => e.time.hour), [9, 10]);
  });
}
