import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/data/database.dart';
import 'package:tracking_app/data/harvester.dart';
import 'package:tracking_app/data/insights_repository.dart';
import 'package:tracking_app/data/quests.dart';
import 'package:tracking_app/data/recap.dart';
import 'package:tracking_app/usage/period.dart';
import 'package:tracking_app/usage/period_stats.dart';
import 'package:tracking_app/util/days.dart';
import 'package:usage_collector/usage_collector.dart';

import 'fakes.dart';

DateTime t(int d, int h, [int m = 0]) => DateTime(2026, 12, d, h, m);

UsageEvent ev(String pkg, int type, DateTime time) =>
    UsageEvent(package: pkg, className: 'Main', type: type, time: time);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('Tagesaufgaben: drei verschiedene, fest pro Tag, Zeit immer dabei', () {
    final seen = <String>{};
    var day = DateTime(2026, 1, 1);
    for (var i = 0; i < 60; i++) {
      final ids = questIdsOf(day);
      expect(ids, hasLength(3));
      expect(ids.toSet(), hasLength(3));
      expect(ids.first, 'time');
      expect(questIdsOf(day.add(const Duration(hours: 20))), ids);
      seen.addAll(ids);
      day = nextDay(day);
    }
    expect(seen.length, greaterThan(6), reason: 'Abwechslung');
    // Keine Aufgaben, die an eine Uhrzeit gebunden sind
    expect(seen.intersection({'morning', 'evening', 'golden'}), isEmpty);
  });

  test('Durchschnitt der Woche ohne den angebrochenen Tag', () {
    final week = Period.containing(PeriodKind.week, t(2, 12));
    DayTotal d(int day, int h) => DayTotal(
      t(day, 0),
      appTime: Duration(hours: h),
      hasData: h > 0,
    );
    final data = PeriodData(
      period: week,
      days: [d(1, 4), d(2, 1)],
      apps: const [],
      runningDay: dayKey(t(2, 12)),
      compareAvgPerDay: const Duration(hours: 4),
    );
    expect(data.avgPerDay, const Duration(hours: 4), reason: 'heute (1 h bisher) zählt nicht');
    expect(data.avgExcludesToday, isTrue);
    expect(data.change, 0);

    final onlyToday = PeriodData(
      period: week,
      days: [d(2, 1)],
      apps: const [],
      runningDay: dayKey(t(2, 12)),
      compareAvgPerDay: const Duration(hours: 4),
    );
    expect(onlyToday.change, isNull, reason: 'nur der angebrochene Tag: kein Vergleich');
  });

  group('mit Datenbank', () {
    late AppDatabase db;
    late FakeCollector android;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      android = FakeCollector();
    });

    tearDown(() => db.close());

    test('Fortschritt, Abholen nur wenn geschafft, nur einmal', () async {
      // 2.12.: drei Apps, insgesamt 4 h, eine Sitzung 2 h
      android.events.addAll([
        ev('a', UsageEventType.activityResumed, t(2, 8)),
        ev('a', UsageEventType.activityPaused, t(2, 10)),
        ev('b', UsageEventType.activityResumed, t(2, 10)),
        ev('b', UsageEventType.activityPaused, t(2, 11)),
        ev('c', UsageEventType.activityResumed, t(2, 21)),
        ev('c', UsageEventType.activityPaused, t(2, 22)),
      ]);
      await Harvester(db, android, now: () => t(2, 23)).run(source: 'App');

      final q = await loadQuests(db, t(2, 23));
      final time = q.quests.first;
      expect(time.id, 'time');
      expect(time.value, 240);
      expect(time.target, 120, reason: 'ohne Vorgeschichte 2 h');
      expect(time.done, isTrue);

      expect(await claimQuest(db, t(2, 23), 'time', t(2, 23)), questReward);
      expect(await claimQuest(db, t(2, 23), 'time', t(2, 23)), 0, reason: 'schon abgeholt');
      expect((await loadQuests(db, t(2, 23))).quests.first.claimed, isTrue);

      for (final other in q.quests.skip(1).where((x) => !x.done)) {
        expect(await claimQuest(db, t(2, 23), other.id, t(2, 23)), 0, reason: other.id);
      }
      if (!q.allDone) expect(await claimQuest(db, t(2, 23), 'all', t(2, 23)), 0);
    });

    test('Geschaffte Aufgaben von gestern werden nachträglich gutgeschrieben', () async {
      android.events.addAll([
        ev('a', UsageEventType.activityResumed, t(2, 8)),
        ev('a', UsageEventType.activityPaused, t(2, 12)),
      ]);
      await Harvester(db, android, now: () => t(3, 7)).run(source: 'App');
      final yesterday = await loadQuests(db, t(2, 12));
      final done = yesterday.quests.where((q) => q.done).length;
      expect(done, greaterThan(0));
      await checkQuests(db, android, t(3, 7));
      final again = await loadQuests(db, t(2, 12));
      expect(again.quests.where((q) => q.claimed), hasLength(done));
      expect(await db.cookieBalance(), greaterThanOrEqualTo(done * questReward));
    });

    test('Vorwochenvergleich bis zur gleichen Uhrzeit, Wochenrückblick sonntags', () async {
      // Vorwoche Mi 25.11.: 9–12 und 20–22 Uhr; diese Woche Mi 2.12.: 9–11 Uhr
      android.events.addAll([
        ev('a', UsageEventType.activityResumed, DateTime(2026, 11, 25, 9)),
        ev('a', UsageEventType.activityPaused, DateTime(2026, 11, 25, 12)),
        ev('a', UsageEventType.activityResumed, DateTime(2026, 11, 25, 20)),
        ev('a', UsageEventType.activityPaused, DateTime(2026, 11, 25, 22)),
        ev('a', UsageEventType.activityResumed, t(2, 9)),
        ev('a', UsageEventType.activityPaused, t(2, 11)),
      ]);
      await Harvester(db, android, now: () => t(2, 12)).run(source: 'App');
      final launchers = <String>{};
      // Vorwoche bis Mi 12:00 → 3 h (nicht die 2 h am Abend)
      final before = await appTimeBetween(
        db,
        DateTime(2026, 11, 23),
        sameTimeDaysAgo(t(2, 12), 7),
        launchers,
      );
      expect(before['a'], const Duration(hours: 3));
      final insights = await InsightsRepository(db).load(t(2, 12));
      expect(insights.lastWeek, const Duration(hours: 3));
      expect(insights.thisWeek, const Duration(hours: 2));

      // Wochenrückblick: nur sonntags ab 19 Uhr, einmal
      expect(await notifyWeeklyRecap(db, android, t(2, 20)), isFalse, reason: 'Mittwoch');
      android.events.addAll([
        ev('a', UsageEventType.activityResumed, t(6, 9)),
        ev('a', UsageEventType.activityPaused, t(6, 12)),
      ]);
      await Harvester(db, android, now: () => t(6, 19, 30)).run(source: 'App');
      expect(await notifyWeeklyRecap(db, android, t(6, 19, 30)), isTrue);
      expect(android.notifications.last.$2, contains('Deine Woche'));
      expect(await notifyWeeklyRecap(db, android, t(6, 20)), isFalse, reason: 'nur einmal');
    });
  });
}
