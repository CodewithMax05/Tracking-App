import '../util/days.dart';

/// Art des Zeitraums im Dashboard.
enum PeriodKind { day, week, month, year }

const _weekdays = ['Mo', 'Di', 'Mi', 'Do', 'Fr', 'Sa', 'So'];
const _months = [
  'Januar',
  'Februar',
  'März',
  'April',
  'Mai',
  'Juni',
  'Juli',
  'August',
  'September',
  'Oktober',
  'November',
  'Dezember',
];

String weekdayShort(DateTime d) => _weekdays[d.weekday - 1];

const _weekdaysLong = [
  'Montag',
  'Dienstag',
  'Mittwoch',
  'Donnerstag',
  'Freitag',
  'Samstag',
  'Sonntag',
];
String weekdayLong(DateTime d) => _weekdaysLong[d.weekday - 1];
String monthName(DateTime d) => _months[d.month - 1];

/// J, F, M, ... für Achsenbeschriftungen.
String monthLetter(int month) => _months[month - 1].substring(0, 1);

/// Ein Kalender-Zeitraum: ein Tag, eine Woche (Mo–So) oder ein Monat.
/// [start] ist Mitternacht des ersten Tages, [end] Mitternacht nach dem
/// letzten Tag (nicht mehr enthalten).
class Period {
  final PeriodKind kind;
  final DateTime start;

  const Period._(this.kind, this.start);

  /// Der Zeitraum der Art [kind], in dem [t] liegt.
  factory Period.containing(PeriodKind kind, DateTime t) {
    final d = dayStart(t);
    return switch (kind) {
      PeriodKind.day => Period._(kind, d),
      PeriodKind.week => Period._(kind, addDays(d, -(d.weekday - 1))),
      PeriodKind.month => Period._(kind, DateTime(d.year, d.month)),
      PeriodKind.year => Period._(kind, DateTime(d.year)),
    };
  }

  DateTime get end => switch (kind) {
    PeriodKind.day => nextDay(start),
    PeriodKind.week => addDays(start, 7),
    PeriodKind.month => DateTime(start.year, start.month + 1),
    PeriodKind.year => DateTime(start.year + 1),
  };

  /// Vorheriger (-1) oder nächster (+1) Zeitraum gleicher Art.
  Period shift(int delta) => switch (kind) {
    PeriodKind.day => Period._(kind, addDays(start, delta)),
    PeriodKind.week => Period._(kind, addDays(start, 7 * delta)),
    PeriodKind.month => Period._(kind, DateTime(start.year, start.month + delta)),
    PeriodKind.year => Period._(kind, DateTime(start.year + delta)),
  };

  /// Alle Tage des Zeitraums.
  List<DateTime> get days => daysBetween(start, addDays(end, -1)).toList();

  int get startKey => dayKey(start);

  /// Erster Schlüssel, der nicht mehr dazugehört.
  int get endKey => dayKey(end);

  bool contains(DateTime t) => !t.isBefore(start) && t.isBefore(end);

  /// Überschrift, z. B. "Heute", "Diese Woche", "Dezember 2026".
  String title(DateTime now) {
    final current = Period.containing(kind, now);
    if (this == current) {
      return const {
        PeriodKind.day: 'Heute',
        PeriodKind.week: 'Diese Woche',
        PeriodKind.month: 'Dieser Monat',
        PeriodKind.year: 'Dieses Jahr',
      }[kind]!;
    }
    if (this == current.shift(-1)) {
      return const {
        PeriodKind.day: 'Gestern',
        PeriodKind.week: 'Letzte Woche',
        PeriodKind.month: 'Letzter Monat',
        PeriodKind.year: 'Letztes Jahr',
      }[kind]!;
    }
    return switch (kind) {
      PeriodKind.day => weekdayLong(start),
      PeriodKind.week => 'KW ${isoWeek(start)}',
      PeriodKind.month => '${monthName(start)} ${start.year}',
      PeriodKind.year => '${start.year}',
    };
  }

  /// Unterzeile passend zu [title]: Steht der Wochentag schon im Titel,
  /// nur das Datum (keine doppelte Information).
  String subtitleFor(DateTime now) {
    if (kind == PeriodKind.day && title(now) == weekdayLong(start)) {
      return '${start.day}.${start.month}.${start.year}';
    }
    return subtitle;
  }

  /// Unterzeile mit dem genauen Datum.
  String get subtitle {
    String dm(DateTime d) => '${d.day}.${d.month}.';
    final last = addDays(end, -1);
    return switch (kind) {
      PeriodKind.day => '${weekdayShort(start)}, ${dm(start)}${start.year}',
      PeriodKind.week => '${dm(start)} – ${dm(last)}${last.year}',
      PeriodKind.month => '${monthName(start)} ${start.year}',
      PeriodKind.year => 'Januar – Dezember ${start.year}',
    };
  }

  @override
  bool operator ==(Object other) => other is Period && other.kind == kind && other.start == start;

  @override
  int get hashCode => Object.hash(kind, start);

  @override
  String toString() => '$kind $subtitle';
}

/// Kalenderwoche nach ISO 8601 (Woche mit dem ersten Donnerstag ist KW 1).
int isoWeek(DateTime d) {
  final thursday = addDays(dayStart(d), 4 - d.weekday);
  final jan1 = DateTime(thursday.year);
  // Tage über Kalenderdaten zählen, nicht über Stunden (Zeitumstellung)
  final dayOfYear = DateTime.utc(
    thursday.year,
    thursday.month,
    thursday.day,
  ).difference(DateTime.utc(jan1.year)).inDays;
  return dayOfYear ~/ 7 + 1;
}
