import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/data/achievement_repository.dart';
import 'package:tracking_app/data/aggregator.dart';
import 'package:tracking_app/data/database.dart';
import 'package:tracking_app/data/harvester.dart';
import 'package:tracking_app/data/insights_repository.dart';
import 'package:usage_collector/usage_collector.dart';

import 'fakes.dart';

UsageEvent ev(String pkg, int type, DateTime t) =>
    UsageEvent(package: pkg, className: 'Main', type: type, time: t);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('alte Rohdaten werden gelöscht, Statistiken und Erfolge bleiben', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final android = FakeCollector();
    final old = DateTime(2026, 1, 10, 10);
    final recent = DateTime(2026, 6, 1, 10);
    await db.insertEvents([
      ev('a', UsageEventType.activityResumed, old),
      ev('a', UsageEventType.activityPaused, old.add(const Duration(hours: 2))),
      ev('a', UsageEventType.activityResumed, recent),
      ev('a', UsageEventType.activityPaused, recent.add(const Duration(minutes: 30))),
    ]);
    final now = DateTime(2026, 6, 2, 12);
    await DailyAggregator(db).update(now: now);
    final before = (await AchievementRepository(db).input()).totalAppTime;

    final h = Harvester(db, android, now: () => now);
    expect(await h.prune(now), 2, reason: 'Januar ist älter als 90 Tage');
    expect(await db.eventCount(), 2);
    expect(await h.prune(now), 0, reason: 'höchstens einmal pro Woche');

    // Tageswert vom Januar ist noch da, Erfolge zählen ihn weiter mit
    expect((await db.dailyStat(20260110))!.appTimeMs, const Duration(hours: 2).inMilliseconds);
    expect((await AchievementRepository(db).input()).totalAppTime, before);

    // Neue Rechenlogik: Januar wird NICHT mit leeren Rohdaten überschrieben
    await db.setMeta('engineVersion', '0');
    await DailyAggregator(db).update(now: now);
    expect((await db.dailyStat(20260110))!.appTimeMs, const Duration(hours: 2).inMilliseconds);
    await db.close();
  });

  test('Tageslimit gilt pro Tag und beginnt am nächsten Tag von vorn', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final android = FakeCollector();
    await db.insertEvents([
      ev('a', UsageEventType.activityResumed, DateTime(2026, 6, 1, 10)),
      ev('a', UsageEventType.activityPaused, DateTime(2026, 6, 1, 11)),
      ev('a', UsageEventType.activityResumed, DateTime(2026, 6, 2, 10)),
      ev('a', UsageEventType.activityPaused, DateTime(2026, 6, 2, 10, 10)),
    ]);
    await DailyAggregator(db).update(now: DateTime(2026, 6, 2, 12));
    await db.setLimit('a', 30);
    expect(await checkLimits(db, android, DateTime(2026, 6, 1, 23)), 1, reason: '60 von 30 min');
    expect(
      await checkLimits(db, android, DateTime(2026, 6, 2, 12)),
      0,
      reason: 'neuer Tag: erst 10 min',
    );
    await db.close();
  });
}
