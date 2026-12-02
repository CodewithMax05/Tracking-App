import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/usage/session_builder.dart';
import 'package:usage_collector/usage_collector.dart';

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
    final r = report([ev('nav', UsageEventType.foregroundServiceStop, at(0, 20), 'Nav')]);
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
    final r = report([ev('a', paused, at(10, 5)), ev('a', resumed, at(10, 0))]);
    expect(r.apps['a']!.active, const Duration(minutes: 5));
  });

  group('M2', () {
    test('Sitzung über Mitternacht wird auf beide Tage verteilt', () {
      final events = [ev('a', resumed, at(23, 50)), ev('a', paused, at2(0, 10))];
      final d1 = buildReport(events, day, day2);
      final d2 = buildReport(
        events,
        day2,
        DateTime(2026, 12, 3),
        streamStart: day2.subtract(const Duration(hours: 12)),
      );
      expect(d1.apps['a']!.active, const Duration(minutes: 10));
      expect(d1.apps['a']!.launches, 1);
      expect(d2.apps['a']!.active, const Duration(minutes: 10));
      expect(d2.apps['a']!.launches, 0, reason: 'am 2. Tag nicht neu geöffnet');
      expect(d2.sessions.single.start, day2);
    });

    test('Bildschirmzeit über Mitternacht wird zugeschnitten', () {
      final events = [
        ev('android', UsageEventType.screenInteractive, at(23, 30)),
        ev('android', UsageEventType.screenNonInteractive, at2(0, 15)),
      ];
      final d2 = buildReport(
        events,
        day2,
        DateTime(2026, 12, 3),
        streamStart: day2.subtract(const Duration(hours: 12)),
      );
      expect(d2.screenOn, const Duration(minutes: 15));
    });

    test('Neustart ohne "Gerät aus" beendet Sitzungen beim letzten Event', () {
      final r = report([
        ev('android', UsageEventType.screenInteractive, at(10, 0)),
        ev('a', resumed, at(10, 0)),
        ev('a', UsageEventType.foregroundServiceStart, at(10, 1), 'Svc'),
        ev('x', UsageEventType.configurationChange, at(10, 5)),
        // Akku leer, dann Neustart um 12:00
        ev('android', UsageEventType.deviceStartup, at(12, 0)),
      ]);
      expect(r.apps['a']!.active, const Duration(minutes: 5));
      expect(r.apps['a']!.foregroundService, const Duration(minutes: 4));
      expect(r.screenOn, const Duration(minutes: 5));
    });

    test('Boot-Events kurz VOR "Gerät an" (echte Reihenfolge im Emulator)', () {
      final boot = at(11, 36, 5);
      final startup = boot.add(const Duration(milliseconds: 123));
      final r = report([
        ev('android', UsageEventType.screenInteractive, at(9, 48)),
        ev('app', resumed, at(9, 57, 2)),
        ev('launcher', stopped, at(9, 57, 7)),
        // Emulator ohne "Gerät aus" beendet, Neustart um 11:36
        ev('android', UsageEventType.configurationChange, boot),
        ev('android', UsageEventType.screenInteractive, boot),
        ev('launcher', resumed, boot),
        ev('android', UsageEventType.deviceStartup, startup),
        ev('launcher', paused, at(11, 36, 42)),
      ]);
      expect(
        r.apps['app']!.active,
        const Duration(seconds: 5),
        reason: 'endet beim letzten Lebenszeichen 09:57:07',
      );
      expect(
        r.apps['launcher']!.active,
        const Duration(seconds: 37),
        reason: 'Launcher-Sitzung aus dem Boot-Block bleibt erhalten',
      );
      // 09:48:00–09:57:07 und ab 11:36:05 bis Tagesende
      expect(
        r.screenOn,
        const Duration(minutes: 9, seconds: 7) + DateTime(2026, 12, 2).difference(boot),
      );
    });

    test('Lange Funkstille ohne "Gerät an" (Emulator-Snapshot) beendet Sitzungen', () {
      final r = buildReport(
        [
          ev('android', UsageEventType.screenInteractive, at(8, 0)),
          ev('app', resumed, at(8, 0)),
          ev('svc', UsageEventType.foregroundServiceStart, at(8, 0), 'S'),
          // 7 Stunden kein einziges Event, dann geht es normal weiter
          ev('android', UsageEventType.screenInteractive, at(15, 0)),
          ev('launcher', resumed, at(15, 0)),
          ev('launcher', paused, at(15, 1)),
        ],
        day,
        at(16, 0),
      );
      expect(
        r.sessions.where((s) => s.package == 'app'),
        isEmpty,
        reason: 'App-Sitzung endet bei 08:00, also 0 s',
      );
      expect(
        r.screenOn,
        const Duration(hours: 1),
        reason: 'nur 15:00–16:00, nicht die 7 h Funkstille',
      );
      expect(
        r.apps['svc']!.foregroundService,
        const Duration(hours: 8),
        reason: 'Dienste erst ab 24 h Funkstille beendet',
      );
    });

    test('"Gerät an" und "Bildschirm an" zur selben Zeit: Bildschirmzeit zählt', () {
      final r = report([
        ev('android', UsageEventType.screenInteractive, at(12, 0)),
        ev('android', UsageEventType.deviceStartup, at(12, 0)),
        ev('android', UsageEventType.screenNonInteractive, at(12, 10)),
      ]);
      expect(r.screenOn, const Duration(minutes: 10));
    });

    test('Sitzungen unter 1 Sekunde werden verworfen', () {
      final r = report([
        ev('launcher', resumed, at(9, 0, 0)),
        ev('launcher', paused, DateTime(2026, 12, 1, 9, 0, 0, 500)),
        ev('a', resumed, at(9, 0, 1)),
        ev('a', paused, at(9, 1)),
      ]);
      expect(r.apps.containsKey('launcher'), isFalse);
      expect(r.sessions, hasLength(1));
    });

    test('App-Zeit zählt Split-Screen nicht doppelt und ohne Startbildschirm', () {
      final r = buildReport(
        [
          ev('launcher', resumed, at(9, 50)),
          ev('launcher', paused, at(10, 0)),
          ev('a', resumed, at(10, 0)),
          ev('b', resumed, at(10, 5)),
          ev('a', paused, at(10, 10)),
          ev('b', paused, at(10, 15)),
        ],
        day,
        day.add(const Duration(days: 1)),
        excludeFromAppTime: {'launcher'},
      );
      expect(r.apps['a']!.active, const Duration(minutes: 10));
      expect(r.apps['b']!.active, const Duration(minutes: 10));
      expect(r.apps['launcher']!.active, const Duration(minutes: 10));
      expect(r.appTime, const Duration(minutes: 15));
    });

    test('unionDuration', () {
      expect(unionDuration([]), Duration.zero);
      expect(
        unionDuration([
          TimeSpan(at(1, 0), at(2, 0)),
          TimeSpan(at(1, 30), at(1, 45)), // liegt innen
          TimeSpan(at(3, 0), at(3, 30)),
        ]),
        const Duration(minutes: 90),
      );
    });
  });

  group('Feldtest-Korrekturen', () {
    test('Hintergrund: gleichzeitige Apps zählen einmal, nie mehr als der Tag', () {
      final r = report([
        ev('chatgpt', UsageEventType.foregroundServiceStart, at(0, 0), 'Voice'),
        ev('auto', UsageEventType.foregroundServiceStart, at(0, 0), 'Car'),
        ev('blitzer', UsageEventType.foregroundServiceStart, at(6, 0), 'Gps'),
        ev('x', UsageEventType.configurationChange, at(12, 0)),
        ev('x', UsageEventType.configurationChange, at(18, 0)),
      ]);
      // Pro App bis zu 24 h, zusammen aber nur einmal
      expect(r.apps['chatgpt']!.foregroundService, const Duration(hours: 24));
      expect(r.apps['auto']!.foregroundService, const Duration(hours: 24));
      expect(r.backgroundTime, const Duration(hours: 24));
    });

    test('Chrome-Tab aus der Google-App zählt für Google (wie Wellbeing)', () {
      const tab = 'org.chromium.chrome.browser.customtabs.CustomTabActivity';
      final r = report([
        ev('google', resumed, at(9, 0)),
        ev('google', paused, at(9, 10)),
        ev('chrome', resumed, at(9, 10), tab),
        ev('chrome', paused, at(9, 40), tab),
        ev('google', resumed, at(9, 40)),
        ev('google', paused, at(9, 45)),
        // normales Chrome bleibt Chrome
        ev('chrome', resumed, at(10, 0), 'ChromeTabbedActivity'),
        ev('chrome', paused, at(10, 5), 'ChromeTabbedActivity'),
      ]);
      expect(r.apps['google']!.active, const Duration(minutes: 45));
      expect(r.apps['chrome']!.active, const Duration(minutes: 5));
    });

    test('Android Auto bei ausgeschaltetem Handy-Display zählt nicht als aktiv', () {
      final r = report([
        ev('android', UsageEventType.screenNonInteractive, at(8, 0)),
        ev('auto', resumed, at(8, 1), 'CarActivity'),
        ev('auto', UsageEventType.foregroundServiceStart, at(8, 1), 'CarService'),
        ev('auto', paused, at(9, 0), 'CarActivity'),
        ev('auto', UsageEventType.foregroundServiceStop, at(9, 0), 'CarService'),
        ev('android', UsageEventType.screenInteractive, at(9, 5)),
        ev('a', resumed, at(9, 5)),
        ev('a', paused, at(9, 10)),
      ]);
      expect(r.apps['auto']?.active ?? Duration.zero, Duration.zero);
      expect(r.apps['auto']!.foregroundService, const Duration(minutes: 59));
      expect(r.appTime, const Duration(minutes: 5));
    });

    test('ohne Bildschirm-Events bleibt aktive Zeit erhalten', () {
      final r = report([ev('a', resumed, at(10, 0)), ev('a', paused, at(10, 30))]);
      expect(r.apps['a']!.active, const Duration(minutes: 30));
    });
  });
}

final day2 = DateTime(2026, 12, 2);
DateTime at2(int h, int m, [int s = 0]) => DateTime(2026, 12, 2, h, m, s);
