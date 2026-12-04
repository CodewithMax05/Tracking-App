import 'period_stats.dart';
import 'session_builder.dart';

/// Nachtzeit: von [nightStartHour] Uhr bis [nightEndHour] Uhr.
const nightStartHour = 22;
const nightEndHour = 6;

/// Zeit in den Nachtstunden eines Kalendertags: 0–6 Uhr und 22–24 Uhr.
/// Überlappende Spannen zählen einmal.
Duration nightUsage(Iterable<TimeSpan> spans, DateTime day) =>
    usageInWindow(spans, day, 0, nightEndHour) + usageInWindow(spans, day, nightStartHour, 24);

/// Zeit zwischen [fromHour] und [toHour] Uhr am Kalendertag [day].
/// Überlappende Spannen zählen einmal.
Duration usageInWindow(Iterable<TimeSpan> spans, DateTime day, int fromHour, int toHour) {
  final w = TimeSpan(
    DateTime(day.year, day.month, day.day, fromHour),
    DateTime(day.year, day.month, day.day, toHour),
  );
  var total = Duration.zero;
  for (final s in mergeSpans(spans)) {
    final a = s.start.isAfter(w.start) ? s.start : w.start;
    final b = s.end.isBefore(w.end) ? s.end : w.end;
    if (b.isAfter(a)) total += b.difference(a);
  }
  return total;
}

/// Wie viel von [spans] in [windows] liegt (beide Seiten einmal gezählt).
Duration overlapWith(Iterable<TimeSpan> spans, Iterable<TimeSpan> windows) {
  final a = mergeSpans(spans);
  var total = Duration.zero;
  for (final w in mergeSpans(windows)) {
    for (final s in a) {
      final from = s.start.isAfter(w.start) ? s.start : w.start;
      final to = s.end.isBefore(w.end) ? s.end : w.end;
      if (to.isAfter(from)) total += to.difference(from);
    }
  }
  return total;
}

/// Veränderung einer App zwischen zwei Zeiträumen.
class AppChange {
  final String package;
  final Duration now;
  final Duration before;

  const AppChange(this.package, this.now, this.before);

  Duration get delta => now - before;
}

/// Apps, deren Nutzung sich am stärksten verändert hat (größte absolute
/// Differenz zuerst). Kleine Änderungen unter [minDelta] fallen weg.
List<AppChange> biggestChanges(
  Map<String, Duration> now,
  Map<String, Duration> before, {
  Duration minDelta = const Duration(minutes: 5),
}) {
  final keys = {...now.keys, ...before.keys};
  final list =
      [for (final k in keys) AppChange(k, now[k] ?? Duration.zero, before[k] ?? Duration.zero)]
          .where((c) => c.delta.abs() >= minDelta)
          .toList()
        ..sort((a, b) => b.delta.abs().compareTo(a.delta.abs()));
  return list;
}

enum Trend { up, down, flat, unknown }

/// Richtung einer Reihe von Wochenwerten (null = keine Daten). Lineare
/// Regression; "flach", solange die Steigung unter [threshold] des
/// Mittelwerts pro Woche liegt.
Trend trendOf(List<Duration?> weekly, {double threshold = 0.05}) {
  final points = [
    for (var i = 0; i < weekly.length; i++)
      if (weekly[i] case final v? when v > Duration.zero) (i.toDouble(), v.inSeconds.toDouble()),
  ];
  if (points.length < 3) return Trend.unknown;
  final n = points.length;
  final mx = points.fold(0.0, (s, p) => s + p.$1) / n;
  final my = points.fold(0.0, (s, p) => s + p.$2) / n;
  var num = 0.0, den = 0.0;
  for (final (x, y) in points) {
    num += (x - mx) * (y - my);
    den += (x - mx) * (x - mx);
  }
  if (den == 0 || my == 0) return Trend.flat;
  final slope = num / den;
  if (slope > my * threshold) return Trend.up;
  if (slope < -my * threshold) return Trend.down;
  return Trend.flat;
}

/// Stand eines Tageslimits.
class LimitStatus {
  final String package;
  final Duration limit;
  final Duration used;

  const LimitStatus(this.package, this.limit, this.used);

  double get fraction => limit == Duration.zero ? 0 : used.inSeconds / limit.inSeconds;
  bool get exceeded => used >= limit;
  Duration get remaining => exceeded ? Duration.zero : limit - used;
}

/// Limits mit der heutigen Nutzung, am weitesten ausgeschöpfte zuerst.
List<LimitStatus> limitStatuses(Map<String, int> limitMinutes, Map<String, Duration> usedToday) => [
  for (final MapEntry(key: pkg, value: m) in limitMinutes.entries)
    LimitStatus(pkg, Duration(minutes: m), usedToday[pkg] ?? Duration.zero),
]..sort((a, b) => b.fraction.compareTo(a.fraction));

/// Ab so langer Zeit am Stück in einer Social-Media-App ist es ein
/// Scroll-Marathon.
const scrollMarathonMin = Duration(minutes: 20);

/// Kurze Unterbrechungen (Benachrichtigung, App-Wechsel hin und zurück)
/// unterbrechen einen Marathon nicht.
const scrollMarathonGap = Duration(seconds: 30);

/// Scroll-Marathons: Sitzungen in "Scroll-Apps" ([isScroll], z. B. Social
/// Media) von mindestens [scrollMarathonMin] am Stück.
({int count, Duration longest, String? longestPkg, Map<String, int> perApp}) scrollMarathons(
  Iterable<Session> sessions,
  bool Function(String package) isScroll,
) {
  final byApp = <String, List<Session>>{};
  for (final s in sessions) {
    if (s.type != SessionType.active || !isScroll(s.package)) continue;
    byApp.putIfAbsent(s.package, () => []).add(s);
  }
  var count = 0;
  var longest = Duration.zero;
  String? longestPkg;
  final perApp = <String, int>{};
  void finish(String pkg, DateTime from, DateTime to) {
    final d = to.difference(from);
    if (d < scrollMarathonMin) return;
    count++;
    perApp[pkg] = (perApp[pkg] ?? 0) + 1;
    if (d > longest) {
      longest = d;
      longestPkg = pkg;
    }
  }

  for (final MapEntry(key: pkg, value: list) in byApp.entries) {
    list.sort((a, b) => a.start.compareTo(b.start));
    var from = list.first.start;
    var to = list.first.end;
    for (final s in list.skip(1)) {
      if (s.start.difference(to) <= scrollMarathonGap) {
        if (s.end.isAfter(to)) to = s.end;
      } else {
        finish(pkg, from, to);
        from = s.start;
        to = s.end;
      }
    }
    finish(pkg, from, to);
  }
  return (count: count, longest: longest, longestPkg: longestPkg, perApp: perApp);
}
