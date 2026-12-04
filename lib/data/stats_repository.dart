import '../usage/period.dart';
import '../usage/period_stats.dart';
import '../usage/session_builder.dart';
import '../util/days.dart';
import 'database.dart';

/// Liest die vorberechneten Tageswerte aus der Datenbank und fasst sie für
/// einen Zeitraum (Tag, Woche, Monat) zusammen.
class StatsRepository {
  final AppDatabase db;

  StatsRepository(this.db);

  /// [now] bestimmt, ob ein Tag noch läuft (zählt nicht in Durchschnitte).
  Future<PeriodData> load(Period period, {DateTime? now}) async {
    final t = now ?? DateTime.now();
    final stats = {
      for (final s in await db.dailyStatsBetween(period.startKey, period.endKey)) s.dayKey: s,
    };
    final days = [
      for (final d in period.days)
        if (stats[dayKey(d)] case final s?)
          DayTotal(
            d,
            appTime: Duration(milliseconds: s.appTimeMs),
            screenOn: Duration(milliseconds: s.screenOnMs),
            unlocks: s.unlocks,
            background: Duration(milliseconds: s.backgroundMs),
            hasData: true,
          )
        else
          DayTotal(d),
    ];

    final totals = await db.appTotalsBetween(period.startKey, period.endKey);
    final apps = [
      for (final MapEntry(key: pkg, value: (a, s, l, m, n)) in totals.entries)
        AppTotal(
          pkg,
          active: Duration(milliseconds: a),
          service: Duration(milliseconds: s),
          launches: l,
          media: Duration(milliseconds: m),
          notifications: n,
        ),
    ]..sort((x, y) => y.active.compareTo(x.active));

    List<Duration>? hourly;
    List<Duration>? compareHourly;
    List<Session>? sessions;
    if (period.kind == PeriodKind.day) {
      final launchers = await db.launcherPackages();
      sessions = [
        for (final s in await db.sessionsOf(period.startKey))
          if (s.type == SessionType.active.index && !launchers.contains(s.packageName))
            Session(
              s.packageName,
              DateTime.fromMillisecondsSinceEpoch(s.start),
              DateTime.fromMillisecondsSinceEpoch(s.end),
              SessionType.active,
            ),
      ];
      hourly = hourlyTotals(sessions.map((s) => TimeSpan(s.start, s.end)), period.start);

      // Vergleich: Ø pro Stunde der 7 Tage davor (nur Tage mit Nutzung)
      final from = addDays(period.start, -7);
      final byDay = <int, List<TimeSpan>>{};
      for (final s in await db.sessionsBetween(dayKey(from), period.startKey)) {
        if (s.type != SessionType.active.index || launchers.contains(s.packageName)) continue;
        byDay
            .putIfAbsent(s.dayKey, () => [])
            .add(
              TimeSpan(
                DateTime.fromMillisecondsSinceEpoch(s.start),
                DateTime.fromMillisecondsSinceEpoch(s.end),
              ),
            );
      }
      if (byDay.isNotEmpty) {
        final sum = List.filled(24, Duration.zero);
        for (final MapEntry(key: k, value: spans) in byDay.entries) {
          final h = hourlyTotals(spans, fromDayKey(k));
          for (var i = 0; i < 24; i++) {
            sum[i] += h[i];
          }
        }
        compareHourly = [for (final d in sum) d ~/ byDay.length];
      }
    }

    final network = [
      for (final MapEntry(key: pkg, value: (w, m, fg, bg)) in (await db.networkTotalsBetween(
        period.startKey,
        period.endKey,
      )).entries)
        AppNetwork(pkg, wifi: w, mobile: m, foreground: fg, background: bg),
    ]..sort((a, b) => b.total.compareTo(a.total));

    return PeriodData(
      network: network,
      period: period,
      days: days,
      apps: apps,
      hourly: hourly,
      compareHourly: compareHourly,
      sessions: sessions,
      compareAvgPerDay: await _compareAvg(period),
      runningDay: period.contains(t) ? dayKey(t) : null,
    );
  }

  /// Ø App-Zeit pro Tag (nur Tage mit Daten) im Vergleichszeitraum.
  Future<Duration?> _compareAvg(Period period) async {
    final (from, to) = period.kind == PeriodKind.day
        ? (addDays(period.start, -7), period.start)
        : (period.shift(-1).start, period.start);
    // Tage ohne jede Nutzung zählen nicht (Gerät war vermutlich aus)
    final rows = (await db.dailyStatsBetween(
      dayKey(from),
      dayKey(to),
    )).where((r) => r.appTimeMs > 0).toList();
    if (rows.isEmpty) return null;
    final sum = rows.fold(0, (s, r) => s + r.appTimeMs);
    return Duration(milliseconds: sum ~/ rows.length);
  }

  /// Tageswerte einer App im Zeitraum (ein Eintrag pro Tag, fehlende = 0).
  Future<List<AppTotal>> appPerDay(String package, Period period) async {
    final rows = {
      for (final r in await db.appDays(package, period.startKey, period.endKey)) r.dayKey: r,
    };
    return [
      for (final d in period.days)
        if (rows[dayKey(d)] case final r?)
          AppTotal(
            package,
            media: Duration(milliseconds: r.mediaMs),
            notifications: r.notifications,
            active: Duration(milliseconds: r.activeMs),
            service: Duration(milliseconds: r.serviceMs),
            launches: r.launches,
            mediaPlays: r.mediaPlays,
            reactionTime: Duration(milliseconds: r.reactionMs),
            reactions: r.reactions,
            scrollMarathons: r.scrollMarathons,
          )
        else
          AppTotal(package),
    ];
  }

  /// Sitzungen einer App an einem Tag (aktiv und Hintergrund).
  Future<List<Session>> appSessions(String package, DateTime day) async => [
    for (final s in await db.sessionsOf(dayKey(day)))
      if (s.packageName == package)
        Session(
          s.packageName,
          DateTime.fromMillisecondsSinceEpoch(s.start),
          DateTime.fromMillisecondsSinceEpoch(s.end),
          SessionType.values[s.type],
        ),
  ];
}
