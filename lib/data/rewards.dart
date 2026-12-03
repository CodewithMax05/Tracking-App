import 'package:usage_collector/usage_collector.dart';

import '../usage/achievements.dart';
import '../usage/insights.dart';
import '../usage/session_builder.dart';
import '../usage/shop.dart';
import '../util/days.dart';
import '../util/format.dart';
import 'achievement_repository.dart';
import 'database.dart';

/// Stand von Cookies, Shop und Ausrüstung.
class RewardsData {
  final int balance;
  final Set<String> owned;

  /// Ausgerüstet (Shop-IDs)
  final String theme;
  final String appIcon;
  final String widget;
  final String shape;
  final String frame;
  final String effect;
  final String sounds;
  final String title;

  /// Ende des laufenden XP-Boosters (null = keiner aktiv)
  final DateTime? boosterUntil;

  /// Ende des laufenden Cookie-Boosters (null = keiner aktiv)
  final DateTime? cookieBoosterUntil;

  /// Tage mit Serien-Schutz
  final Set<int> frozenDays;

  /// Goldene Stunden von heute (normale + gekaufte)
  final List<TimeSpan> golden;

  const RewardsData({
    this.balance = 0,
    this.owned = const {},
    this.theme = defaultTheme,
    this.appIcon = defaultAppIcon,
    this.widget = defaultWidget,
    this.shape = defaultShape,
    this.frame = defaultFrame,
    this.effect = defaultEffect,
    this.sounds = defaultSounds,
    this.title = defaultTitle,
    this.boosterUntil,
    this.cookieBoosterUntil,
    this.frozenDays = const {},
    this.golden = const [],
  });

  bool owns(String id) => shopItem(id)?.free == true || owned.contains(id);

  /// Ausgerüstetes Teil einer Art
  String equipped(ShopKind kind) => switch (kind) {
    ShopKind.theme => theme,
    ShopKind.appIcon => appIcon,
    ShopKind.widget => widget,
    ShopKind.shape => shape,
    ShopKind.frame => frame,
    ShopKind.effect => effect,
    ShopKind.sounds => sounds,
    ShopKind.title => title,
    _ => '',
  };

  /// Die goldene Stunde, die gerade läuft (null = keine)
  TimeSpan? goldenAt(DateTime t) =>
      golden.where((w) => !t.isBefore(w.start) && t.isBefore(w.end)).firstOrNull;
}

/// Wirkzeiten eines Boosters aus den Käufen.
List<TimeSpan> boosterWindows(Iterable<Purchase> purchases, String id, Duration duration) => [
  for (final p in purchases)
    if (p.item == id)
      TimeSpan(
        DateTime.fromMillisecondsSinceEpoch(p.at),
        DateTime.fromMillisecondsSinceEpoch(p.at).add(duration),
      ),
];

/// Goldene Stunden eines Tages: die zufällige des Tages plus gekaufte
/// "Extra goldene Stunden" (je 60 Minuten ab Kauf).
List<TimeSpan> goldenWindows(DateTime day, Iterable<Purchase> purchases) {
  final h = goldenHourOf(day);
  final start = DateTime(day.year, day.month, day.day, h);
  return [
    TimeSpan(start, start.add(const Duration(hours: 1))),
    ...boosterWindows(
      purchases.where((p) => p.dayKey == dayKey(day)),
      'booster:golden',
      const Duration(hours: 1),
    ),
  ];
}

Future<RewardsData> loadRewards(AppDatabase db, DateTime now) async {
  final purchases = await db.allPurchases();
  DateTime? runningUntil(String id) {
    DateTime? until;
    for (final w in boosterWindows(purchases, id, boosterDuration)) {
      if (w.end.isAfter(now) && !w.start.isAfter(now) && (until == null || w.end.isAfter(until))) {
        until = w.end;
      }
    }
    return until;
  }

  final owned = {for (final p in purchases) p.item};
  Future<String> eq(String slot, String fallback) async {
    final id = await db.getMeta('equip:$slot');
    final item = id == null ? null : shopItem(id);
    return item != null && (item.free || owned.contains(id)) ? id! : fallback;
  }

  return RewardsData(
    balance: await db.cookieBalance(),
    owned: owned,
    theme: await eq('theme', defaultTheme),
    appIcon: await eq('icon', defaultAppIcon),
    widget: await eq('widget', defaultWidget),
    shape: await eq('shape', defaultShape),
    frame: await eq('frame', defaultFrame),
    effect: await eq('effect', defaultEffect),
    sounds: await eq('sounds', defaultSounds),
    title: await eq('title', defaultTitle),
    boosterUntil: runningUntil('booster:xp2'),
    cookieBoosterUntil: runningUntil('booster:cookies2'),
    frozenDays: {
      for (final p in purchases)
        if (p.item == 'booster:streak' && p.dayKey != null) p.dayKey!,
    },
    golden: goldenWindows(now, purchases),
  );
}

/// Ergebnis einer Gutschrift-Runde.
class CreditResult {
  final int cookies;

  /// Neu erreichte Level (noch nicht gefeiert)
  final List<int> newLevels;
  final bool goldenStarted;

  /// Neu freigeschaltete Spezialbelohnungen
  final List<ShopItem> newSpecials;

  const CreditResult(
    this.cookies,
    this.newLevels,
    this.goldenStarted, [
    this.newSpecials = const [],
  ]);
}

/// Aktive Sitzungen eines Tages ohne Startbildschirm.
Future<List<TimeSpan>> activeSpans(AppDatabase db, int day, Set<String> launchers) async => [
  for (final s in await db.sessionsOf(day))
    if (s.type == SessionType.active.index && !launchers.contains(s.packageName))
      TimeSpan(
        DateTime.fromMillisecondsSinceEpoch(s.start),
        DateTime.fromMillisecondsSinceEpoch(s.end),
      ),
];

/// Cookies für Nutzung (pro volle Stunde; goldene Stunden und Cookie-Booster
/// zählen doppelt), Tagesrekord, Level-Aufstiege und Spezialbelohnungen
/// gutschreiben. Läuft nach jeder Sammlung (App und Hintergrund-Job).
///
/// Jede Gutschrift hat einen eindeutigen Schlüssel: Laufen App und
/// Hintergrund-Job gleichzeitig, wird trotzdem nichts doppelt gebucht.
Future<CreditResult> creditCookies(
  AppDatabase db,
  UsageCollector collector,
  DateTime now, {
  AchievementsData? achievements,
}) async {
  var added = 0;
  final today = dayStart(now);
  final todayKey = dayKey(today);
  final purchases = await db.allPurchases();
  final launchers = await db.launcherPackages();
  final cookieBoost = boosterWindows(purchases, 'booster:cookies2', boosterDuration);

  // 1. Nutzung: alle Tage, die seit der letzten Runde neu berechnet wurden
  // (z. B. auch nach ein paar Tagen ohne App und ohne Hintergrund-Job)
  final since = int.tryParse(await db.getMeta('cookiesCreditedAt') ?? '');
  final from = since == null ? addDays(today, -1) : addDays(today, -30);
  for (final stat in await db.dailyStatsBetween(dayKey(from), todayKey + 1)) {
    if (since != null && stat.computedAt < since && stat.dayKey != todayKey) continue;
    final day = fromDayKey(stat.dayKey);
    final spans = await activeSpans(db, stat.dayKey, launchers);
    final bonus =
        overlapWith(spans, goldenWindows(day, purchases)) + overlapWith(spans, cookieBoost);
    final earned = (Duration(milliseconds: stat.appTimeMs) + bonus).inHours * cookiesPerHour;
    if (earned > 0) {
      added += await db.raiseCookies(
        'usage:${stat.dayKey}',
        earned,
        'Nutzung ${day.day}.${day.month}.',
        now,
      );
    }
  }
  await db.setMeta('cookiesCreditedAt', '${now.millisecondsSinceEpoch}');

  // 2. Tagesrekord (einmal pro Tag)
  final todayStat = await db.dailyStat(todayKey);
  if (todayStat != null &&
      todayStat.appTimeMs >= const Duration(minutes: 30).inMilliseconds &&
      await db.getMeta('recordBonus:$todayKey') == null) {
    final before = await db.dailyStatsBetween(0, todayKey);
    final best = before.fold(0, (m, d) => d.appTimeMs > m ? d.appTimeMs : m);
    if (before.isNotEmpty && todayStat.appTimeMs > best) {
      if (await db.addCookiesOnce('record:$todayKey', recordBonus, 'Tagesrekord', now)) {
        added += recordBonus;
      }
      await db.setMeta('recordBonus:$todayKey', '1');
    }
  }

  // 3. Level-Aufstiege
  final ach = achievements ?? await AchievementRepository(db).load(now: now);
  final level = ach.level.$1;
  final creditedLevel = int.tryParse(await db.getMeta('levelCredited') ?? '');
  final newLevels = <int>[];
  if (creditedLevel == null) {
    // Erster Lauf mit Cookies: bisherige Level nicht nachträglich belohnen
    await db.setMeta('levelCredited', '$level');
    await db.setMeta('levelSeen', '$level');
  } else if (level > creditedLevel) {
    for (var l = creditedLevel + 1; l <= level; l++) {
      if (await db.addCookiesOnce('level:$l', levelCookies(l), 'Level $l', now)) {
        added += levelCookies(l);
        newLevels.add(l);
      }
    }
    await db.setMeta('levelCredited', '$level');
  }

  // 4. Spezialbelohnungen (Level, Serie, Dezember, Jahresrückblick)
  final specials = await grantSpecials(db, level, ach.input.bestStreak, now);
  for (final item in specials) {
    await _notify(
      collector,
      item.id.hashCode & 0x7fffffff,
      '🎁 Neue Belohnung: ${item.name}',
      '${item.unlockHint}. Im Shop kannst du sie gleich anlegen.',
      channel: 'rewards',
      color: 0xFFE8A23A,
      badge: '🎁',
      tab: 'achievements',
    );
  }

  // 5. Goldene Stunde: Hinweis, falls der geplante Job ausgefallen ist
  final goldenStarted = await notifyGoldenHour(db, collector, now);
  return CreditResult(added, newLevels, goldenStarted, specials);
}

/// Bescheid geben, dass die goldene Stunde läuft (einmal pro Tag, nur in
/// den ersten 45 Minuten). Gibt true zurück, wenn gerade gemeldet.
Future<bool> notifyGoldenHour(AppDatabase db, UsageCollector collector, DateTime now) async {
  final h = goldenHourOf(now);
  final key = 'goldenNotified:${dayKey(now)}';
  if (now.hour != h || now.minute >= 45 || await db.getMeta(key) != null) return false;
  await db.setMeta(key, '1');
  await _notify(
    collector,
    0x474f4c44,
    '✨ Goldene Stunde!',
    'Bis ${h + 1}:00 Uhr gibt es doppelte Cookies für deine App-Zeit.',
    channel: 'rewards',
    color: 0xFFE8A23A,
    badge: '✨',
  );
  return true;
}

/// Reste des früheren Testmodus (nur in Test-Versionen vom 02.12.2026)
/// entfernen: Test-Cookies, Käufe und Freischaltungen seit dem Start und
/// Level, die nur durch Test-Käufe ("Sammlerstück"-Stufen) erreicht wurden.
/// Gibt zurück, ob etwas aufzuräumen war. Kann nichts freischalten.
Future<bool> removeTestModeLeftovers(AppDatabase db, DateTime now) async {
  final marker = await db.getMeta('testMode');
  if (marker == null) return false;
  final start = int.tryParse(marker);
  if (start != null) {
    await db.deleteTestData(start);
    final level = (await AchievementRepository(db).load(now: now)).level.$1;
    await db.rollbackLevelsAbove(level, start);
  }
  await db.customStatement("DELETE FROM meta WHERE key = 'testMode'");
  return true;
}

/// Spezialbelohnungen freischalten, deren Bedingung erfüllt ist.
Future<List<ShopItem>> grantSpecials(
  AppDatabase db,
  int level,
  int bestStreak,
  DateTime now,
) async {
  final owned = {for (final p in await db.allPurchases()) p.item};
  final reviewSeen = await db.getMeta('reviewSeen') != null;
  final out = <ShopItem>[];
  for (final item in shopItems.where((i) => i.special != null && !owned.contains(i.id))) {
    final ok = switch (item.special!) {
          Special.level => level >= item.minLevel,
          Special.streak30 => bestStreak >= 30,
          Special.december => now.month == 12,
          Special.yearReview => reviewSeen,
        };
    if (ok) {
      await db.addPurchase(item.id, now);
      out.add(item);
    }
  }
  return out;
}

/// Benachrichtigung zum Level-Aufstieg (Hintergrund-Job; in der App gibt
/// es stattdessen die Feier).
Future<void> notifyLevelUp(UsageCollector collector, List<int> levels) async {
  if (levels.isEmpty) return;
  final l = levels.last;
  final cookies = levels.fold(0, (s, x) => s + levelCookies(x));
  await _notify(
    collector,
    0x4c56454c,
    '🎉 Level $l erreicht!',
    '+$cookies 🍪${levels.first <= shopUnlockLevel && l >= shopUnlockLevel ? ' · Der Shop ist jetzt offen!' : ''} '
        'Öffne GetAddicted zum Feiern.',
    channel: 'achievements',
    color: 0xFF2F5D8A,
    badge: '🎉',
    tab: 'achievements',
  );
}

Future<void> _notify(
  UsageCollector collector,
  int id,
  String title,
  String text, {
  required String channel,
  int? color,
  String? badge,
  String? tab,
}) async {
  try {
    await collector.showNotification(
      id,
      title,
      text,
      channel: channel,
      color: color,
      badge: badge,
      tab: tab,
    );
  } catch (_) {
    // Benachrichtigungen sind optional
  }
}

/// Eine Erfolgsstufe abholen. Gibt die gutgeschriebenen Cookies zurück
/// (0 = war schon abgeholt oder nicht freigeschaltet). Geprüft und gebucht
/// wird in einer Transaktion, ein Doppeltipp zahlt also nicht doppelt.
Future<int> claimTier(AppDatabase db, String id, int tier, DateTime now) async {
  final def = allAchievementDefs.where((d) => d.id == id).firstOrNull;
  final cookies = tierCookies[(tier - 1).clamp(0, tierCookies.length - 1)];
  final name = tierNames[(tier - 1).clamp(0, tierNames.length - 1)];
  return db.transaction(() async {
    if (!await db.markClaimed(id, tier, now)) return 0;
    final booked = await db.addCookiesOnce(
      'claim:$id#$tier',
      cookies,
      'Erfolg: ${def?.title ?? id} ($name)',
      now,
    );
    return booked ? cookies : 0;
  });
}

/// Alle offenen Stufen abholen.
Future<int> claimAll(AppDatabase db, DateTime now) async {
  var total = 0;
  for (final key in await db.unclaimedAchievements()) {
    final [id, tier] = key.split('#');
    total += await claimTier(db, id, int.parse(tier), now);
  }
  return total;
}

/// Kauf-Ergebnis: null = gekauft, sonst der Grund.
Future<String?> buyItem(AppDatabase db, ShopItem item, int level, DateTime now) async {
  if (item.special != null) return 'Nicht kaufbar: ${item.unlockHint}.';
  if (level < item.minLevel) return 'Erst ab Level ${item.minLevel}.';
  final today = dayKey(now);
  final error = await db.transaction<String?>(() async {
    final rewards = await loadRewards(db, now);
    if (!item.consumable && rewards.owns(item.id)) return 'Schon gekauft.';
    if (rewards.balance < item.price) {
      return 'Es fehlen noch ${item.price - rewards.balance} Cookies.';
    }
    String until(DateTime t) => formatTime(t).substring(0, 5);
    switch (item.id) {
      case 'booster:streak' when rewards.frozenDays.contains(today):
        return 'Heute ist schon geschützt.';
      case 'booster:xp2' when rewards.boosterUntil != null:
        return 'Es läuft schon ein XP-Booster (bis ${until(rewards.boosterUntil!)} Uhr).';
      case 'booster:cookies2' when rewards.cookieBoosterUntil != null:
        return 'Es läuft schon ein Cookie-Booster (bis ${until(rewards.cookieBoosterUntil!)} Uhr).';
      case 'booster:golden'
          when (await db.allPurchases()).any((p) => p.item == item.id && p.dayKey == today):
        return 'Heute gab es schon eine extra goldene Stunde.';
    }
    await db.addCookies(-item.price, 'Kauf: ${item.name}', now);
    final perDay = item.id == 'booster:streak' || item.id == 'booster:golden';
    await db.addPurchase(item.id, now, dayKey: perDay ? today : null);
    return null;
  });
  // Gekaufte Designs gleich anlegen
  if (error == null && !item.consumable) await equipItem(db, item);
  return error;
}

Future<void> equipItem(AppDatabase db, ShopItem item) async {
  final slot = switch (item.kind) {
    ShopKind.theme => 'theme',
    ShopKind.appIcon => 'icon',
    ShopKind.widget => 'widget',
    ShopKind.shape => 'shape',
    ShopKind.frame => 'frame',
    ShopKind.effect => 'effect',
    ShopKind.sounds => 'sounds',
    ShopKind.title => 'title',
    _ => null,
  };
  if (slot != null) await db.setMeta('equip:$slot', item.id);
}
