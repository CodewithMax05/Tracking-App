import '../util/days.dart';
import 'period.dart';
import 'session_builder.dart';

/// Werte eines einzelnen Tages (für Balkendiagramme).
class DayTotal {
  final DateTime day;
  final Duration appTime;
  final Duration screenOn;
  final int unlocks;

  /// Hintergrund-Zeit (gleichzeitige Apps einfach gezählt)
  final Duration background;

  /// false = für diesen Tag gibt es (noch) keine Daten
  final bool hasData;

  const DayTotal(
    this.day, {
    this.appTime = Duration.zero,
    this.screenOn = Duration.zero,
    this.unlocks = 0,
    this.background = Duration.zero,
    this.hasData = false,
  });
}

/// Summe einer App über einen Zeitraum.
class AppTotal {
  final String package;
  final Duration active;
  final Duration service;
  final int launches;

  /// Medienwiedergabe (M5), kann sich mit aktiv/Dienst überschneiden.
  final Duration media;

  /// Benachrichtigungen (bei Messengern ungefähr die Nachrichten)
  final int notifications;

  /// Gestartete Wiedergaben (Musik/Video)
  final int mediaPlays;

  /// Reaktionszeit auf Benachrichtigungen: Summe und Anzahl
  final Duration reactionTime;
  final int reactions;

  /// Scroll-Marathons (ab 20 min am Stück)
  final int scrollMarathons;

  const AppTotal(
    this.package, {
    this.active = Duration.zero,
    this.service = Duration.zero,
    this.launches = 0,
    this.media = Duration.zero,
    this.notifications = 0,
    this.mediaPlays = 0,
    this.reactionTime = Duration.zero,
    this.reactions = 0,
    this.scrollMarathons = 0,
  });

  Duration get total => active + service;
}

/// Datenvolumen einer App in einem Zeitraum (Bytes).
class AppNetwork {
  final String package;
  final int wifi;
  final int mobile;
  final int foreground;
  final int background;

  const AppNetwork(
    this.package, {
    this.wifi = 0,
    this.mobile = 0,
    this.foreground = 0,
    this.background = 0,
  });

  int get total => wifi + mobile;
}

/// Alles, was das Dashboard für einen Zeitraum anzeigt.
class PeriodData {
  final Period period;
  final List<DayTotal> days;

  /// Nach aktiver Zeit sortiert (größte zuerst), inkl. Startbildschirm.
  final List<AppTotal> apps;

  /// Nur bei Tagesansicht: App-Zeit pro Stunde (24 Werte, bei Zeitumstellung
  /// kann eine Stunde leer bleiben).
  final List<Duration>? hourly;

  /// Nur bei Tagesansicht: aktive Sitzungen (ohne Startbildschirm) für den
  /// Zeitstrahl.
  final List<Session>? sessions;

  /// Nur bei Tagesansicht: Ø App-Zeit pro Stunde der 7 Tage davor (nur Tage
  /// mit Nutzung), für die Vergleichslinie im kumulierten Diagramm.
  final List<Duration>? compareHourly;

  /// Durchschnittliche App-Zeit pro Tag im Vergleichszeitraum (null = keine
  /// Daten). Tag: die 7 Tage davor, Woche/Monat: der Zeitraum davor.
  final Duration? compareAvgPerDay;

  const PeriodData({
    required this.period,
    required this.days,
    required this.apps,
    this.hourly,
    this.sessions,
    this.compareHourly,
    this.compareAvgPerDay,
    this.network = const [],
    this.runningDay,
  });

  /// Tag, der gerade läuft (heute), falls er im Zeitraum liegt. Er ist noch
  /// nicht fertig und zählt deshalb nicht in den Durchschnitt.
  final int? runningDay;

  /// Datenvolumen pro App, größtes zuerst.
  final List<AppNetwork> network;

  int get networkTotal => network.fold(0, (s, n) => s + n.total);

  int get notifications => apps.fold(0, (s, a) => s + a.notifications);

  Duration get appTime => days.fold(Duration.zero, (s, d) => s + d.appTime);
  Duration get screenOn => days.fold(Duration.zero, (s, d) => s + d.screenOn);
  int get unlocks => days.fold(0, (s, d) => s + d.unlocks);
  int get daysWithData => days.where((d) => d.hasData).length;
  bool get isEmpty => daysWithData == 0;

  /// Tage mit Nutzung (Tage mit 0 Minuten waren meist "Gerät aus").
  int get usedDays => days.where((d) => d.appTime > Duration.zero).length;

  /// Fertige Tage mit Nutzung (ohne den laufenden Tag).
  List<DayTotal> get _completeUsed => [
    for (final d in days)
      if (d.appTime > Duration.zero && dayKey(d.day) != runningDay) d,
  ];

  /// Läuft heute im Zeitraum mit und bleibt beim Durchschnitt außen vor?
  bool get avgExcludesToday =>
      runningDay != null && _completeUsed.isNotEmpty && _completeUsed.length < usedDays;

  /// Ø App-Zeit pro Tag mit Nutzung. Der angebrochene heutige Tag zählt
  /// nicht mit (sonst wäre der Schnitt morgens immer zu niedrig), außer er
  /// ist der einzige Tag.
  Duration get avgPerDay {
    final full = _completeUsed;
    if (full.isNotEmpty) {
      return full.fold(Duration.zero, (s, d) => s + d.appTime) ~/ full.length;
    }
    return usedDays == 0 ? Duration.zero : appTime ~/ usedDays;
  }

  Duration get activeTotal => apps.fold(Duration.zero, (s, a) => s + a.active);
  Duration get serviceTotal => apps.fold(Duration.zero, (s, a) => s + a.service);

  /// Hintergrund-Zeit ohne Doppelzählung gleichzeitiger Apps.
  Duration get backgroundTotal => days.fold(Duration.zero, (s, d) => s + d.background);

  /// Kleinster Vergleichswert, ab dem eine Veränderung angezeigt wird.
  static const minCompare = Duration(minutes: 5);

  /// Veränderung gegenüber dem Vergleichszeitraum, z. B. 0.12 = +12 %.
  /// Tag: Tageswert gegen Ø, Woche/Monat: Ø pro Tag gegen Ø pro Tag.
  double? get change {
    final ref = compareAvgPerDay;
    // Bei sehr kleinem Vergleichswert wären die Prozente sinnlos (+5000 %)
    if (ref == null || ref < minCompare || isEmpty) return null;
    // Woche/Monat mit nur dem angebrochenen Tag: noch kein fairer Vergleich
    if (period.kind != PeriodKind.day && runningDay != null && _completeUsed.isEmpty) return null;
    final value = period.kind == PeriodKind.day ? appTime : avgPerDay;
    return value.inMilliseconds / ref.inMilliseconds - 1;
  }
}

/// Teilt die Gesamtzeit der Zeitspannen auf die Stunden des Tages auf.
/// Überlappende Spannen (Split-Screen) zählen nur einmal.
List<Duration> hourlyTotals(Iterable<TimeSpan> spans, DateTime day) {
  final merged = mergeSpans(spans);
  final result = List.filled(24, Duration.zero);
  for (var h = 0; h < 24; h++) {
    final hStart = DateTime(day.year, day.month, day.day, h);
    final hEnd = DateTime(day.year, day.month, day.day, h + 1);
    // Zeitumstellung: Stunde 2 gibt es im März nicht (normalisiert auf 3 Uhr)
    if (hStart.hour != h) continue;
    for (final s in merged) {
      final a = s.start.isAfter(hStart) ? s.start : hStart;
      final b = s.end.isBefore(hEnd) ? s.end : hEnd;
      if (b.isAfter(a)) result[h] += b.difference(a);
    }
  }
  return result;
}

/// Fasst überlappende oder aneinanderstoßende Zeitspannen zusammen.
List<TimeSpan> mergeSpans(Iterable<TimeSpan> spans) {
  final sorted = spans.where((s) => s.end.isAfter(s.start)).toList()
    ..sort((a, b) => a.start.compareTo(b.start));
  final result = <TimeSpan>[];
  for (final s in sorted) {
    if (result.isNotEmpty && !s.start.isAfter(result.last.end)) {
      final last = result.removeLast();
      result.add(TimeSpan(last.start, s.end.isAfter(last.end) ? s.end : last.end));
    } else {
      result.add(s);
    }
  }
  return result;
}

/// Summen pro Kalendermonat (Index 0 = Januar) für die Jahresansicht.
List<Duration> monthlySums(Iterable<(DateTime, Duration)> values) {
  final out = List.filled(12, Duration.zero);
  for (final (d, v) in values) {
    out[d.month - 1] += v;
  }
  return out;
}
