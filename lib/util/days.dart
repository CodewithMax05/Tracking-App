/// Hilfsfunktionen für Kalendertage in lokaler Zeit.
///
/// Wichtig: Ein Tag ist nicht immer 24 Stunden lang (Zeitumstellung: 23 h
/// im März, 25 h im Oktober). Deshalb nie `day.add(Duration(days: 1))`,
/// sondern immer [nextDay] verwenden.
library;

/// Mitternacht (lokal) des Tages von [t].
DateTime dayStart(DateTime t) => DateTime(t.year, t.month, t.day);

/// Mitternacht des Folgetages. DateTime normalisiert Überläufe (32.12. → 1.1.).
DateTime nextDay(DateTime day) => DateTime(day.year, day.month, day.day + 1);

/// Mitternacht [delta] Tage vor/nach [day].
DateTime addDays(DateTime day, int delta) =>
    DateTime(day.year, day.month, day.day + delta);

/// Schlüssel für die Datenbank, z. B. 20261201.
int dayKey(DateTime day) => day.year * 10000 + day.month * 100 + day.day;

DateTime fromDayKey(int key) =>
    DateTime(key ~/ 10000, (key ~/ 100) % 100, key % 100);

/// Alle Tage von [from] bis einschließlich [to].
Iterable<DateTime> daysBetween(DateTime from, DateTime to) sync* {
  var d = dayStart(from);
  final last = dayStart(to);
  while (!d.isAfter(last)) {
    yield d;
    d = nextDay(d);
  }
}
