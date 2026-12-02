import 'package:usage_collector/usage_collector.dart';

import '../usage/achievements.dart';
import '../usage/insights.dart';
import '../usage/shop.dart';
import '../usage/session_builder.dart';
import '../util/categories.dart';
import '../util/days.dart';
import '../util/format.dart';
import 'aggregator.dart';
import 'database.dart';
import 'rewards.dart';

/// Alles für die Seite "Erfolge".
class AchievementsData {
  final AchievementInput input;
  final List<AchievementProgress> progress;
  final int xp;

  /// Freischalt-Zeitpunkt je Erfolg und Stufe (Schlüssel "id#stufe").
  final Map<String, DateTime> unlockedAt;

  /// Noch nicht abgeholte Stufen (Schlüssel "id#stufe").
  final Set<String> unclaimed;

  const AchievementsData(
    this.input,
    this.progress,
    this.xp,
    this.unlockedAt, [
    this.unclaimed = const {},
  ]);

  bool isUnclaimed(String id, int tier) => unclaimed.contains('$id#$tier');

  /// Cookies, die gerade zum Abholen bereitliegen.
  int get claimableCookies => unclaimed.fold(0, (s, k) {
    final tier = int.parse(k.split('#').last);
    return s + tierCookies[(tier - 1).clamp(0, tierCookies.length - 1)];
  });

  (int, int, int) get level => levelFor(xp);
  int get unlockedTiers => progress.fold(0, (s, p) => s + p.tier);
  int get totalTiers => progress.fold(0, (s, p) => s + p.def.tiers.length);

  /// Zuletzt freigeschaltete Erfolge (je Erfolg nur die höchste Stufe),
  /// neueste zuerst.
  List<(AchievementDef, int, DateTime)> get recent {
    final byId = {for (final d in allAchievementDefs) d.id: d};
    final best = <String, (AchievementDef, int, DateTime)>{};
    for (final MapEntry(:key, :value) in unlockedAt.entries) {
      final [id, tierText] = key.split('#');
      final def = byId[id];
      if (def == null) continue;
      final tier = int.parse(tierText);
      if ((best[id]?.$2 ?? 0) < tier) best[id] = (def, tier, value);
    }
    return best.values.toList()..sort((a, b) => b.$3.compareTo(a.$3));
  }
}

class AchievementRepository {
  final AppDatabase db;

  AchievementRepository(this.db);

  /// Kennzahlen aus der ganzen gespeicherten Historie. Liest nur Tageswerte
  /// (vorberechnet), nicht alle Sitzungen; fehlende Tageskennzahlen älterer
  /// Tage werden einmalig aus den Sitzungen nachgetragen.
  Future<AchievementInput> input({DateTime? now}) async {
    final launchers = await db.launcherPackages();
    final today = dayStart(now ?? DateTime.now());
    final todayKey = dayKey(today);

    // Tageswerte gesamt
    var days = await db.dailyStatsBetween(0, 1 << 30);
    if (days.any((d) => d.longestSessionMs == null || d.goldenMs == null)) {
      for (final d in days.where((d) => d.longestSessionMs == null || d.goldenMs == null)) {
        final spans = [
          for (final s in await db.sessionsOf(d.dayKey))
            if (s.type == SessionType.active.index && !launchers.contains(s.packageName))
              TimeSpan(
                DateTime.fromMillisecondsSinceEpoch(s.start),
                DateTime.fromMillisecondsSinceEpoch(s.end),
              ),
        ];
        final e = dayExtras(spans, fromDayKey(d.dayKey));
        await db.updateDayExtras(
          d.dayKey,
          longestSessionMs: e.longest.inMilliseconds,
          nightMs: e.night.inMilliseconds,
          earlyMs: e.early.inMilliseconds,
          goldenMs: e.golden.inMilliseconds,
        );
      }
      days = await db.dailyStatsBetween(0, 1 << 30);
    }

    var total = Duration.zero, best = Duration.zero;
    var longest = 0, night = 0, early = 0, golden = 0, daysUsed = 0, records = 0;
    var runningBest = 0;
    final byDay = <int, int>{};
    for (final d in days) {
      final t = Duration(milliseconds: d.appTimeMs);
      total += t;
      if (t > best) best = t;
      if (d.appTimeMs > 0) daysUsed++;
      byDay[d.dayKey] = d.appTimeMs;
      if ((d.longestSessionMs ?? 0) > longest) longest = d.longestSessionMs!;
      if ((d.nightMs ?? 0) > night) night = d.nightMs!;
      if ((d.earlyMs ?? 0) > early) early = d.earlyMs!;
      if ((d.goldenMs ?? 0) >= const Duration(minutes: 15).inMilliseconds) golden++;
      // Neuer Tagesrekord: mehr als alle Tage davor (ab 30 min, nicht der erste Tag)
      if (runningBest > 0 &&
          d.appTimeMs > runningBest &&
          d.appTimeMs >= const Duration(minutes: 30).inMilliseconds) {
        records++;
      }
      if (d.appTimeMs > runningBest) runningBest = d.appTimeMs;
    }

    // Bestes Wochenende (Samstag + Sonntag)
    var weekend = 0;
    for (final d in days) {
      final date = fromDayKey(d.dayKey);
      if (date.weekday == DateTime.saturday) {
        final sum = d.appTimeMs + (byDay[dayKey(addDays(date, 1))] ?? 0);
        if (sum > weekend) weekend = sum;
      } else if (date.weekday == DateTime.sunday &&
          !byDay.containsKey(dayKey(addDays(date, -1))) &&
          d.appTimeMs > weekend) {
        weekend = d.appTimeMs;
      }
    }

    final purchases = await db.allPurchases();
    final frozen = [
      for (final p in purchases)
        if (p.item == 'booster:streak' && p.dayKey != null) p.dayKey!,
    ];
    final streakDays = {
      for (final d in days)
        if (d.appTimeMs >= streakMinimum.inMilliseconds) d.dayKey,
      ...frozen,
    };
    final streak = longestRun(streakDays);
    // Laufende Serie: ab heute (falls schon geschafft) sonst ab gestern rückwärts
    var day = streakDays.contains(todayKey) ? today : addDays(today, -1);
    var current = 0;
    while (streakDays.contains(dayKey(day))) {
      current++;
      day = addDays(day, -1);
    }
    final todayMs = byDay[todayKey] ?? 0;

    // Tageswerte pro App
    final appRows = await db.select(db.dailyAppStats).get();
    final appsPerDay = <int, int>{};
    final notifPerDay = <int, int>{};
    final launchesPerDay = <int, int>{};
    final categoriesPerDay = <int, Set<int>>{};
    final daysPerApp = <String, List<int>>{};
    var media = Duration.zero;
    final infos = await db.appInfos();
    final choices = await db.categoryChoicesMap();
    final categoryTime = <int, Duration>{};
    final categoryOf = <String, int>{};
    for (final r in appRows) {
      notifPerDay[r.dayKey] = (notifPerDay[r.dayKey] ?? 0) + r.notifications;
      media += Duration(milliseconds: r.mediaMs);
      if (launchers.contains(r.packageName)) continue;
      final cat = categoryOf[r.packageName] ??= resolveCategory(
        r.packageName,
        infos[r.packageName],
        userChoice: choices[r.packageName],
      );
      categoryTime[cat] =
          (categoryTime[cat] ?? Duration.zero) + Duration(milliseconds: r.activeMs + r.mediaMs);
      launchesPerDay[r.dayKey] = (launchesPerDay[r.dayKey] ?? 0) + r.launches;
      if (r.activeMs >= const Duration(minutes: 1).inMilliseconds) {
        appsPerDay[r.dayKey] = (appsPerDay[r.dayKey] ?? 0) + 1;
        daysPerApp.putIfAbsent(r.packageName, () => []).add(r.dayKey);
      }
      if (r.activeMs >= const Duration(minutes: 5).inMilliseconds &&
          cat != AppCategory.unknown &&
          cat != AppCategory.system) {
        categoriesPerDay.putIfAbsent(r.dayKey, () => {}).add(cat);
      }
    }
    int maxOf(Iterable<int> v) => v.fold(0, (m, x) => x > m ? x : m);

    // Datenvolumen insgesamt
    var bytes = 0;
    for (final r in await db.select(db.networkUsages).get()) {
      bytes += r.fgBytes + r.bgBytes;
    }

    // Teile aus dem Shop (ohne Booster, ohne Standard-Ausrüstung)
    final owned = {
      for (final p in purchases)
        if (shopItem(p.item) case final item? when !item.consumable) p.item,
    };

    return AchievementInput(
      totalAppTime: total,
      bestDay: best,
      bestStreak: streak,
      longestSession: Duration(milliseconds: longest),
      maxAppsPerDay: maxOf(appsPerDay.values),
      totalApps: daysPerApp.length,
      bestNight: Duration(milliseconds: night),
      bestEarly: Duration(milliseconds: early),
      maxNotificationsPerDay: maxOf(notifPerDay.values),
      totalMedia: media,
      totalBytes: bytes,
      currentStreak: current,
      todayAppTime: Duration(milliseconds: todayMs),
      todayFrozen: frozen.contains(todayKey),
      bestAppStreak: maxOf(daysPerApp.values.map(longestRun)),
      maxLaunchesPerDay: maxOf(launchesPerDay.values),
      categoryTime: categoryTime,
      daysUsed: daysUsed,
      goldenHoursUsed: golden,
      recordDays: records,
      bestWeekend: Duration(milliseconds: weekend),
      maxCategoriesPerDay: maxOf(categoriesPerDay.values.map((s) => s.length)),
      shopItemsOwned: owned.length,
    );
  }

  Future<AchievementsData> load({DateTime? now}) async {
    final i = await input(now: now);
    return withClaims(AchievementsData(i, evaluateAchievements(i), 0, const {}), now: now);
  }

  /// Freischalt- und Abhol-Stand neu lesen, ohne die (teureren) Kennzahlen
  /// neu zu berechnen – z. B. nach dem Abholen oder Freischalten.
  Future<AchievementsData> withClaims(AchievementsData data, {DateTime? now}) async {
    final unlocked = await db.unlockedAchievements();
    final claimed = await db.claimedAchievements();
    return AchievementsData(
      data.input,
      data.progress,
      experience(
        data.input,
        claimed.length,
        boostMinutes: await _boostMinutes(now ?? DateTime.now()),
      ),
      {for (final MapEntry(:key, :value) in unlocked.entries) key: value.$2},
      await db.unclaimedAchievements(),
    );
  }

  /// Aktive App-Zeit während gekaufter XP-Booster (zählt zusätzlich).
  Future<int> _boostMinutes(DateTime now) async {
    final windows = boosterWindows(await db.allPurchases(), 'booster:xp2', boosterDuration);
    if (windows.isEmpty) return 0;
    final launchers = await db.launcherPackages();
    var total = Duration.zero;
    for (final w in windows) {
      final spans = [
        for (final s in await db.sessionsBetween(dayKey(w.start), dayKey(w.end) + 1))
          if (s.type == SessionType.active.index && !launchers.contains(s.packageName))
            TimeSpan(
              DateTime.fromMillisecondsSinceEpoch(s.start),
              DateTime.fromMillisecondsSinceEpoch(s.end),
            ),
      ];
      total += overlapWith(spans, [w]);
    }
    return total.inMinutes;
  }
}

/// Farben der Stufen für die Benachrichtigung (Bronze bis Diamant).
const _tierArgb = [0xFFCD7F32, 0xFF9AA5B1, 0xFFE0A800, 0xFF3FB3A4, 0xFF6F8FFF, 0xFFE040FB];

/// Speichert neu erreichte Stufen und meldet sie per Benachrichtigung.
/// Läuft nach jeder Sammlung (App und Hintergrund-Job). Gibt die Zahl der
/// neuen Stufen zurück.
Future<int> checkAchievements(
  AppDatabase db,
  UsageCollector collector,
  DateTime now, {
  AchievementsData? data,
}) async {
  // Abgeschaffte Erfolge (z. B. altes "Datenhunger pro Tag") entfernen
  await db.deleteAchievementsExcept({for (final d in allAchievementDefs) d.id});
  data ??= await AchievementRepository(db).load(now: now);
  final fresh = <(AchievementDef, int)>[];
  for (final p in data.progress) {
    // Ist ein Ziel schwerer geworden, verfallen offene Stufen darüber
    if (data.unlockedAt.keys.any((k) => k.startsWith('${p.def.id}#'))) {
      await db.dropUnclaimedAbove(p.def.id, p.tier);
    }
    for (var tier = 1; tier <= p.tier; tier++) {
      if (!data.unlockedAt.containsKey('${p.def.id}#$tier')) {
        await db.unlockAchievement(p.def.id, tier, now);
        fresh.add((p.def, tier));
      }
    }
  }
  if (fresh.isEmpty) return 0;
  // Pro Erfolg nur die höchste neue Stufe nennen
  final best = <String, (AchievementDef, int)>{};
  for (final f in fresh) {
    if ((best[f.$1.id]?.$2 ?? 0) < f.$2) best[f.$1.id] = f;
  }
  final list = best.values.toList();
  final cookies = fresh.fold(0, (s, f) => s + tierCookies[f.$2 - 1]);
  final (title, text) = list.length == 1
      ? (
          '🏆 ${tierNames[list.first.$2 - 1]}: ${list.first.$1.title}',
          '${list.first.$1.describe(list.first.$2 - 1)} · +$cookies 🍪 zum Abholen',
        )
      : (
          '🏆 ${list.length} Erfolge freigeschaltet',
          '${list.map((f) => '${f.$1.title} (${tierNames[f.$2 - 1]})').join(', ')} · +$cookies 🍪 zum Abholen',
        );
  try {
    await collector.showNotification(
      0x41434831,
      title,
      text,
      channel: 'achievements',
      color: _tierArgb[list.last.$2 - 1],
      badge: '🏆',
      tab: 'achievements',
    );
  } catch (_) {
    // Benachrichtigungen sind optional
  }
  return fresh.length;
}

/// Aktualisiert das Homescreen-Widget: App-Zeit heute, Level, Nr. 1.
Future<void> updateHomeWidget(
  AppDatabase db,
  UsageCollector collector,
  DateTime now, {
  AchievementsData? achievements,
}) async {
  final key = dayKey(now);
  final stat = await db.dailyStat(key);
  final launchers = await db.launcherPackages();
  final apps = [
    for (final a in await db.dailyAppStatsOf(key))
      if (!launchers.contains(a.packageName) && a.activeMs > 0) a,
  ]..sort((a, b) => b.activeMs.compareTo(a.activeMs));
  final infos = await db.appInfos();
  final ach = achievements ?? await AchievementRepository(db).load(now: now);
  final (level, inLevel, needed) = ach.level;
  final top = apps.firstOrNull;
  final rewards = await loadRewards(db, now);
  try {
    await collector.updateWidget(
      dayKey: key,
      time: formatCompact(Duration(milliseconds: stat?.appTimeMs ?? 0)),
      level: level,
      progress: needed == 0 ? 0 : (inLevel * 100 ~/ needed),
      sub: top == null ? null : 'Nr. 1: ${infos[top.packageName]?.label ?? top.packageName}',
      streak: ach.input.currentStreak,
      cookies: rewards.balance,
      style: rewards.widget.split(':').last,
    );
  } catch (_) {
    // Widget ist optional (z. B. Tests, andere Plattformen)
  }
}
