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
      expect(await buyItem(db, booster, 5, t(2, 9)), startsWith('Es läuft schon ein XP-Booster'));

      final r = await loadRewards(db, t(2, 20));
      expect(r.boosterUntil, t(3, 8, 30));
      final xpAfter = (await AchievementRepository(db).load(now: t(2, 20))).xp;
      expect(xpAfter - xpBefore, 60, reason: 'die Stunde am 2.12. zählt doppelt');

      // Nach Ablauf wieder kaufbar
      expect(await buyItem(db, booster, 5, t(3, 9)), isNull);
    });

    test('Doppeltipp und gleichzeitige Läufe buchen nichts doppelt', () async {
      await checkAchievements(db, android, t(2, 20));
      final [id, tier] = (await db.unclaimedAchievements()).first.split('#');
      final balance = await db.cookieBalance();
      final results = await Future.wait([
        claimTier(db, id, int.parse(tier), t(2, 20)),
        claimTier(db, id, int.parse(tier), t(2, 20)),
      ]);
      expect(results.where((c) => c > 0), hasLength(1), reason: 'nur ein Tipp zählt');
      expect(await db.cookieBalance(), balance + tierCookies[int.parse(tier) - 1]);

      // Gutschriften mit Schlüssel nur einmal
      expect(await db.addCookiesOnce('test:1', 5, 'Test', t(2, 20)), isTrue);
      expect(await db.addCookiesOnce('test:1', 5, 'Test', t(2, 20)), isFalse);
      // Nutzung eines Tages wächst mit, wird aber nie weniger
      expect(await db.raiseCookies('usage:x', 30, 'Test', t(2, 20)), 30);
      expect(await db.raiseCookies('usage:x', 50, 'Test', t(2, 20)), 20);
      expect(await db.raiseCookies('usage:x', 40, 'Test', t(2, 20)), 0);

      // App und Hintergrund gleichzeitig: Kontostand wie bei einem Lauf
      final before = await db.cookieBalance();
      await Future.wait([
        creditCookies(db, android, t(2, 20)),
        creditCookies(db, android, t(2, 20)),
      ]);
      final once = await db.cookieBalance() - before;
      await creditCookies(db, android, t(2, 21));
      expect(await db.cookieBalance() - before, once);
    });

    test('Verpasste Tage werden nachgeholt', () async {
      await creditCookies(db, android, t(2, 20));
      final before = await db.cookieBalance();
      // Handy war zwei Tage "aus" für die App: 3.12. 2 h, 4.12. 2 h
      android.events.addAll([
        ev('a', UsageEventType.activityResumed, t(3, 9)),
        ev('a', UsageEventType.activityPaused, t(3, 11)),
        ev('a', UsageEventType.activityResumed, t(4, 9)),
        ev('a', UsageEventType.activityPaused, t(4, 11)),
      ]);
      await Harvester(db, android, now: () => t(5, 8)).run(source: 'App');
      final r = await creditCookies(db, android, t(5, 8));
      final expected = (2 + golden(3, 9, 11)) * 10 + (2 + golden(4, 9, 11)) * 10;
      // dazu Cookies für Level, die durch die neue App-Zeit erreicht wurden
      final levels = r.newLevels.fold(0, (s, l) => s + levelCookies(l));
      expect(await db.cookieBalance() - before, expected + levels);
    });

    test('Cookie-Booster und extra goldene Stunde zählen doppelt', () async {
      await db.addCookies(1000, 'Test', t(2, 8));
      expect(await buyItem(db, shopItem('booster:cookies2')!, 5, t(2, 8, 30)), isNull);
      expect(
        await buyItem(db, shopItem('booster:cookies2')!, 5, t(2, 9)),
        startsWith('Es läuft schon ein Cookie-Booster'),
      );
      final before = await db.cookieBalance();
      await creditCookies(db, android, t(2, 20));
      // 2.12.: 1 h App-Zeit + 1 h Booster (+ evtl. goldene Stunde, stapelt)
      final day2 = (2 + golden(2, 9, 10)) * 10;
      final day1 = (3 + golden(1, 9, 12)) * 10;
      expect(await db.cookieBalance() - before, day1 + day2);

      final golden2 = shopItem('booster:golden')!;
      expect(await buyItem(db, golden2, 5, t(2, 21)), isNull);
      expect(
        await buyItem(db, golden2, 5, t(2, 21, 30)),
        'Heute gab es schon eine extra goldene Stunde.',
      );
      final r = await loadRewards(db, t(2, 21, 10));
      expect(r.goldenAt(t(2, 21, 10))?.end, t(2, 22), reason: 'läuft 60 min ab Kauf');
    });

    test('Reste des alten Testmodus: alles weg, echte Gutschriften bleiben', () async {
      await creditCookies(db, android, t(2, 20));
      final before = await db.cookieBalance();
      final owned = (await loadRewards(db, t(2, 20))).owned;

      final start = t(2, 21).millisecondsSinceEpoch;
      await db.setMeta('testMode', '$start');
      await db.addCookiesOnce('test:cookies', 10000, 'Testmodus', t(2, 21));
      await grantSpecials(db, 30, 30, t(2, 21));
      expect(await buyItem(db, shopItem('theme:neon')!, 30, t(2, 21, 5)), isNull);
      expect((await loadRewards(db, t(2, 21, 5))).theme, 'theme:neon');
      // Echte Nutzung während des Tests
      await db.raiseCookies('usage:test', 40, 'Nutzung', t(2, 21, 10));
      // Level, das nur durch Test-Käufe erreicht wurde
      await db.addCookiesOnce('level:9', levelCookies(9), 'Level 9', t(2, 21, 12));
      await db.setMeta('levelCredited', '9');
      await db.setMeta('levelSeen', '9');

      expect(await removeTestModeLeftovers(db, t(2, 22)), isTrue);
      expect(await db.getMeta('testMode'), isNull);
      expect(await removeTestModeLeftovers(db, t(2, 23)), isFalse, reason: 'nur einmal');
      expect(await db.hasCookieRef('level:9'), isFalse, reason: 'Test-Level zurückgenommen');
      expect(int.parse((await db.getMeta('levelSeen'))!), lessThan(9));
      final r = await loadRewards(db, t(2, 22));
      expect(r.balance, before + 40, reason: 'nur die echte Gutschrift bleibt');
      expect(r.owned, owned, reason: 'Käufe und Freischaltungen aus dem Test sind weg');
      expect(r.theme, defaultTheme, reason: 'nicht mehr besessenes Thema fällt zurück');
    });

    test('Belohnungen für hohe Level: 40, 50, 60, 75, 100', () async {
      final at50 = {for (final i in await grantSpecials(db, 50, 0, t(2, 20))) i.id};
      expect(at50, containsAll(['title:veteran', 'theme:galaxy']));
      expect(at50, isNot(contains('frame:diamond')), reason: 'erst ab Level 60');
      final at100 = {for (final i in await grantSpecials(db, 100, 0, t(2, 20))) i.id};
      expect(
        at100,
        containsAll(['frame:diamond', 'effect:diamonds', 'title:icon', 'title:max', 'frame:max']),
      );
      expect(await buyItem(db, shopItem('frame:max')!, 99, t(2, 20)), contains('Level 100'));
    });

    test('Spezialbelohnungen: nicht kaufbar, werden freigeschaltet', () async {
      final rainbow = shopItem('theme:rainbow')!;
      expect(await buyItem(db, rainbow, 30, t(2, 20)), 'Nicht kaufbar: Belohnung für Level 10.');
      expect((await loadRewards(db, t(2, 20))).owns(rainbow.id), isFalse);

      final got = await grantSpecials(db, 10, 0, t(2, 20));
      expect(got.map((i) => i.id), containsAll(['theme:rainbow', 'theme:winter']));
      expect(got.map((i) => i.id), isNot(contains('frame:holo')), reason: 'erst ab Level 15');
      expect(await grantSpecials(db, 10, 0, t(2, 20)), isEmpty, reason: 'nur einmal');

      // Serie 30 Tage → Flammen-Rahmen, Jahresrückblick → Titel
      await db.setMeta('reviewSeen', '2026');
      final more = await grantSpecials(db, 10, 30, t(2, 20));
      expect(more.map((i) => i.id), containsAll(['frame:flames', 'title:timetraveler']));
      final r = await loadRewards(db, t(2, 20));
      expect(r.owns('theme:rainbow') && r.owns('frame:flames'), isTrue);
    });
  });
}
