import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/data/achievement_repository.dart';
import 'package:tracking_app/data/database.dart';
import 'package:tracking_app/data/harvester.dart';
import 'package:tracking_app/usage/achievements.dart';
import 'package:tracking_app/usage/session_builder.dart';
import 'package:tracking_app/util/categories.dart';
import 'package:usage_collector/usage_collector.dart';

import 'fakes.dart';

DateTime t(int d, int h, [int m = 0]) => DateTime(2026, 12, d, h, m);

UsageEvent ev(String pkg, int type, DateTime time) =>
    UsageEvent(package: pkg, className: 'Main', type: type, time: time);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('Stufen werden nach Zielen vergeben', () {
    final p = evaluateAchievements(
      const AchievementInput(
        totalAppTime: Duration(hours: 12),
        bestDay: Duration(hours: 5),
        longestSession: Duration(minutes: 45),
      ),
    );
    AchievementProgress of(String id) => p.firstWhere((x) => x.def.id == id);
    expect(of('screen_total').tier, 2, reason: '1 h und 10 h geschafft');
    expect(of('best_day').tier, 1, reason: '3 h geschafft, 6 h noch nicht');
    expect(of('marathon').tier, 1);
    expect(of('marathon').fraction, closeTo(0.75, 0.01), reason: '45 von 60 min');
    expect(of('social').tier, 0);
  });

  test('Erreichte Stufe bleibt bis zum Abholen stehen (5 / 5 statt 6 / 10)', () {
    final p = evaluateAchievements(const AchievementInput(totalAppTime: Duration(hours: 12)));
    final total = p.firstWhere((x) => x.def.id == 'screen_total'); // Ziele 1 h, 10 h, 50 h …
    // 1 h und 10 h erreicht, nichts abgeholt: 10 h / 10 h, voll, bereit
    var s = total.shown(2);
    expect((s.index, s.value, s.goal, s.fraction, s.ready), (1, 600, 600, 1.0, true));
    // Nur 1 h offen (10 h schon abgeholt) wäre: 1 h / 1 h
    s = total.shown(1);
    expect((s.value, s.goal), (60, 60));
    // Alles abgeholt: weiter zur nächsten Stufe, echter Wert
    s = total.shown(0);
    expect((s.index, s.value, s.goal, s.ready), (2, 720, 3000, false));
    expect(s.fraction, closeTo(720 / 3000, 0.001));
    // Kein Rekordjäger mehr (ein früher Riesen-Rekord wäre nie zu schlagen)
    expect(p.any((x) => x.def.id == 'records'), isFalse);
  });

  test('Rund um die Uhr: eine Tageszeit pro Stufe, der Reihe nach', () {
    AchievementProgress cycle(List<int> minutes) => evaluateAchievements(
      AchievementInput(bestWindows: [for (final m in minutes) Duration(minutes: m)]),
    ).firstWhere((x) => x.def.id == 'day_cycle');
    // Nachteule und Frühaufsteher gibt es nicht mehr
    expect(allAchievementDefs.any((d) => d.id == 'night_owl' || d.id == 'early_bird'), isFalse);

    // Nachts (22–24) 1 h und abends 2 h geschafft, nachmittags erst 30 min
    var p = cycle([60, 130, 30, 0, 0, 0]);
    expect(p.tier, 2);
    expect(p.def.describe(2), 'Nachmittags: 2 h zwischen 14 und 18 Uhr');
    var s = p.shown(0);
    expect((s.value, s.goal), (30, 120), reason: 'zählt die Zeit der nächsten Tageszeit');
    // Bronze und Silber offen: Silber bleibt stehen (2 h / 2 h)
    s = p.shown(2);
    expect((s.value, s.goal, s.ready), (120, 120, true));

    // Spätere Tageszeit geschafft, frühere nicht: zählt erst der Reihe nach
    p = cycle([0, 0, 0, 0, 45, 60]);
    expect(p.tier, 0);
    expect(p.def.describe(0), 'Nachts: 1 h zwischen 22 und 24 Uhr');

    // Alles geschafft, Legende = ganz früh (1–3 Uhr)
    p = cycle([60, 120, 120, 60, 45, 60]);
    expect(p.complete, isTrue);
    expect(p.def.describe(5), 'Ganz früh: 1 h zwischen 1 und 3 Uhr');
  });

  test('Kategorie-Erfolge zählen Zeit pro Kategorie', () {
    final p = evaluateAchievements(
      const AchievementInput(
        categoryTime: {
          AppCategory.game: Duration(hours: 6),
          AppCategory.video: Duration(minutes: 30),
        },
      ),
    );
    AchievementProgress of(String id) => p.firstWhere((x) => x.def.id == id);
    expect(of('cat_game').tier, 2, reason: '1 h und 5 h');
    expect(of('cat_game').def.group, 'Kategorien');
    expect(of('cat_video').tier, 0);
    expect(of('cat_video').fraction, closeTo(0.5, 0.01));
    expect(of('cat_game').def.describe(2), '20 h Spiele');
  });

  test('Level und XP', () {
    expect(levelFor(0), (1, 0, 100));
    expect(levelFor(99).$1, 1);
    expect(levelFor(100).$1, 2);
    expect(levelFor(300).$1, 3);
    expect(levelFor(650), (4, 50, 400));
  });

  test('Höchstlevel 100: danach zählen XP weiter, das Level bleibt', () {
    expect(xpForLevel(maxLevel), 495000);
    expect(levelFor(xpForLevel(maxLevel) - 1).$1, 99);
    expect(levelFor(xpForLevel(maxLevel)), (100, 0, 0));
    expect(levelFor(10000000), (100, 10000000 - 495000, 0), reason: 'kein Level 101');
  });

  test('längste Serie aufeinanderfolgender Tage, auch über Monatsgrenzen', () {
    expect(longestRun([20261129, 20261130, 20261201, 20261203]), 3);
    expect(longestRun([]), 0);
    expect(longestRun([20261231, 20270101]), 2);
  });

  test('Benachrichtigungen werden pro App gezählt', () {
    final r = buildReport(
      [
        ev('chat', UsageEventType.notificationPosted, t(1, 9)),
        ev('chat', UsageEventType.notificationPosted, t(1, 10)),
        ev('mail', UsageEventType.notificationPosted, t(1, 11)),
        ev('chat', UsageEventType.notificationPosted, t(2, 0, 5)), // anderer Tag
      ],
      t(1, 0),
      t(2, 0),
    );
    expect(r.apps['chat']!.notifications, 2);
    expect(r.apps['mail']!.notifications, 1);
    expect(r.apps['chat']!.active, Duration.zero);
  });

  group('mit Datenbank', () {
    late AppDatabase db;
    late FakeCollector android;

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      android = FakeCollector();
    });

    tearDown(() => db.close());

    test('Kennzahlen aus der Historie und Freischalten nur einmal', () async {
      android.events.addAll([
        // 1.12.: A 3 h am Stück (Marathon Gold-Ziel 180 min), nachts B 30 min
        ev('b', UsageEventType.activityResumed, t(1, 1)),
        ev('b', UsageEventType.activityPaused, t(1, 1, 30)),
        ev('a', UsageEventType.activityResumed, t(1, 9)),
        ev('a', UsageEventType.activityPaused, t(1, 12)),
        // 2.12.: A 1 h
        ev('a', UsageEventType.activityResumed, t(2, 9)),
        ev('a', UsageEventType.activityPaused, t(2, 10)),
      ]);
      android.mediaBuffer.addAll([
        for (var i = 0; i < 60; i++) ev('chat', UsageEventType.notificationPosted, t(2, 8, i)),
      ]);
      await Harvester(db, android, now: () => t(2, 20)).run(source: 'App');

      final input = await AchievementRepository(db).input(now: t(2, 20));
      expect(input.totalAppTime, const Duration(hours: 4, minutes: 30));
      expect(input.currentStreak, 2, reason: '1.12. und 2.12. je ≥ 1 h');
      expect(input.todayAppTime, const Duration(hours: 1));
      // Am 4.12. ist die Serie gerissen (3.12. ohne Nutzung)
      expect((await AchievementRepository(db).input(now: t(4, 9))).currentStreak, 0);
      // Am 3.12. morgens läuft sie noch (heute kann noch kommen)
      expect((await AchievementRepository(db).input(now: t(3, 9))).currentStreak, 2);
      expect(input.bestDay, const Duration(hours: 3, minutes: 30));
      expect(input.longestSession, const Duration(hours: 3));
      // 1–1:30 Uhr zählt für "Ganz früh" (1–3 Uhr), sonst keine Tageszeit
      expect(input.bestWindows, hasLength(dayCycleWindows.length));
      expect(input.bestWindows.last, const Duration(minutes: 30));
      expect(input.bestWindows.first, Duration.zero, reason: 'nichts zwischen 22 und 24 Uhr');
      expect(input.bestStreak, 2);
      expect(input.bestAppStreak, 2, reason: 'A an zwei Tagen in Folge');
      expect(input.maxNotificationsPerDay, 60);
      expect(input.totalApps, 2);
      expect(
        input.categoryTime.values.fold(Duration.zero, (s, d) => s + d),
        const Duration(hours: 4, minutes: 30),
      );

      final first = await checkAchievements(db, android, t(2, 20));
      expect(first, greaterThan(3));
      expect(android.notifications, hasLength(1), reason: 'eine Sammel-Benachrichtigung');
      expect(await checkAchievements(db, android, t(2, 21)), 0);
      expect(android.notifications, hasLength(1));

      final data = await AchievementRepository(db).load();
      expect(data.unlockedTiers, first);
      expect(data.recent, isNotEmpty);
      expect(data.xp, 270, reason: 'Stufen bringen erst nach dem Abholen XP');
      expect(data.unclaimed, hasLength(first));

      // Widget bekommt App-Zeit des Tages, Level und Nr. 1
      await updateHomeWidget(db, android, t(2, 20));
      final w = android.widgetUpdates.single;
      expect(w['dayKey'], 20261202);
      expect(w['time'], '1 h');
      expect(w['sub'], 'Nr. 1: Label a');
      expect(w['level'], data.level.$1);
    });
  });
}
