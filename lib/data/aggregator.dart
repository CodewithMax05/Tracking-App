import 'package:drift/drift.dart' show Value;
import 'package:usage_collector/usage_collector.dart';

import '../usage/insights.dart';
import '../usage/period_stats.dart' show hourlyTotals;
import '../usage/session_builder.dart';
import '../usage/shop.dart';
import '../util/categories.dart';
import '../util/days.dart';
import 'database.dart';

/// Berechnet aus den Roh-Events Sitzungen und Tageswerte und speichert sie.
///
/// So muss die Oberfläche (später auch Wochen-/Monatsansichten) nicht jedes
/// Mal alle Roh-Events neu auswerten.
class DailyAggregator {
  final AppDatabase db;

  /// Events so weit vor Mitternacht mitladen, damit die Engine weiß, welche
  /// Apps/Dienste um Mitternacht schon liefen.
  static const lookback = Duration(hours: 12);

  /// Bei jeder Änderung an der Rechenlogik (Session-Engine, Aggregation)
  /// erhöhen. Dann werden beim nächsten Lauf alle Tage neu berechnet.
  static const engineVersion = 8;

  DailyAggregator(this.db);

  /// Berechnet einen Tag neu. Für heute wird bis [now] gerechnet.
  Future<void> recomputeDay(DateTime day, {required DateTime now}) async {
    final start = dayStart(day);
    final dayEnd = nextDay(start);
    final end = now.isBefore(dayEnd) ? now : dayEnd;
    if (!end.isAfter(start)) return;

    final streamStart = start.subtract(lookback);
    final events = await db.eventsBetween(streamStart, end)
      // Einrichtungsassistent u. ä. zählen nie als Nutzung (seit engineVersion 7)
      ..removeWhere((e) => isIgnoredPackage(e.package));
    final launchers = await db.launcherPackages();

    // Blick nach vorn: die nächsten Events nach dem Tag mitgeben. Ist das ein
    // Neustart oder kommt lange nichts, war das Gerät aus (z. B. Akku leer).
    // Dann laufen offene Sitzungen nicht bis Mitternacht weiter, sondern
    // enden beim letzten Lebenszeichen. Alles nach [end] wird abgeschnitten.
    var streamEnd = end;
    final ahead = await _nextBurstAfter(end);
    if (ahead.isNotEmpty) {
      events.addAll(ahead);
      streamEnd = ahead.last.time;
    }

    final report = buildReport(
      events,
      start,
      end,
      streamStart: streamStart,
      streamEnd: streamEnd,
      excludeFromAppTime: launchers,
    );

    final key = dayKey(start);
    // Scroll-Marathons: Social Media (und TikTok) ab 20 min am Stück
    final infos = await db.appInfos();
    final choices = await db.categoryChoicesMap();
    final scroll = scrollMarathons(
      report.sessions,
      (pkg) => isScrollApp(pkg, resolveCategory(pkg, infos[pkg], userChoice: choices[pkg])),
    );
    final extras = dayExtras([
      for (final s in report.sessions)
        if (s.type == SessionType.active && !launchers.contains(s.package))
          TimeSpan(s.start, s.end),
    ], start);
    await db.replaceDay(
      dayKey: key,
      total: DailyStatsCompanion.insert(
        dayKey: Value(key),
        screenOnMs: report.screenOn.inMilliseconds,
        appTimeMs: report.appTime.inMilliseconds,
        unlocks: report.unlocks,
        backgroundMs: Value(report.backgroundTime.inMilliseconds),
        computedAt: now.millisecondsSinceEpoch,
        longestSessionMs: Value(extras.longest.inMilliseconds),
        nightMs: Value(extras.night.inMilliseconds),
        earlyMs: Value(extras.early.inMilliseconds),
        goldenMs: Value(extras.golden.inMilliseconds),
        hourlySec: Value(encodeHourly(extras.hourly)),
        scrollMarathons: Value(scroll.count),
        longestScrollMs: Value(scroll.longest.inMilliseconds),
        longestScrollPkg: Value(scroll.longestPkg),
      ),
      perApp: [
        for (final a in report.apps.values)
          DailyAppStatsCompanion.insert(
            dayKey: key,
            packageName: a.package,
            activeMs: a.active.inMilliseconds,
            serviceMs: a.foregroundService.inMilliseconds,
            launches: a.launches,
            mediaMs: Value(a.media.inMilliseconds),
            notifications: Value(a.notifications),
            mediaPlays: Value(a.mediaPlays),
            reactionMs: Value(a.reactionTime.inMilliseconds),
            reactions: Value(a.reactions),
            scrollMarathons: Value(scroll.perApp[a.package] ?? 0),
          ),
      ],
      daySessions: [
        for (final s in report.sessions)
          SessionsCompanion.insert(
            dayKey: key,
            packageName: s.package,
            start: s.start.millisecondsSinceEpoch,
            end: s.end.millisecondsSinceEpoch,
            type: s.type.index,
          ),
      ],
    );
  }

  /// Das nächste Event nach [t] und alle bis zu 60 s danach (damit ein
  /// Boot-Block mit "Gerät an" vollständig ist).
  Future<List<UsageEvent>> _nextBurstAfter(DateTime t) async {
    final next = await db.eventsFrom(t);
    if (next.isEmpty) return [];
    final limit = next.first.time.add(const Duration(seconds: 60));
    return next.where((e) => !e.time.isAfter(limit)).toList();
  }

  /// Berechnet alle Tage ab [changedFrom] bis heute neu, dazu alle Tage seit
  /// dem ältesten Event, für die noch keine Werte existieren.
  /// Gibt die Zahl der berechneten Tage zurück.
  Future<int> update({required DateTime now, DateTime? changedFrom}) async {
    final oldest = await db.oldestEvent();
    if (oldest == null) return 0;

    final versionChanged = await db.getMeta('engineVersion') != '$engineVersion';
    final done = versionChanged ? <int>{} : await db.computedDays();
    final days = <DateTime>{
      for (final d in daysBetween(oldest, now))
        if (!done.contains(dayKey(d))) d,
      if (changedFrom != null)
        ...daysBetween(changedFrom.isBefore(oldest) ? oldest : changedFrom, now),
    };

    for (final d in days) {
      await recomputeDay(d, now: now);
    }
    if (versionChanged) await db.setMeta('engineVersion', '$engineVersion');
    return days.length;
  }
}

/// Kennzahlen eines Tages für Erfolge (aus den aktiven Sitzungen ohne
/// Startbildschirm): längste Sitzung, Nutzung 0–4 Uhr, 5–7 Uhr und in der
/// goldenen Stunde.
({Duration longest, Duration night, Duration early, Duration golden, List<Duration> hourly})
dayExtras(List<TimeSpan> spans, DateTime day) {
  var longest = Duration.zero;
  for (final s in spans) {
    if (s.duration > longest) longest = s.duration;
  }
  final h = goldenHourOf(day);
  return (
    longest: longest,
    night: usageInWindow(spans, day, 0, 4),
    early: usageInWindow(spans, day, 5, 7),
    golden: usageInWindow(spans, day, h, h + 1),
    hourly: hourlyTotals(spans, day),
  );
}

/// 24 Stundenwerte als Text für `daily_stats.hourly_sec` (Sekunden).
String encodeHourly(List<Duration> hourly) => [for (final d in hourly) d.inSeconds].join(',');

/// Gegenstück zu [encodeHourly]; fehlende Werte = 0.
List<Duration> decodeHourly(String? text) {
  final parts = (text ?? '').split(',');
  return [
    for (var i = 0; i < 24; i++)
      Duration(seconds: i < parts.length ? int.tryParse(parts[i]) ?? 0 : 0),
  ];
}
