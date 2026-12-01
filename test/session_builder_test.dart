import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/usage/session_builder.dart';
import 'package:tracking_app/usage/usage_models.dart';

final day = DateTime(2026, 12, 1);
DateTime at(int h, int m, [int s = 0]) => DateTime(2026, 12, 1, h, m, s);

UsageEvent ev(String pkg, int type, DateTime t, [String cls = 'Main']) =>
    UsageEvent(package: pkg, className: cls, type: type, time: t);

const resumed = UsageEventType.activityResumed;
const paused = UsageEventType.activityPaused;
const stopped = UsageEventType.activityStopped;

UsageReport report(List<UsageEvent> events, {DateTime? end}) =>
    buildReport(events, day, end ?? day.add(const Duration(days: 1)));

void main() {
  test('einfaches Öffnen und Schließen ergibt eine aktive Sitzung', () {
    final r = report([
      ev('a', resumed, at(10, 0)),
      ev('a', paused, at(10, 5)),
      ev('a', stopped, at(10, 5, 1)),
    ]);
    expect(r.sessions, hasLength(1));
    expect(r.apps['a']!.active, const Duration(minutes: 5));
    expect(r.apps['a']!.launches, 1);
  });

  test('Wechsel zwischen Activities derselben App bleibt eine Sitzung', () {
    final r = report([
      ev('a', resumed, at(10, 0), 'A1'),
      ev('a', paused, at(10, 2), 'A1'),
      ev('a', resumed, at(10, 2, 1), 'A2'),
      ev('a', paused, at(10, 4), 'A2'),
    ]);
    expect(r.sessions, hasLength(1));
    expect(r.apps['a']!.active, const Duration(minutes: 4));
  });

  test('App war schon vor Tagesbeginn offen', () {
    final r = report([ev('a', paused, at(0, 10))]);
    expect(r.sessions.single.start, day);
    expect(r.apps['a']!.active, const Duration(minutes: 10));
  });

  test('offene Sitzung wird am Ende des Zeitraums abgeschnitten', () {
    final r = report([ev('a', resumed, at(23, 50))]);
    expect(r.apps['a']!.active, const Duration(minutes: 10));
  });

  test('Bildschirm aus beendet Sitzung, auch wenn PAUSED fehlt', () {
    final r = report([
      ev('android', UsageEventType.screenInteractive, at(9, 0)),
      ev('a', resumed, at(9, 0)),
      ev('android', UsageEventType.screenNonInteractive, at(9, 3)),
      ev('a', paused, at(9, 30)), // verspätet, darf nicht zählen
    ]);
    expect(r.apps['a']!.active, const Duration(minutes: 3));
    expect(r.screenOn, const Duration(minutes: 3));
  });

  test('App-Wechsel ergibt getrennte Sitzungen', () {
    final r = report([
      ev('a', resumed, at(8, 0)),
      ev('a', paused, at(8, 1)),
      ev('b', resumed, at(8, 1)),
      ev('b', paused, at(8, 3)),
      ev('a', resumed, at(8, 10)),
      ev('a', paused, at(8, 11)),
    ]);
    expect(r.apps['a']!.active, const Duration(minutes: 2));
    expect(r.apps['a']!.launches, 2);
    expect(r.apps['b']!.active, const Duration(minutes: 2));
  });

  test('Foreground-Service zählt als Hintergrund, nicht als aktiv', () {
    final r = report([
      ev('music', resumed, at(7, 0)),
      ev('music', UsageEventType.foregroundServiceStart, at(7, 0, 30), 'Player'),
      ev('music', paused, at(7, 1)),
      ev('music', UsageEventType.foregroundServiceStop, at(7, 31), 'Player'),
    ]);
    expect(r.apps['music']!.active, const Duration(minutes: 1));
    expect(r.apps['music']!.foregroundService, const Duration(minutes: 30, seconds: 30));
  });

  test('Service lief schon vor Tagesbeginn', () {
    final r = report([
      ev('nav', UsageEventType.foregroundServiceStop, at(0, 20), 'Nav'),
    ]);
    expect(r.apps['nav']!.foregroundService, const Duration(minutes: 20));
  });

  test('Entsperrungen werden gezählt', () {
    final r = report([
      ev('android', UsageEventType.keyguardHidden, at(6, 0)),
      ev('android', UsageEventType.keyguardHidden, at(12, 0)),
    ]);
    expect(r.unlocks, 2);
  });

  test('Events in falscher Reihenfolge werden sortiert', () {
    final r = report([
      ev('a', paused, at(10, 5)),
      ev('a', resumed, at(10, 0)),
    ]);
    expect(r.apps['a']!.active, const Duration(minutes: 5));
  });
}
