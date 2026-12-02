import 'package:usage_collector/usage_collector.dart';

import '../usage/achievements.dart';
import '../usage/insights.dart';
import '../usage/shop.dart';
import '../usage/session_builder.dart';
import '../util/categories.dart';
import '../util/days.dart';
import '../util/format.dart';
import 'database.dart';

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

  /// Kennzahlen aus der ganzen gespeicherten Historie.
  Future<AchievementInput> input({DateTime? now}) async {
    final launchers = await db.launcherPackages();
    final today = dayStart(now ?? DateTime.now());

    // Tageswerte gesamt
    final days = await db.select(db.dailyStats).get();
    var total = Duration.zero, best = Duration.zero;
    for (final d in days) {
      final t = Duration(milliseconds: d.appTimeMs);
      total += t;
      if (t > best) best = t;
    }
    final frozen = [
      for (final p in await db.allPurchases())
        if (p.item == 'booster:streak' && p.dayKey != null) p.dayKey!,
    ];
    final streakDays = {
      for (final d in days)
        if (d.appTimeMs >= streakMinimum.inMilliseconds) d.dayKey,
      ...frozen,
    };
    final streak = longestRun(streakDays);
    // Laufende Serie: ab heute (falls schon geschafft) sonst ab gestern rückwärts
    var day = streakDays.contains(dayKey(today)) ? today : addDays(today, -1);
    var current = 0;
    while (streakDays.contains(dayKey(day))) {
      current++;
      day = addDays(day, -1);
    }
    final todayMs = days.where((d) => d.dayKey == dayKey(today)).firstOrNull?.appTimeMs ?? 0;

    // Tageswerte pro App
    final appRows = await db.select(db.dailyAppStats).get();
    final appsPerDay = <int, int>{};
    final notifPerDay = <int, int>{};
    final launchesPerDay = <int, int>{};
    final daysPerApp = <String, List<int>>{};
    var media = Duration.zero;
    final infos = await db.appInfos();
    final choices = await db.categoryChoicesMap();
    final categoryTime = <int, Duration>{};
    for (final r in appRows) {
      notifPerDay[r.dayKey] = (notifPerDay[r.dayKey] ?? 0) + r.notifications;
      media += Duration(milliseconds: r.mediaMs);
      if (launchers.contains(r.packageName)) continue;
      final cat = resolveCategory(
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
    }
    int maxOf(Iterable<int> v) => v.fold(0, (m, x) => x > m ? x : m);

    // Sitzungen: längste am Stück, Nacht, früher Morgen
    final sessions = await (db.select(
      db.sessions,
    )..where((t) => t.type.equals(SessionType.active.index))).get();
    var longest = Duration.zero;
    final spansPerDay = <int, List<TimeSpan>>{};
    for (final s in sessions) {
      if (launchers.contains(s.packageName)) continue;
      final span = TimeSpan(
        DateTime.fromMillisecondsSinceEpoch(s.start),
        DateTime.fromMillisecondsSinceEpoch(s.end),
      );
      if (span.duration > longest) longest = span.duration;
      spansPerDay.putIfAbsent(s.dayKey, () => []).add(span);
    }
    var night = Duration.zero, early = Duration.zero;
    for (final MapEntry(key: k, value: spans) in spansPerDay.entries) {
      final d = fromDayKey(k);
      final n = usageInWindow(spans, d, 0, 4);
      final e = usageInWindow(spans, d, 5, 7);
      if (n > night) night = n;
      if (e > early) early = e;
    }

    // Datenvolumen insgesamt
    var bytes = 0;
    for (final r in await db.select(db.networkUsages).get()) {
      bytes += r.fgBytes + r.bgBytes;
    }

    return AchievementInput(
      totalAppTime: total,
      bestDay: best,
      bestStreak: streak,
      longestSession: longest,
      maxAppsPerDay: maxOf(appsPerDay.values),
      totalApps: daysPerApp.length,
      bestNight: night,
      bestEarly: early,
      maxNotificationsPerDay: maxOf(notifPerDay.values),
      totalMedia: media,
      totalBytes: bytes,
      currentStreak: current,
      todayAppTime: Duration(milliseconds: todayMs),
      todayFrozen: frozen.contains(dayKey(today)),
      bestAppStreak: maxOf(daysPerApp.values.map(longestRun)),
      maxLaunchesPerDay: maxOf(launchesPerDay.values),
      categoryTime: categoryTime,
    );
  }

  Future<AchievementsData> load({DateTime? now}) async {
    final i = await input(now: now);
    final p = evaluateAchievements(i);
    final unlocked = await db.unlockedAchievements();
    final claimed = await db.claimedAchievements();
    return AchievementsData(
      i,
      p,
      experience(i, claimed.length, boostMinutes: await _boostMinutes(now ?? DateTime.now())),
      {for (final MapEntry(:key, :value) in unlocked.entries) key: value.$2},
      await db.unclaimedAchievements(),
    );
  }

  /// Aktive App-Zeit während gekaufter XP-Booster (zählt zusätzlich).
  Future<int> _boostMinutes(DateTime now) async {
    final boosters = [
      for (final p in await db.allPurchases())
        if (p.item == 'booster:xp2') DateTime.fromMillisecondsSinceEpoch(p.at),
    ];
    if (boosters.isEmpty) return 0;
    final launchers = await db.launcherPackages();
    var total = Duration.zero;
    for (final start in boosters) {
      final end = start.add(boosterDuration);
      final sessions = await db.sessionsBetween(dayKey(start), dayKey(end) + 1);
      for (final s in sessions) {
        if (s.type != SessionType.active.index || launchers.contains(s.packageName)) continue;
        final a = DateTime.fromMillisecondsSinceEpoch(s.start);
        final b = DateTime.fromMillisecondsSinceEpoch(s.end);
        final from = a.isAfter(start) ? a : start;
        final to = b.isBefore(end) ? b : end;
        if (to.isAfter(from)) total += to.difference(from);
      }
    }
    return total.inMinutes;
  }
}

/// Farben der Stufen für die Benachrichtigung (Bronze bis Diamant).
const _tierArgb = [0xFFCD7F32, 0xFF9AA5B1, 0xFFE0A800, 0xFF3FB3A4, 0xFF6F8FFF];

/// Speichert neu erreichte Stufen und meldet sie per Benachrichtigung.
/// Läuft nach jeder Sammlung (App und Hintergrund-Job). Gibt die Zahl der
/// neuen Stufen zurück.
Future<int> checkAchievements(AppDatabase db, UsageCollector collector, DateTime now) async {
  // Abgeschaffte Erfolge (z. B. altes "Datenhunger pro Tag") entfernen
  await db.deleteAchievementsExcept({for (final d in allAchievementDefs) d.id});
  final data = await AchievementRepository(db).load(now: now);
  final fresh = <(AchievementDef, int)>[];
  for (final p in data.progress) {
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
Future<void> updateHomeWidget(AppDatabase db, UsageCollector collector, DateTime now) async {
  final key = dayKey(now);
  final stat = await db.dailyStat(key);
  final launchers = await db.launcherPackages();
  final apps = [
    for (final a in await db.dailyAppStatsOf(key))
      if (!launchers.contains(a.packageName) && a.activeMs > 0) a,
  ]..sort((a, b) => b.activeMs.compareTo(a.activeMs));
  final infos = await db.appInfos();
  final ach = await AchievementRepository(db).load();
  final (level, inLevel, needed) = ach.level;
  final top = apps.firstOrNull;
  try {
    await collector.updateWidget(
      dayKey: key,
      time: formatCompact(Duration(milliseconds: stat?.appTimeMs ?? 0)),
      level: level,
      progress: needed == 0 ? 0 : (inLevel * 100 ~/ needed),
      sub: top == null ? null : 'Nr. 1: ${infos[top.packageName]?.label ?? top.packageName}',
    );
  } catch (_) {
    // Widget ist optional (z. B. Tests, andere Plattformen)
  }
}
