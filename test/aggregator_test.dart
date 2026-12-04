import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/data/aggregator.dart';
import 'package:tracking_app/data/database.dart';
import 'package:tracking_app/usage/session_builder.dart' show isIgnoredPackage;
import 'package:usage_collector/usage_collector.dart';

UsageEvent ev(String pkg, int type, DateTime t) =>
    UsageEvent(package: pkg, className: 'Main', type: type, time: t);

const resumed = UsageEventType.activityResumed;
const paused = UsageEventType.activityPaused;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late DailyAggregator agg;
  final now = DateTime(2026, 12, 2, 12);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    agg = DailyAggregator(db);
    await db.upsertApps({
      'launcher': const AppInfo(label: 'Launcher', isLauncher: true),
      'a': const AppInfo(label: 'A'),
    });
    await db.insertEvents([
      ev('launcher', resumed, DateTime(2026, 12, 1, 23, 0)),
      ev('launcher', paused, DateTime(2026, 12, 1, 23, 5)),
      ev('a', resumed, DateTime(2026, 12, 1, 23, 50)),
      ev('a', paused, DateTime(2026, 12, 2, 0, 20)),
      ev('android', UsageEventType.keyguardHidden, DateTime(2026, 12, 2, 8)),
    ]);
  });

  tearDown(() => db.close());

  test('berechnet alle Tage seit dem ältesten Event', () async {
    expect(await agg.update(now: now), 2);

    final d1 = (await db.dailyStat(20261201))!;
    final d2 = (await db.dailyStat(20261202))!;
    // Tag 1: A 10 min (Launcher zählt nicht zur App-Zeit)
    expect(d1.appTimeMs, const Duration(minutes: 10).inMilliseconds);
    // Tag 2: A 20 min ab Mitternacht, 1 Entsperrung
    expect(d2.appTimeMs, const Duration(minutes: 20).inMilliseconds);
    expect(d2.unlocks, 1);

    final apps1 = {for (final a in await db.dailyAppStatsOf(20261201)) a.packageName: a};
    expect(apps1['launcher']!.activeMs, const Duration(minutes: 5).inMilliseconds);
    expect(apps1['a']!.launches, 1);

    final s2 = await db.sessionsOf(20261202);
    expect(s2.single.start, DateTime(2026, 12, 2).millisecondsSinceEpoch);
  });

  test('Einrichtungsassistent zählt nie als Nutzung (frisch aufgesetztes Handy)', () async {
    expect(isIgnoredPackage('com.sec.android.app.SecSetupWizard'), isTrue);
    expect(isIgnoredPackage('com.google.android.setupwizard'), isTrue);
    expect(isIgnoredPackage('com.whatsapp'), isFalse);
    await db.insertEvents([
      // Samsung-Einrichtungsassistent bleibt ohne PAUSED "im Vordergrund"
      ev('com.sec.android.app.SecSetupWizard', resumed, DateTime(2026, 12, 2, 0, 30)),
      ev('a', resumed, DateTime(2026, 12, 2, 9)),
      ev('a', paused, DateTime(2026, 12, 2, 9, 10)),
    ]);
    await agg.update(now: now);
    final d2 = (await db.dailyStat(20261202))!;
    // nur A: 20 min nach Mitternacht + 10 min um 9 Uhr
    expect(d2.appTimeMs, const Duration(minutes: 30).inMilliseconds);
    final apps = {for (final a in await db.dailyAppStatsOf(20261202)) a.packageName};
    expect(apps.any(isIgnoredPackage), isFalse);
  });

  test('erneutes Berechnen erzeugt keine doppelten Zeilen', () async {
    await agg.update(now: now);
    await agg.update(now: now, changedFrom: DateTime(2026, 12, 1));
    expect(await db.sessionsOf(20261201), hasLength(2));
    expect(await db.dailyAppStatsOf(20261201), hasLength(2));
  });

  test('Gerät aus ohne "Gerät aus"-Event: Folgetage zählen nicht 24 h', () async {
    await db.insertEvents([
      // App bleibt am 2.12. offen, dann stirbt das Gerät
      ev('a', resumed, DateTime(2026, 12, 2, 22, 0)),
      ev('x', UsageEventType.configurationChange, DateTime(2026, 12, 2, 22, 30)),
      // Neustart erst am 5.12. (Boot-Block mit "Gerät an" kurz danach)
      ev('android', UsageEventType.configurationChange, DateTime(2026, 12, 5, 9, 0)),
      ev('android', UsageEventType.deviceStartup, DateTime(2026, 12, 5, 9, 0, 0, 120)),
    ]);
    await agg.update(now: DateTime(2026, 12, 5, 12));

    final apps2 = {for (final a in await db.dailyAppStatsOf(20261202)) a.packageName: a};
    // 00:00–00:20 (aus setUp) + 22:00–22:30
    expect(apps2['a']!.activeMs, const Duration(minutes: 50).inMilliseconds);
    // Am 2.12.: Sitzung 22:00 bis zum letzten Lebenszeichen 22:30
    final s2 = (await db.sessionsOf(20261202)).where((s) => s.packageName == 'a').last;
    expect(s2.end, DateTime(2026, 12, 2, 22, 30).millisecondsSinceEpoch);
    // 3. und 4.12.: Gerät war aus
    expect((await db.dailyStat(20261203))!.appTimeMs, 0);
    expect((await db.dailyStat(20261204))!.appTimeMs, 0);
  });

  test('84 h ohne Events und ohne "Gerät an": Zwischentage zählen nicht', () async {
    await db.insertEvents([
      ev('a', resumed, DateTime(2026, 12, 2, 20, 16)),
      // Emulator aus dem Snapshot fortgesetzt: kein "Gerät an"
      ev('android', UsageEventType.screenInteractive, DateTime(2026, 12, 6, 8, 45)),
      ev('launcher', resumed, DateTime(2026, 12, 6, 8, 45)),
    ]);
    await agg.update(now: DateTime(2026, 12, 6, 9));
    expect((await db.dailyStat(20261203))!.appTimeMs, 0);
    expect((await db.dailyStat(20261203))!.screenOnMs, 0);
    // Die Sitzung ab 20:16 hat keine Dauer (letztes Lebenszeichen ist ihr
    // Start); es bleiben nur die 20 min nach Mitternacht aus setUp.
    final apps2 = {for (final a in await db.dailyAppStatsOf(20261202)) a.packageName: a};
    expect(apps2['a']!.activeMs, const Duration(minutes: 20).inMilliseconds);
  });

  test('neue Engine-Version berechnet alle Tage neu', () async {
    await agg.update(now: now);
    await db.setMeta('engineVersion', '1');
    expect(await agg.update(now: now), 2);
    expect(await db.getMeta('engineVersion'), '${DailyAggregator.engineVersion}');
  });

  test('bereits berechnete Tage werden nur mit changedFrom neu berechnet', () async {
    await agg.update(now: now);
    expect(await agg.update(now: now), 0);
    expect(await agg.update(now: now, changedFrom: DateTime(2026, 12, 2, 11)), 1);
  });
}
