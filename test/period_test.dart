import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/usage/period.dart';

void main() {
  test('Woche beginnt am Montag', () {
    // 2.12.2026 ist ein Mittwoch
    final w = Period.containing(PeriodKind.week, DateTime(2026, 12, 2, 15));
    expect(w.start, DateTime(2026, 11, 30));
    expect(w.end, DateTime(2026, 12, 7));
    expect(w.days, hasLength(7));
    expect(w.subtitle, '30.11. – 6.12.2026');
  });

  test('Sonntag gehört zur Woche davor', () {
    final w = Period.containing(PeriodKind.week, DateTime(2026, 12, 6));
    expect(w.start, DateTime(2026, 11, 30));
  });

  test('Monat und Jahreswechsel', () {
    final m = Period.containing(PeriodKind.month, DateTime(2026, 12, 31, 23));
    expect(m.start, DateTime(2026, 12));
    expect(m.end, DateTime(2027, 1));
    expect(m.days, hasLength(31));
    expect(m.shift(1).start, DateTime(2027, 1));
    expect(m.shift(-10).start, DateTime(2026, 2));
    expect(m.shift(-10).days, hasLength(28));
  });

  test('Woche mit Zeitumstellung hat trotzdem 7 Tage', () {
    // 29.3.2026: Sommerzeit beginnt
    final w = Period.containing(PeriodKind.week, DateTime(2026, 3, 29, 12));
    expect(w.start, DateTime(2026, 3, 23));
    expect(w.days, hasLength(7));
    expect(w.shift(1).start, DateTime(2026, 3, 30));
    // 25.10.2026: Winterzeit beginnt
    final o = Period.containing(PeriodKind.week, DateTime(2026, 10, 25, 12));
    expect(o.days.last, DateTime(2026, 10, 25));
    expect(o.end, DateTime(2026, 10, 26));
  });

  test('Titel relativ zu heute', () {
    final now = DateTime(2026, 12, 2, 10);
    expect(Period.containing(PeriodKind.day, now).title(now), 'Heute');
    expect(Period.containing(PeriodKind.day, now).shift(-1).title(now), 'Gestern');
    expect(
      Period.containing(PeriodKind.day, DateTime(2026, 11, 28)).title(now),
      'Samstag',
    );
    expect(Period.containing(PeriodKind.week, now).title(now), 'Diese Woche');
    expect(Period.containing(PeriodKind.week, now).shift(-1).title(now), 'Letzte Woche');
    expect(Period.containing(PeriodKind.week, now).shift(-2).title(now), 'KW 47');
    expect(Period.containing(PeriodKind.month, now).shift(-2).title(now), 'Oktober 2026');
  });

  test('Tag: Titel Wochentag, Unterzeile nur Datum', () {
    final now = DateTime(2026, 12, 2, 10);
    final d = Period.containing(PeriodKind.day, DateTime(2026, 11, 30));
    expect(d.title(now), 'Montag');
    expect(d.subtitleFor(now), '30.11.2026');
    expect(Period.containing(PeriodKind.day, now).subtitleFor(now), 'Mi, 2.12.2026');
  });

  test('contains und Schlüssel', () {
    final d = Period.containing(PeriodKind.day, DateTime(2026, 12, 1, 8));
    expect(d.contains(DateTime(2026, 12, 1, 23, 59)), isTrue);
    expect(d.contains(DateTime(2026, 12, 2)), isFalse);
    expect(d.startKey, 20261201);
    expect(d.endKey, 20261202);
  });

  test('ISO-Kalenderwoche', () {
    expect(isoWeek(DateTime(2026, 1, 1)), 1); // Donnerstag
    expect(isoWeek(DateTime(2027, 1, 1)), 53); // Freitag, gehört zu KW 53/2026
    expect(isoWeek(DateTime(2026, 12, 2)), 49);
  });
}
