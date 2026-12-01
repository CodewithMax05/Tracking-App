import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tracking_app/app_state.dart';
import 'package:tracking_app/data/database.dart';
import 'package:tracking_app/main.dart';
import 'package:usage_collector/usage_collector.dart';

import 'fakes.dart';

/// Baut die ganze App mit Testdaten auf und prüft, dass alle Bereiche ohne
/// Fehler (z. B. Layout-Überlauf) dargestellt werden.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  late AppDatabase db;
  late FakeCollector android;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    android = FakeCollector();
    // Heute ab Mitternacht, damit die Daten sicher im heutigen Tag liegen
    final now = DateTime.now();
    final t0 = DateTime(now.year, now.month, now.day);
    final step = now.difference(t0) ~/ 10;
    UsageEvent ev(String pkg, int type, int i) =>
        UsageEvent(package: pkg, className: 'Main', type: type, time: t0.add(step * i));
    android.events.addAll([
      ev('com.example.chat', UsageEventType.activityResumed, 1),
      ev('com.example.chat', UsageEventType.activityPaused, 3),
      ev('com.example.music', UsageEventType.activityResumed, 3),
      ev('com.example.music', UsageEventType.foregroundServiceStart, 4),
      ev('com.example.music', UsageEventType.activityPaused, 4),
      ev('com.example.music', UsageEventType.foregroundServiceStop, 6),
      ev('com.example.chat', UsageEventType.activityResumed, 7),
      ev('com.example.chat', UsageEventType.activityPaused, 8),
    ]);
  });

  tearDown(() => db.close());

  Future<void> start(WidgetTester tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final state = AppState(db, collector: android);
    await tester.pumpWidget(TrackingApp(state: state));
    // Datenbankzugriffe laufen echt asynchron
    await tester.runAsync(() async {
      while (state.data == null || state.loading) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
    });
    await tester.pump(const Duration(seconds: 1));
  }

  testWidgets('Übersicht, Woche, Monat, Apps und Mehr werden angezeigt', (tester) async {
    await start(tester);
    expect(find.text('Heute'), findsOneWidget);
    expect(find.text('Über den Tag'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -800));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Meistgenutzt'), findsOneWidget);
    expect(find.text('Label com.example.chat'), findsWidgets);
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, 2000));
    await tester.pump(const Duration(seconds: 1));

    for (final k in ['Woche', 'Monat']) {
      await tester.tap(find.text(k));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    }

    await tester.tap(find.byIcon(Icons.apps_outlined));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Aktiv'), findsOneWidget);

    // App-Details öffnen (Hero-Animation des Icons) und zurück
    await tester.tap(find.text('Label com.example.chat').hitTestable().first);
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Aktiv genutzt'), findsOneWidget);
    expect(tester.takeException(), isNull);
    await tester.pageBack();
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.byIcon(Icons.more_horiz_rounded));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Daten & Diagnose'), findsOneWidget);
  });
}
