import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/usage/period.dart';
import 'package:tracking_app/usage/period_stats.dart';
import 'package:tracking_app/usage/session_builder.dart';
import 'package:tracking_app/util/format.dart';

DateTime at(int h, int m) => DateTime(2026, 12, 1, h, m);

void main() {
  final day = DateTime(2026, 12, 1);

  test('Sitzung über eine Stundengrenze wird aufgeteilt', () {
    final h = hourlyTotals([TimeSpan(at(9, 50), at(10, 20))], day);
    expect(h[9], const Duration(minutes: 10));
    expect(h[10], const Duration(minutes: 20));
    expect(h.fold(Duration.zero, (a, b) => a + b), const Duration(minutes: 30));
  });

  test('Überlappungen (Split-Screen) zählen einmal', () {
    final h = hourlyTotals([
      TimeSpan(at(14, 0), at(14, 30)),
      TimeSpan(at(14, 10), at(14, 40)),
    ], day);
    expect(h[14], const Duration(minutes: 40));
  });

  test('Tag mit Zeitumstellung (Sommerzeit)', () {
    final dst = DateTime(2026, 3, 29);
    final from = DateTime(2026, 3, 29, 1, 30);
    final to = DateTime(2026, 3, 29, 3, 30);
    final h = hourlyTotals([TimeSpan(from, to)], dst);
    expect(h[2], Duration.zero, reason: '2 Uhr gibt es an diesem Tag nicht');
    expect(h.fold(Duration.zero, (a, b) => a + b), to.difference(from));
  });

  test('mergeSpans', () {
    final m = mergeSpans([
      TimeSpan(at(3, 0), at(4, 0)),
      TimeSpan(at(1, 0), at(2, 0)),
      TimeSpan(at(2, 0), at(2, 30)), // stößt an
      TimeSpan(at(5, 0), at(5, 0)), // leer
    ]);
    expect(m, hasLength(2));
    expect(m.first.end, at(2, 30));
  });

  test('Durchschnitt und Veränderung zählen nur Tage mit Daten', () {
    final week = Period.containing(PeriodKind.week, day);
    final data = PeriodData(
      period: week,
      days: [
        for (final d in week.days)
          d == day || d == DateTime(2026, 12, 2)
              ? DayTotal(d, appTime: const Duration(hours: 2), hasData: true)
              : DayTotal(d),
      ],
      apps: const [],
      compareAvgPerDay: const Duration(hours: 1),
    );
    expect(data.appTime, const Duration(hours: 4));
    expect(data.daysWithData, 2);
    expect(data.avgPerDay, const Duration(hours: 2));
    expect(data.change, closeTo(1.0, 1e-9));
  });

  test('keine Veränderung ohne Vergleichswerte', () {
    final p = Period.containing(PeriodKind.day, day);
    final data = PeriodData(
      period: p,
      days: [DayTotal(day, appTime: const Duration(minutes: 5), hasData: true)],
      apps: const [],
    );
    expect(data.change, isNull);
  });

  test('kleiner Vergleichswert: keine Veränderung, große als Faktor', () {
    final p = Period.containing(PeriodKind.day, day);
    PeriodData withRef(Duration ref) => PeriodData(
      period: p,
      days: [DayTotal(day, appTime: const Duration(minutes: 60), hasData: true)],
      apps: const [],
      compareAvgPerDay: ref,
    );
    expect(withRef(const Duration(minutes: 1)).change, isNull);
    expect(withRef(const Duration(minutes: 20)).change, closeTo(2, 1e-9));
    expect(formatChange(2), '×3,0');
    expect(formatChange(0.124), '+12 %');
    expect(formatChange(-0.5), '−50 %');
  });
}
