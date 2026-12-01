import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/data/aggregator.dart';
import 'package:tracking_app/data/database.dart';
import 'package:tracking_app/data/stats_repository.dart';
import 'package:tracking_app/usage/period.dart';
import 'package:usage_collector/usage_collector.dart';

UsageEvent ev(String pkg, int type, DateTime t) =>
    UsageEvent(package: pkg, className: 'Main', type: type, time: t);

const resumed = UsageEventType.activityResumed;
const paused = UsageEventType.activityPaused;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late StatsRepository repo;
  final now = DateTime(2026, 12, 3, 20);

  setUp(() async {
    db = AppDatabase(NativeDatabase.memory());
    repo = StatsRepository(db);
    await db.upsertApps({
      'launcher': const AppInfo(label: 'Launcher', isLauncher: true),
      'a': const AppInfo(label: 'A'),
      'b': const AppInfo(label: 'B'),
    });
    await db.insertEvents([
      // Mo 30.11.: A 60 min
      ev('a', resumed, DateTime(2026, 11, 30, 10)),
      ev('a', paused, DateTime(2026, 11, 30, 11)),
      // Di 1.12.: A 30 min, B 10 min, Launcher 5 min
      ev('a', resumed, DateTime(2026, 12, 1, 9, 50)),
      ev('a', paused, DateTime(2026, 12, 1, 10, 20)),
      ev('b', resumed, DateTime(2026, 12, 1, 10, 20)),
      ev('b', paused, DateTime(2026, 12, 1, 10, 30)),
      ev('launcher', resumed, DateTime(2026, 12, 1, 10, 30)),
      ev('launcher', paused, DateTime(2026, 12, 1, 10, 35)),
      // Do 3.12.: B 20 min
      ev('b', resumed, DateTime(2026, 12, 3, 8)),
      ev('b', paused, DateTime(2026, 12, 3, 8, 20)),
    ]);
    await DailyAggregator(db).update(now: now);
  });

  tearDown(() => db.close());

  test('Woche: Tage, Summen pro App, Durchschnitt', () async {
    final data = await repo.load(Period.containing(PeriodKind.week, now));
    expect(data.days, hasLength(7));
    expect(data.daysWithData, 4, reason: '30.11. bis 3.12. sind berechnet');
    expect(data.appTime, const Duration(minutes: 120));
    final a = data.apps.firstWhere((x) => x.package == 'a');
    expect(a.active, const Duration(minutes: 90));
    expect(a.launches, 2);
    expect(data.apps.first.package, 'a', reason: 'nach aktiver Zeit sortiert');
    expect(data.hourly, isNull);
  });

  test('Tag: Stundenwerte und Sitzungen ohne Startbildschirm', () async {
    final data = await repo.load(Period.containing(PeriodKind.day, DateTime(2026, 12, 1)));
    expect(data.appTime, const Duration(minutes: 40));
    expect(data.hourly![9], const Duration(minutes: 10));
    expect(data.hourly![10], const Duration(minutes: 30));
    expect(data.sessions!.map((s) => s.package).toSet(), {'a', 'b'});
    // Vergleich: Ø der 7 Tage davor = nur 30.11. mit 60 min
    expect(data.compareAvgPerDay, const Duration(minutes: 60));
    expect(data.change, closeTo(40 / 60 - 1, 1e-9));
  });

  test('Zeitraum ohne Daten', () async {
    final data = await repo.load(Period.containing(PeriodKind.month, DateTime(2026, 10, 5)));
    expect(data.isEmpty, isTrue);
    expect(data.apps, isEmpty);
    expect(data.change, isNull);
  });

  test('App pro Tag', () async {
    final days = await repo.appPerDay('b', Period.containing(PeriodKind.week, now));
    expect(days.map((d) => d.active.inMinutes), [0, 10, 0, 20, 0, 0, 0]);
  });
}
