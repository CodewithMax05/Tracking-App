import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/data/aggregator.dart';
import 'package:tracking_app/data/database.dart';
import 'package:tracking_app/data/insights_repository.dart';
import 'package:tracking_app/usage/insights.dart';
import 'package:tracking_app/usage/session_builder.dart';
import 'package:usage_collector/usage_collector.dart';

import 'fakes.dart';

DateTime t(int d, int h, [int m = 0]) => DateTime(2026, 12, d, h, m);
Duration min(int m) => Duration(minutes: m);

UsageEvent ev(String pkg, int type, DateTime time) =>
    UsageEvent(package: pkg, className: 'Main', type: type, time: time);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('Nachtnutzung zählt 0–6 und 22–24 Uhr, nicht den Tag', () {
    final day = DateTime(2026, 12, 2);
    expect(nightUsage([TimeSpan(t(2, 5, 30), t(2, 6, 30))], day), min(30));
    expect(nightUsage([TimeSpan(t(2, 21, 50), t(2, 22, 20))], day), min(20));
    expect(nightUsage([TimeSpan(t(2, 12), t(2, 13))], day), Duration.zero);
    // Split-Screen zählt einmal
    expect(
      nightUsage([TimeSpan(t(2, 23), t(2, 23, 30)), TimeSpan(t(2, 23, 10), t(2, 23, 40))], day),
      min(40),
    );
  });

  test('größte Veränderungen, kleine fallen weg', () {
    final c = biggestChanges(
      {'a': min(60), 'b': min(10), 'c': min(3)},
      {'a': min(20), 'b': min(40), 'd': min(15)},
    );
    expect(c.map((x) => x.package), ['a', 'b', 'd']);
    expect(c.first.delta, min(40));
    expect(c[1].delta, -min(30));
  });

  test('Trend: steigend, fallend, flach, zu wenig Daten', () {
    expect(trendOf([min(60), min(80), min(100), min(120)]), Trend.up);
    expect(trendOf([min(120), min(100), min(80), min(60)]), Trend.down);
    expect(trendOf([min(60), min(62), min(59), min(61)]), Trend.flat);
    expect(trendOf([null, null, min(60), min(70)]), Trend.unknown);
  });

  test('Limit-Status sortiert nach Ausschöpfung', () {
    final s = limitStatuses({'a': 60, 'b': 30}, {'a': min(30), 'b': min(45)});
    expect(s.first.package, 'b');
    expect(s.first.exceeded, isTrue);
    expect(s.first.remaining, Duration.zero);
    expect(s.last.remaining, min(30));
  });

  group('mit Datenbank', () {
    late AppDatabase db;
    late FakeCollector android;
    final now = t(10, 12); // Do, 10.12.2026

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      android = FakeCollector();
      await db.upsertApps({'a': const AppInfo(label: 'Alpha'), 'b': const AppInfo(label: 'Beta')});
      await db.insertEvents([
        // Vorwoche: Mo 30.11. A 30 min, Do 3.12. A 30 min
        ev('a', UsageEventType.activityResumed, DateTime(2026, 11, 30, 10)),
        ev('a', UsageEventType.activityPaused, DateTime(2026, 11, 30, 10, 30)),
        ev('a', UsageEventType.activityResumed, t(3, 10)),
        ev('a', UsageEventType.activityPaused, t(3, 10, 30)),
        // Diese Woche Mo 7.12.: A 90 min, davon 30 min nachts (23:00–23:30)
        ev('a', UsageEventType.activityResumed, t(7, 9)),
        ev('a', UsageEventType.activityPaused, t(7, 10)),
        ev('a', UsageEventType.activityResumed, t(7, 23)),
        ev('a', UsageEventType.activityPaused, t(7, 23, 30)),
        // Heute: B 50 min, eine Entsperrung
        ev('android', UsageEventType.keyguardHidden, t(10, 8)),
        ev('b', UsageEventType.activityResumed, t(10, 8)),
        ev('b', UsageEventType.activityPaused, t(10, 8, 50)),
      ]);
      await DailyAggregator(db).update(now: now);
    });

    tearDown(() => db.close());

    test('Auswertung: Vorwoche, Nacht, Entsperrungen, Limits', () async {
      await db.setLimit('b', 45);
      final data = await InsightsRepository(db).load(now);
      expect(data.days, hasLength(14));
      expect(data.comparedDays, 4, reason: 'Mo bis Do');
      expect(data.thisWeek, min(90 + 50));
      expect(data.lastWeek, min(60));
      final mo = data.days.indexWhere((d) => d.day == DateTime(2026, 12, 7));
      expect(data.night[mo], min(30));
      expect(data.nightApps.first, ('a', min(30)));
      expect(data.days.last.unlocks, 1);
      expect(data.limits.single.exceeded, isTrue);
      expect(data.weeks, hasLength(8));
    });

    test('Limit-Benachrichtigung nur einmal pro Tag', () async {
      await db.setLimit('b', 45);
      await db.setLimit('a', 60);
      expect(await checkLimits(db, android, now), 1);
      expect(android.notifications.single.$2, contains('Beta'));
      expect(await checkLimits(db, android, now), 0, reason: 'heute schon gemeldet');
      await db.setLimit('b', null);
      expect(await db.limits(), {'a': 60});
    });
  });
}
