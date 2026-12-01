import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/util/days.dart';

void main() {
  // Diese Tests funktionieren in jeder Zeitzone. Auf einem Rechner in
  // deutscher Zeit prüfen sie zusätzlich die Zeitumstellung.

  test('nextDay landet bei Zeitumstellung (Oktober, 25 h) auf Mitternacht', () {
    final next = nextDay(DateTime(2026, 10, 25));
    expect(next, DateTime(2026, 10, 26));
    expect(next.hour, 0);
  });

  test('nextDay landet bei Zeitumstellung (März, 23 h) auf Mitternacht', () {
    final next = nextDay(DateTime(2026, 3, 29));
    expect(next, DateTime(2026, 3, 30));
    expect(next.hour, 0);
  });

  test('Tageslänge darf 23, 24 oder 25 Stunden sein', () {
    for (final d in [DateTime(2026, 3, 29), DateTime(2026, 6, 1), DateTime(2026, 10, 25)]) {
      final h = nextDay(d).difference(d).inHours;
      expect([23, 24, 25], contains(h));
    }
  });

  test('Monats- und Jahreswechsel', () {
    expect(nextDay(DateTime(2026, 12, 31)), DateTime(2027, 1, 1));
    expect(addDays(DateTime(2026, 3, 1), -1), DateTime(2026, 2, 28));
  });

  test('dayKey hin und zurück', () {
    expect(dayKey(DateTime(2026, 12, 1, 15, 30)), 20261201);
    expect(fromDayKey(20261201), DateTime(2026, 12, 1));
  });

  test('daysBetween zählt beide Enden mit, auch über die Zeitumstellung', () {
    final days = daysBetween(DateTime(2026, 10, 24, 18), DateTime(2026, 10, 27, 1)).toList();
    expect(days.map(dayKey), [20261024, 20261025, 20261026, 20261027]);
  });
}
