import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/data/database.dart';
import 'package:tracking_app/data/harvester.dart';
import 'package:tracking_app/data/insights_repository.dart';
import 'package:tracking_app/data/stats_repository.dart';
import 'package:tracking_app/usage/period.dart';
import 'package:tracking_app/usage/session_builder.dart';
import 'package:tracking_app/util/format.dart';
import 'package:usage_collector/usage_collector.dart';

import 'fakes.dart';

DateTime t(int h, [int m = 0]) => DateTime(2026, 12, 1, h, m);

UsageEvent ev(String pkg, int type, DateTime time, [String cls = 'Main']) =>
    UsageEvent(package: pkg, className: cls, type: type, time: time);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('Medien in der Session-Engine', () {
    test('Wiedergabe wird eigene Zeit, unabhängig von aktiv', () {
      final r = buildReport(
        [
          ev('music', UsageEventType.activityResumed, t(8)),
          ev('music', UsageEventType.mediaPlaying, t(8, 1), ''),
          ev('music', UsageEventType.activityPaused, t(8, 2)),
          ev('music', UsageEventType.mediaStopped, t(8, 41), ''),
        ],
        DateTime(2026, 12, 1),
        DateTime(2026, 12, 2),
      );
      expect(r.apps['music']!.active, const Duration(minutes: 2));
      expect(r.apps['music']!.media, const Duration(minutes: 40));
      expect(r.apps['music']!.foregroundService, Duration.zero);
      expect(r.appTime, const Duration(minutes: 2), reason: 'Medien zählen nicht zur App-Zeit');
    });

    test('Gerät aus beendet die Wiedergabe', () {
      final r = buildReport(
        [
          ev('music', UsageEventType.mediaPlaying, t(22), ''),
          ev('android', UsageEventType.deviceShutdown, t(23)),
        ],
        DateTime(2026, 12, 1),
        DateTime(2026, 12, 2),
      );
      expect(r.apps['music']!.media, const Duration(hours: 1));
    });
  });

  group('Sammeln', () {
    late AppDatabase db;
    late FakeCollector android;
    final now = t(12);

    setUp(() {
      db = AppDatabase(NativeDatabase.memory());
      android = FakeCollector();
    });

    tearDown(() => db.close());

    test('Medien-Puffer und Datenvolumen landen in der Datenbank', () async {
      android.events.addAll([
        ev('music', UsageEventType.activityResumed, t(9)),
        ev('music', UsageEventType.activityPaused, t(9, 5)),
      ]);
      android.mediaBuffer.addAll([
        ev('music', UsageEventType.mediaPlaying, t(9, 1), ''),
        ev('music', UsageEventType.mediaStopped, t(10, 1), ''),
      ]);
      android.network.addAll(const [
        NetworkUsage(package: 'music', network: 'wifi', fgRx: 1000, bgRx: 4000),
        NetworkUsage(package: 'music', network: 'mobile', bgTx: 500),
        NetworkUsage(package: 'idle', network: 'wifi'),
      ]);
      await Harvester(db, android, now: () => now).run(source: 'App');
      expect(android.mediaBuffer, isEmpty, reason: 'Puffer wird geleert');

      final data = await StatsRepository(db).load(Period.containing(PeriodKind.day, now));
      final music = data.apps.firstWhere((a) => a.package == 'music');
      expect(music.media, const Duration(hours: 1));
      expect(music.active, const Duration(minutes: 5));

      // Netz: Der Fake liefert für jeden Tag dieselben Werte; heute zählt
      final n = data.network.single;
      expect(n.package, 'music');
      expect(n.wifi, 5000);
      expect(n.mobile, 500);
      expect(n.foreground, 1000);
      expect(n.background, 4500);
    });
  });

  test('Gesamtlimit zählt die App-Zeit aller Apps', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final android = FakeCollector();
    android.events.addAll([
      ev('a', UsageEventType.activityResumed, t(8)),
      ev('a', UsageEventType.activityPaused, t(9)),
      ev('b', UsageEventType.activityResumed, t(9)),
      ev('b', UsageEventType.activityPaused, t(10)),
    ]);
    await Harvester(db, android, now: () => t(12)).run(source: 'App');
    await db.setLimit(totalLimitKey, 90);
    expect(await checkLimits(db, android, t(12)), 1);
    expect(android.notifications.single.$2, contains('alle Apps zusammen'));
    expect(android.notifications.single.$3, contains('2 h'));
    await db.close();
  });

  test('Bytes lesbar', () {
    expect(formatBytes(512), '512 B');
    expect(formatBytes(1500), '1,5 KB');
    expect(formatBytes(1234567), '1,2 MB');
    expect(formatBytes(3400000000), '3,4 GB');
    expect(formatBytes(250000000), '250 MB');
  });
}
