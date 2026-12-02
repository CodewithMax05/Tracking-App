import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/data/achievement_repository.dart';
import 'package:tracking_app/data/database.dart';
import 'package:tracking_app/data/harvester.dart';
import 'package:tracking_app/data/rewards.dart';
import 'package:tracking_app/usage/shop.dart';
import 'package:tracking_app/util/days.dart';
import 'package:usage_collector/usage_collector.dart';

import 'fakes.dart';

DateTime t(int d, int h, [int m = 0]) => DateTime(2026, 12, d, h, m);

UsageEvent ev(String pkg, int type, DateTime time) =>
    UsageEvent(package: pkg, className: 'Main', type: type, time: time);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  test('Goldene Stunde: fest pro Tag, zwischen 9 und 21 Uhr, wechselt', () {
    final hours = <int>{};
    var day = DateTime(2026, 1, 1);
    for (var i = 0; i < 365; i++) {
      final h = goldenHourOf(day);
      expect(h, inInclusiveRange(9, 21));
      expect(goldenHourOf(day.add(const Duration(hours: 15))), h, reason: 'gleicher Tag');
      hours.add(h);
      day = nextDay(day);
    }
    expect(hours.length, greaterThan(8), reason: 'nicht immer dieselbe Stunde');
  });

  group('mit Datenbank', () {
    late AppDatabase db;
    late FakeCollector android;

    setUp(() async {
      db = AppDatabase(NativeDatabase.memory());
      android = FakeCollector();
      android.events.addAll([
        // 1.12.: 3 h, 2.12.: 1 h
        ev('a', UsageEventType.activityResumed, t(1, 9)),
        ev('a', UsageEventType.activityPaused, t(1, 12)),
        ev('a', UsageEventType.activityResumed, t(2, 9)),
        ev('a', UsageEventType.activityPaused, t(2, 10)),
      ]);
      await Harvester(db, android, now: () => t(2, 20)).run(source: 'App');
    });

    tearDown(() => db.close());

    int golden(int d, int from, int to) {
      final h = goldenHourOf(t(d, 0));
      return h >= from && h < to ? 1 : 0;
    }

    test('Cookies pro Stunde, goldene Stunde doppelt, nur einmal gutgeschrieben', () async {
      final r = await creditCookies(db, android, t(2, 20));
      // gestern 3 h (+1, falls die goldene Stunde darin lag), heute 1 h
      final expected = (3 + golden(1, 9, 12)) * 10 + (1 + golden(2, 9, 10)) * 10;
      expect(r.cookies, expected);
      expect(r.newLevels, isEmpty, reason: 'erster Lauf belohnt alte Level nicht');
      expect(await db.cookieBalance(), expected);

      final again = await creditCookies(db, android, t(2, 20, 30));
      expect(again.cookies, 0);
      expect(await db.cookieBalance(), expected);
    });

    test('Erfolge abholen: Cookies, XP, nur einmal', () async {
      await creditCookies(db, android, t(2, 20));
      final first = await checkAchievements(db, android, t(2, 20));
      expect(first, greaterThan(0));
      expect(android.notifications.last.$3, contains('zum Abholen'));

      final before = await AchievementRepository(db).load(now: t(2, 20));
      expect(before.unclaimed, hasLength(first));
      expect(before.xp, 240, reason: 'nur App-Zeit, nichts abgeholt');

      final balance = await db.cookieBalance();
      final [id, tier] = before.unclaimed.first.split('#');
      final got = await claimTier(db, id, int.parse(tier), t(2, 20));
      expect(got, tierCookies[int.parse(tier) - 1]);
      expect(await claimTier(db, id, int.parse(tier), t(2, 20)), 0, reason: 'schon abgeholt');

      final rest = await claimAll(db, t(2, 20));
      final after = await AchievementRepository(db).load(now: t(2, 20));
      expect(after.unclaimed, isEmpty);
      expect(after.xp, 240 + 50 * first);
      expect(await db.cookieBalance(), balance + got + rest);

      // Abholen bringt XP → Level-Aufstieg wird mit Cookies belohnt
      final levelBefore = before.level.$1;
      final credit = await creditCookies(db, android, t(2, 20));
      if (after.level.$1 > levelBefore) {
        expect(credit.newLevels.last, after.level.$1);
        expect(credit.cookies, credit.newLevels.fold(0, (s, l) => s + levelCookies(l)));
      }
    });

    test('Shop: Level, Kontostand, Besitz, Anlegen', () async {
      final sunset = shopItem('theme:sunset')!;
      expect(await buyItem(db, sunset, 4, t(2, 20)), 'Erst ab Level 5.');
      expect(await buyItem(db, sunset, 5, t(2, 20)), startsWith('Es fehlen noch 400'));

      await db.addCookies(1000, 'Test', t(2, 20));
      expect(await buyItem(db, sunset, 5, t(2, 20)), isNull);
      var r = await loadRewards(db, t(2, 20));
      expect(r.balance, 600);
      expect(r.theme, 'theme:sunset', reason: 'gleich angelegt');
      expect(await buyItem(db, sunset, 5, t(2, 20)), 'Schon gekauft.');

      await equipItem(db, shopItem(defaultTheme)!);
      r = await loadRewards(db, t(2, 20));
      expect(r.theme, defaultTheme);
      expect(r.owns('theme:sunset'), isTrue);
      expect(r.owns(defaultShape), isTrue, reason: 'Gratis-Sachen gehören jedem');

      // App-Icon: kaufen legt es an
      expect(r.appIcon, defaultAppIcon);
      await db.addCookies(300, 'Test', t(2, 20));
      expect(await buyItem(db, shopItem('icon:sunset')!, 5, t(2, 20)), isNull);
      expect((await loadRewards(db, t(2, 20))).appIcon, 'icon:sunset');
      expect(await buyItem(db, shopItem('icon:gold')!, 5, t(2, 20)), 'Erst ab Level 10.');

      // Serien-Schutz: einmal pro Tag
      final freeze = shopItem('booster:streak')!;
      expect(await buyItem(db, freeze, 5, t(2, 20)), isNull);
      expect(await buyItem(db, freeze, 5, t(2, 21)), 'Heute ist schon geschützt.');
      r = await loadRewards(db, t(2, 21));
      expect(r.frozenDays, {dayKey(t(2, 0))});
      expect(r.balance, 450);
    });

    test('XP-Booster verdoppelt XP für 24 h', () async {
      await db.addCookies(1000, 'Test', t(2, 8));
      final xpBefore = (await AchievementRepository(db).load(now: t(2, 20))).xp;
      final booster = shopItem('booster:xp2')!;
      expect(await buyItem(db, booster, 5, t(2, 8, 30)), isNull);
      expect(await buyItem(db, booster, 5, t(2, 9)), startsWith('Es läuft schon ein Booster'));

      final r = await loadRewards(db, t(2, 20));
      expect(r.boosterUntil, t(3, 8, 30));
      final xpAfter = (await AchievementRepository(db).load(now: t(2, 20))).xp;
      expect(xpAfter - xpBefore, 60, reason: 'die Stunde am 2.12. zählt doppelt');

      // Nach Ablauf wieder kaufbar
      expect(await buyItem(db, booster, 5, t(3, 9)), isNull);
    });
  });
}
