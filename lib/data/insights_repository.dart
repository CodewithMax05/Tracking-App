import 'package:usage_collector/usage_collector.dart';

import '../usage/insights.dart';
import '../usage/period.dart';
import '../usage/period_stats.dart';
import '../usage/session_builder.dart';
import '../util/days.dart';
import '../util/format.dart';
import 'database.dart';

/// Alles für die Seite "Auswertung" (M4).
class InsightsData {
  /// Die letzten 14 Tage (bis heute) mit App-Zeit, Bildschirmzeit, Entsperrungen.
  final List<DayTotal> days;

  /// Nachtnutzung (22–6 Uhr) für dieselben 14 Tage.
  final List<Duration> night;

  /// Apps, die in den letzten 7 Tagen nachts am meisten genutzt wurden.
  final List<(String, Duration)> nightApps;

  /// Die letzten 8 Wochen (älteste zuerst) mit Ø App-Zeit pro Tag.
  final List<(Period, Duration?)> weeks;
  final Trend trend;

  /// Diese Woche bis heute gegen dieselben Wochentage der Vorwoche.
  final Duration thisWeek;
  final Duration lastWeek;
  final int comparedDays;
  final List<AppChange> changes;

  final List<LimitStatus> limits;

  /// Scroll-Marathons pro Tag (14 Tage, wie [days])
  final List<int> scroll;

  /// Längster Scroll-Marathon der letzten 7 Tage: Dauer, App, Tag
  final (Duration, String?, DateTime?) longestScroll;

  const InsightsData({
    required this.days,
    required this.night,
    required this.nightApps,
    required this.weeks,
    required this.trend,
    required this.thisWeek,
    required this.lastWeek,
    required this.comparedDays,
    required this.changes,
    required this.limits,
    this.scroll = const [],
    this.longestScroll = (Duration.zero, null, null),
  });

  /// Veränderung zur Vorwoche (null = Vorwoche ohne Daten).
  double? get weekChange =>
      lastWeek < PeriodData.minCompare ? null : thisWeek.inSeconds / lastWeek.inSeconds - 1;

  /// Ø Entsperrungen pro Tag (nur Tage mit Daten).
  double get avgUnlocks {
    final withData = days.where((d) => d.hasData && d.appTime > Duration.zero).toList();
    if (withData.isEmpty) return 0;
    return withData.fold(0, (s, d) => s + d.unlocks) / withData.length;
  }

  /// Ø Bildschirmzeit pro Entsperrung.
  Duration? get screenPerUnlock {
    final unlocks = days.fold(0, (s, d) => s + d.unlocks);
    if (unlocks == 0) return null;
    return days.fold(Duration.zero, (s, d) => s + d.screenOn) ~/ unlocks;
  }
}

class InsightsRepository {
  final AppDatabase db;

  InsightsRepository(this.db);

  Future<InsightsData> load(DateTime now) async {
    final today = dayStart(now);
    final from14 = addDays(today, -13);
    final tomorrow = nextDay(today);
    final launchers = await db.launcherPackages();

    // --- 14 Tage: Tageswerte und Nachtnutzung ---
    final stats = {
      for (final s in await db.dailyStatsBetween(dayKey(from14), dayKey(tomorrow))) s.dayKey: s,
    };
    final dayList = daysBetween(from14, today).toList();
    final days = [
      for (final d in dayList)
        if (stats[dayKey(d)] case final s?)
          DayTotal(
            d,
            appTime: Duration(milliseconds: s.appTimeMs),
            screenOn: Duration(milliseconds: s.screenOnMs),
            unlocks: s.unlocks,
            hasData: true,
          )
        else
          DayTotal(d),
    ];

    final sessions = [
      for (final s in await db.sessionsBetween(dayKey(from14), dayKey(tomorrow)))
        if (s.type == SessionType.active.index && !launchers.contains(s.packageName)) s,
    ];
    final byDay = <int, List<TimeSpan>>{};
    for (final s in sessions) {
      byDay
          .putIfAbsent(s.dayKey, () => [])
          .add(
            TimeSpan(
              DateTime.fromMillisecondsSinceEpoch(s.start),
              DateTime.fromMillisecondsSinceEpoch(s.end),
            ),
          );
    }
    final night = [for (final d in dayList) nightUsage(byDay[dayKey(d)] ?? const [], d)];

    // Nacht-Apps der letzten 7 Tage
    final from7 = dayKey(addDays(today, -6));
    final nightByApp = <String, Duration>{};
    for (final s in sessions.where((s) => s.dayKey >= from7)) {
      final d = fromDayKey(s.dayKey);
      final span = TimeSpan(
        DateTime.fromMillisecondsSinceEpoch(s.start),
        DateTime.fromMillisecondsSinceEpoch(s.end),
      );
      final n = nightUsage([span], d);
      if (n > Duration.zero) {
        nightByApp[s.packageName] = (nightByApp[s.packageName] ?? Duration.zero) + n;
      }
    }
    final nightApps = [for (final e in nightByApp.entries) (e.key, e.value)]
      ..sort((a, b) => b.$2.compareTo(a.$2));

    // --- 8 Wochen Trend ---
    final thisWeekP = Period.containing(PeriodKind.week, today);
    final weeks = <(Period, Duration?)>[];
    for (var i = 7; i >= 0; i--) {
      final p = thisWeekP.shift(-i);
      final rows = (await db.dailyStatsBetween(p.startKey, p.endKey)).where((r) => r.appTimeMs > 0);
      final n = rows.length;
      weeks.add((
        p,
        n == 0 ? null : Duration(milliseconds: rows.fold(0, (s, r) => s + r.appTimeMs) ~/ n),
      ));
    }
    // Die laufende Woche ist unvollständig und zählt für den Trend nicht
    final trend = trendOf([for (final w in weeks.take(7)) w.$2]);

    // --- Vorwochenvergleich: Mo bis jetzt gegen Mo bis zur gleichen Uhrzeit
    // am gleichen Wochentag der Vorwoche (der angebrochene Tag zählt auf
    // beiden Seiten gleich lang) ---
    final compared = daysBetween(thisWeekP.start, today).length;
    final lastStart = thisWeekP.shift(-1).start;
    final nowApps = await appTimeBetween(db, thisWeekP.start, now, launchers);
    final beforeApps = await appTimeBetween(db, lastStart, sameTimeDaysAgo(now, 7), launchers);
    Duration sum(Map<String, Duration> m) => m.values.fold(Duration.zero, (s, v) => s + v);

    // --- Scroll-Marathons ---
    final scroll = [for (final d in dayList) stats[dayKey(d)]?.scrollMarathons ?? 0];
    var longestScroll = (Duration.zero, null as String?, null as DateTime?);
    for (final d in dayList.skip(dayList.length - 7)) {
      final s = stats[dayKey(d)];
      if (s == null || s.longestScrollMs <= longestScroll.$1.inMilliseconds) continue;
      longestScroll = (Duration(milliseconds: s.longestScrollMs), s.longestScrollPkg, d);
    }

    // --- Tageslimits ---
    final todayApps = await usedToday(db, today);

    return InsightsData(
      days: days,
      night: night,
      nightApps: nightApps,
      weeks: weeks,
      trend: trend,
      thisWeek: sum(nowApps),
      lastWeek: sum(beforeApps),
      comparedDays: compared,
      changes: biggestChanges(nowApps, beforeApps),
      limits: limitStatuses(await db.limits(), todayApps),
      scroll: scroll,
      longestScroll: longestScroll,
    );
  }
}

/// Heutige Nutzung pro App, dazu unter [totalLimitKey] die App-Zeit aller
/// Apps zusammen (ohne Startbildschirm, Split-Screen einfach gezählt).
Future<Map<String, Duration>> usedToday(AppDatabase db, DateTime now) async {
  final key = dayKey(now);
  return {
    for (final a in await db.dailyAppStatsOf(key))
      a.packageName: Duration(milliseconds: a.activeMs),
    totalLimitKey: Duration(milliseconds: (await db.dailyStat(key))?.appTimeMs ?? 0),
  };
}

/// Prüft die Tageslimits und benachrichtigt einmal pro App und Tag.
/// Läuft nach jeder Sammlung (App und Hintergrund-Job).
Future<int> checkLimits(AppDatabase db, UsageCollector collector, DateTime now) async {
  final limits = await db.limits();
  if (limits.isEmpty) return 0;
  final key = dayKey(now);
  final used = await usedToday(db, now);
  final infos = await db.appInfos();
  BlockStatus? block;
  try {
    block = await collector.blockStatus();
  } catch (_) {
    block = null;
  }
  final blocking = block != null && block.enabled && block.overlay;
  var sent = 0;
  for (final s in limitStatuses(limits, used).where((s) => s.exceeded)) {
    final metaKey = 'limitNotified:${s.package}';
    if (await db.getMeta(metaKey) == '$key') continue;
    final label = s.package == totalLimitKey
        ? 'alle Apps zusammen'
        : infos[s.package]?.label ?? s.package;
    await collector.showNotification(
      s.package.hashCode & 0x7fffffff,
      blocking && s.package != totalLimitKey
          ? '⛔ Tageslimit erreicht: $label ist gesperrt'
          : '⏱️ Tageslimit erreicht: $label',
      '${formatCompact(s.used)} von ${formatCompact(s.limit)} heute genutzt',
      channel: 'limits',
      color: 0xFF2F5D8A,
      badge: '⏱️',
      tab: 'insights',
    );
    await db.setMeta(metaKey, '$key');
    sent++;
  }
  return sent;
}

/// Derselbe Zeitpunkt [days] Tage vorher (Uhrzeit bleibt, auch über eine
/// Zeitumstellung hinweg).
DateTime sameTimeDaysAgo(DateTime t, int days) {
  final d = addDays(dayStart(t), -days);
  return DateTime(d.year, d.month, d.day, t.hour, t.minute, t.second);
}

/// Aktive Zeit pro App (ohne Startbildschirm) von [from] (Tagesanfang) bis
/// [until]. Volle Tage aus den Tageswerten, der letzte, angebrochene Tag aus
/// den Sitzungen bis zur Uhrzeit von [until].
Future<Map<String, Duration>> appTimeBetween(
  AppDatabase db,
  DateTime from,
  DateTime until,
  Set<String> launchers,
) async {
  final lastDay = dayStart(until);
  final out = <String, Duration>{
    for (final MapEntry(key: pkg, value: (act, _, _, _, _)) in (await db.appTotalsBetween(
      dayKey(from),
      dayKey(lastDay),
    )).entries)
      if (!launchers.contains(pkg)) pkg: Duration(milliseconds: act),
  };
  for (final s in await db.sessionsOf(dayKey(lastDay))) {
    if (s.type != SessionType.active.index || launchers.contains(s.packageName)) continue;
    final a = DateTime.fromMillisecondsSinceEpoch(s.start);
    final b = DateTime.fromMillisecondsSinceEpoch(s.end);
    final to = b.isBefore(until) ? b : until;
    if (to.isAfter(a)) {
      out[s.packageName] = (out[s.packageName] ?? Duration.zero) + to.difference(a);
    }
  }
  return out;
}
