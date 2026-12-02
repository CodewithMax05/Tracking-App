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

  /// Ausgerüstet: theme, shape, title
  final String theme;
  final String shape;
  final String title;
  final String appIcon;

  /// Ende des laufenden XP-Boosters (null = keiner aktiv)
  final DateTime? boosterUntil;

  /// Tage mit Serien-Schutz
  final Set<int> frozenDays;
  final List<CookieEntry> recent;

  const RewardsData({
    this.balance = 0,
    this.owned = const {},
    this.theme = defaultTheme,
    this.shape = defaultShape,
    this.title = defaultTitle,
    this.appIcon = defaultAppIcon,
    this.boosterUntil,
    this.frozenDays = const {},
    this.recent = const [],
  });

  bool owns(String id) => shopItem(id)?.free == true || owned.contains(id);
}

Future<RewardsData> loadRewards(AppDatabase db, DateTime now) async {
  final purchases = await db.allPurchases();
  DateTime? boosterUntil;
  for (final p in purchases.where((p) => p.item == 'booster:xp2')) {
    final end = DateTime.fromMillisecondsSinceEpoch(p.at).add(boosterDuration);
    if (end.isAfter(now) && (boosterUntil == null || end.isAfter(boosterUntil))) {
      boosterUntil = end;
    }
  }
  return RewardsData(
    balance: await db.cookieBalance(),
    owned: {for (final p in purchases) p.item},
    theme: await db.getMeta('equip:theme') ?? defaultTheme,
    shape: await db.getMeta('equip:shape') ?? defaultShape,
    title: await db.getMeta('equip:title') ?? defaultTitle,
    appIcon: await db.getMeta('equip:icon') ?? defaultAppIcon,
    boosterUntil: boosterUntil,
    frozenDays: {
      for (final p in purchases)
        if (p.item == 'booster:streak' && p.dayKey != null) p.dayKey!,
    },
    recent: await db.recentCookies(),
  );
}

/// Ergebnis einer Gutschrift-Runde.
class CreditResult {
  final int cookies;

  /// Neu erreichte Level (noch nicht gefeiert)
  final List<int> newLevels;
  final bool goldenStarted;

  const CreditResult(this.cookies, this.newLevels, this.goldenStarted);
}

/// App-Zeit eines Tages in der goldenen Stunde (zählt doppelt).
Future<Duration> goldenOverlap(AppDatabase db, DateTime day) async {
  final launchers = await db.launcherPackages();
  final spans = [
    for (final s in await db.sessionsOf(dayKey(day)))
      if (s.type == SessionType.active.index && !launchers.contains(s.packageName))
        TimeSpan(
          DateTime.fromMillisecondsSinceEpoch(s.start),
          DateTime.fromMillisecondsSinceEpoch(s.end),
        ),
  ];
  final h = goldenHourOf(day);
  return usageInWindow(spans, day, h, h + 1);
}

/// Cookies für Nutzung (pro volle Stunde, goldene Stunde doppelt),
/// Tagesrekord und Level-Aufstiege gutschreiben. Läuft nach jeder Sammlung
/// (App und Hintergrund-Job) und schreibt nur gut, was neu dazugekommen ist.
Future<CreditResult> creditCookies(AppDatabase db, UsageCollector collector, DateTime now) async {
  var added = 0;
  final today = dayStart(now);

  // 1. Nutzung: gestern (falls dort noch etwas nachgekommen ist) und heute
  for (final day in [addDays(today, -1), today]) {
    final key = dayKey(day);
    final stat = await db.dailyStat(key);
    if (stat == null) continue;
    final points = Duration(milliseconds: stat.appTimeMs) + await goldenOverlap(db, day);
    final earned = points.inHours * cookiesPerHour;
    final metaKey = 'cookiesEarned:$key';
    final credited = int.tryParse(await db.getMeta(metaKey) ?? '') ?? 0;
    if (earned > credited) {
      await db.addCookies(earned - credited, 'Nutzung ${day.day}.${day.month}.', now);
      await db.setMeta(metaKey, '$earned');
      added += earned - credited;
    }
  }

  // 2. Tagesrekord (einmal pro Tag)
  final todayKey = dayKey(today);
  final todayStat = await db.dailyStat(todayKey);
  if (todayStat != null &&
      todayStat.appTimeMs >= const Duration(minutes: 30).inMilliseconds &&
      await db.getMeta('recordBonus:$todayKey') == null) {
    final before = await db.dailyStatsBetween(0, todayKey);
    final best = before.fold(0, (m, d) => d.appTimeMs > m ? d.appTimeMs : m);
    if (before.isNotEmpty && todayStat.appTimeMs > best) {
      await db.addCookies(recordBonus, 'Tagesrekord', now);
      await db.setMeta('recordBonus:$todayKey', '1');
      added += recordBonus;
    }
  }

  // 3. Level-Aufstiege
  final ach = await AchievementRepository(db).load(now: now);
  final level = ach.level.$1;
  final creditedLevel = int.tryParse(await db.getMeta('levelCredited') ?? '');
  final newLevels = <int>[];
  if (creditedLevel == null) {
    // Erster Lauf mit Cookies: bisherige Level nicht nachträglich belohnen
    await db.setMeta('levelCredited', '$level');
    await db.setMeta('levelSeen', '$level');
  } else if (level > creditedLevel) {
    for (var l = creditedLevel + 1; l <= level; l++) {
      await db.addCookies(levelCookies(l), 'Level $l', now);
      added += levelCookies(l);
      newLevels.add(l);
    }
    await db.setMeta('levelCredited', '$level');
  }

  // 4. Goldene Stunde: einmal pro Tag Bescheid geben, wenn sie läuft
  final golden = goldenHourOf(today);
  var goldenStarted = false;
  if (now.hour == golden && await db.getMeta('goldenNotified:$todayKey') == null) {
    await db.setMeta('goldenNotified:$todayKey', '1');
    goldenStarted = true;
    await _notify(
      collector,
      0x474f4c44,
      '✨ Goldene Stunde!',
      'Bis ${golden + 1}:00 Uhr gibt es doppelte Cookies für deine App-Zeit.',
      channel: 'rewards',
      color: 0xFFE8A23A,
      badge: '✨',
    );
  }
  return CreditResult(added, newLevels, goldenStarted);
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
    '+$cookies 🍪${l == shopUnlockLevel ? ' · Der Shop ist jetzt offen!' : ''} Öffne GetAddicted zum Feiern.',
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
/// (0 = war schon abgeholt oder nicht freigeschaltet).
Future<int> claimTier(AppDatabase db, String id, int tier, DateTime now) async {
  final key = '$id#$tier';
  if (!(await db.unclaimedAchievements()).contains(key)) return 0;
  final def = allAchievementDefs.where((d) => d.id == id).firstOrNull;
  final cookies = tierCookies[(tier - 1).clamp(0, tierCookies.length - 1)];
  await db.transaction(() async {
    await db.markClaimed(id, tier, now);
    await db.addCookies(cookies, 'Erfolg: ${def?.title ?? id} (${tierNames[tier - 1]})', now);
  });
  return cookies;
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
  if (level < item.minLevel) return 'Erst ab Level ${item.minLevel}.';
  final rewards = await loadRewards(db, now);
  if (!item.consumable && rewards.owns(item.id)) return 'Schon gekauft.';
  if (rewards.balance < item.price) {
    return 'Es fehlen noch ${item.price - rewards.balance} Cookies.';
  }
  final today = dayKey(now);
  if (item.kind == ShopKind.streakFreeze && rewards.frozenDays.contains(today)) {
    return 'Heute ist schon geschützt.';
  }
  if (item.kind == ShopKind.booster && rewards.boosterUntil != null) {
    return 'Es läuft schon ein Booster (bis ${formatTime(rewards.boosterUntil!).substring(0, 5)} Uhr).';
  }
  await db.transaction(() async {
    await db.addCookies(-item.price, 'Kauf: ${item.name}', now);
    await db.addPurchase(item.id, now, dayKey: item.kind == ShopKind.streakFreeze ? today : null);
  });
  // Gekaufte Designs gleich anziehen
  if (!item.consumable) await equipItem(db, item);
  return null;
}

Future<void> equipItem(AppDatabase db, ShopItem item) async {
  final slot = switch (item.kind) {
    ShopKind.theme => 'theme',
    ShopKind.shape => 'shape',
    ShopKind.title => 'title',
    ShopKind.appIcon => 'icon',
    _ => null,
  };
  if (slot != null) await db.setMeta('equip:$slot', item.id);
}
