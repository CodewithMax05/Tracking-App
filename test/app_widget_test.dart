import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tracking_app/app_state.dart';
import 'package:tracking_app/data/database.dart';
import 'package:tracking_app/main.dart';
import 'package:tracking_app/screens/achievements_screen.dart';
import 'package:tracking_app/screens/shop_screen.dart';
import 'package:tracking_app/screens/year_review_screen.dart' show reviewClock;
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
    android.network.add(
      const NetworkUsage(
        package: 'com.example.music',
        network: 'wifi',
        fgRx: 2000000,
        bgRx: 5000000,
      ),
    );
  });

  tearDown(() => db.close());

  Future<AppState> start(
    WidgetTester tester, {
    bool landscape = false,
    bool onboarding = false,
    FakeSystem? system,
    Map<String, String> meta = const {},
  }) async {
    tester.view.physicalSize = landscape ? const Size(2400, 1080) : const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    if (!onboarding) {
      await tester.runAsync(() async {
        await db.setMeta('onboardingDone', '1');
        await db.setMeta('tourDone', '1');
        for (final e in meta.entries) {
          await db.setMeta(e.key, e.value);
        }
      });
    }
    final state = AppState(db, collector: android, system: system ?? FakeSystem());
    await tester.pumpWidget(TrackingApp(state: state));
    // Datenbankzugriffe laufen echt asynchron
    await tester.runAsync(() async {
      for (var i = 0; i < 500 && !onboarding && (state.data == null || state.loading); i++) {
        await Future<void>.delayed(const Duration(milliseconds: 10));
      }
      expect(state.error, isNull);
      if (!onboarding) {
        expect(state.data, isNotNull, reason: 'Daten nicht geladen (perm=${state.hasPermission})');
      } else {
        await Future<void>.delayed(const Duration(milliseconds: 300));
      }
    });
    await tester.pump(const Duration(seconds: 1));
    return state;
  }

  testWidgets('Level-Feier mit Klang, Erfolge-Seite und Shop', (tester) async {
    final system = FakeSystem();
    // So tun, als wäre seit dem letzten Öffnen ein Level dazugekommen
    final state = await start(
      tester,
      system: system,
      meta: {'levelCredited': '0', 'levelSeen': '0'},
    );
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('LEVEL UP!'), findsOneWidget);
    expect(find.text('Level ${state.level} erreicht!'), findsOneWidget);
    expect(system.sounds, contains('levelup'));
    await tester.pump(const Duration(seconds: 3));
    await tester.tap(find.text('Weiter'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('LEVEL UP!'), findsNothing);
    expect(state.pendingLevelUp, isNull);
    expect(await tester.runAsync(() => db.getMeta('levelSeen')), '${state.level}');
    expect(state.rewards.balance, greaterThan(0), reason: 'Level-Cookies gutgeschrieben');

    // Erfolge-Seite: Kontostand und gesperrter Shop
    await tester.tap(find.byIcon(Icons.emoji_events_outlined));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('🍪 ${state.rewards.balance}'), findsOneWidget);
    expect(find.text('Tagesaufgaben'), findsOneWidget);
    await tester.scrollUntilVisible(
      find.textContaining('Öffnet ab Level 5'),
      300,
      scrollable: find
          .descendant(of: find.byType(AchievementsScreen), matching: find.byType(Scrollable))
          .first,
    );
    expect(find.textContaining('Öffnet ab Level 5'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Shop direkt öffnen (wäre erst ab Level 5 erreichbar)
    tester
        .state<NavigatorState>(find.byType(Navigator).first)
        .push(MaterialPageRoute<void>(builder: (_) => ShopScreen(state: state)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Farbthemen'), findsOneWidget);
    expect(find.text('Aktiv'), findsWidgets, reason: 'Standard-Thema ist angelegt');
    await tester.tap(find.text('Sunset').first);
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.textContaining('ab Level 5'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Übersicht, Woche, Monat, Apps und Mehr werden angezeigt', (tester) async {
    await start(tester);
    expect(find.text('Heute'), findsWidgets);
    expect(find.text('Über den Tag'), findsOneWidget);
    expect(find.text('Heute'), findsWidgets);
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -800));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Meistgenutzt'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, -1500));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Datenvolumen'), findsOneWidget);
    expect(find.text('Medien & Benachrichtigungen erkennen'), findsOneWidget);
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, 1500));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Label com.example.chat'), findsWidgets);
    await tester.drag(find.byType(CustomScrollView).first, const Offset(0, 2000));
    await tester.pump(const Duration(seconds: 1));

    // Zeitleiste: früheren Tag antippen, dann "Aktuell" zurück
    expect(find.text('Aktuell'), findsNothing);
    final yesterday = DateTime.now().subtract(const Duration(days: 1));
    await tester.tap(find.text('${yesterday.day}.${yesterday.month}.').first);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    // Erst ein Bild, damit Animationen (Einblenden von "Aktuell") starten
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Gestern'), findsOneWidget);
    await tester.tap(find.text('Aktuell'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Heute'), findsWidgets);
    expect(tester.takeException(), isNull);

    // Kalender: Monat wählen
    await tester.tap(find.text('Monat'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byTooltip('Im Kalender wählen'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Monat wählen'), findsOneWidget);
    await tester.tap(find.text('Jan'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final now = DateTime.now();
    expect(find.text(now.month == 1 ? 'Dieser Monat' : 'Januar ${now.year}'), findsWidgets);
    expect(tester.takeException(), isNull);

    for (final k in ['Woche', 'Monat', 'Jahr']) {
      await tester.tap(find.text(k));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    }

    // Zurück auf heute (der Kalender hatte Januar gewählt)
    await tester.tap(find.text('Tag'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    if (find.text('Aktuell').evaluate().isNotEmpty) {
      await tester.tap(find.text('Aktuell'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text('Heute'), findsWidgets);

    await tester.tap(find.byIcon(Icons.apps_outlined));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Öffnungen'), findsOneWidget);

    // App-Details öffnen (Hero-Animation des Icons) und zurück
    await tester.tap(find.text('Label com.example.chat').hitTestable().first);
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Aktiv genutzt'), findsOneWidget);
    expect(tester.takeException(), isNull);
    // Deutsche Oberfläche: der Zurück-Knopf heißt "Zurück", nicht "Back"
    await tester.tap(find.byType(BackButton));
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.byIcon(Icons.insights_outlined));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Deine Muster'), findsOneWidget);
    expect(find.text('Vorwochenvergleich'), findsOneWidget);
    expect(tester.takeException(), isNull);

    // Jahresansicht: Rückblick erst ab 1.12., dann öffnen und durchtippen
    await tester.tap(find.byIcon(Icons.space_dashboard_outlined));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.text('Jahr'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    final year = DateTime.now().year;
    reviewClock = () => DateTime(year, 11, 2);
    await tester.tap(find.byTooltip('Aktualisieren'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.textContaining('noch 29 Tage'), findsOneWidget);
    reviewClock = () => DateTime(year, 12, 2);
    await tester.tap(find.byTooltip('Aktualisieren'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.textContaining('Jahresrückblick'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Dein Jahr auf dem Bildschirm'), findsOneWidget);
    expect(find.textContaining('Stand: 2. Dezember'), findsOneWidget);
    for (var i = 0; i < 14; i++) {
      await tester.tapAt(const Offset(350, 400));
      // Erstes pump startet die Blätter-Animation, das zweite lässt sie laufen
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 600));
      expect(tester.takeException(), isNull);
    }
    expect(find.text('Danke fürs Mitzählen!'), findsOneWidget);
    await tester.tap(find.byTooltip('Schließen'));
    await tester.pump(const Duration(seconds: 1));
    reviewClock = DateTime.now;
    await tester.tap(find.byIcon(Icons.insights_outlined));
    await tester.pump(const Duration(seconds: 1));

    await tester.tap(find.byIcon(Icons.emoji_events_outlined));
    await tester.pump(const Duration(seconds: 1));
    // Je nach Uhrzeit stehen oben Abholen-Banner usw., also hinscrollen
    await tester.scrollUntilVisible(
      find.text('Bildschirm-Veteran'),
      300,
      scrollable: find
          .descendant(of: find.byType(AchievementsScreen), matching: find.byType(Scrollable))
          .first,
    );
    expect(find.text('Bildschirm-Veteran'), findsWidgets);
    expect(find.textContaining('Level'), findsWidgets);
    expect(tester.takeException(), isNull);

    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Einstellungen'), findsWidgets);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Quermodus: Navigation links, Karten in zwei Spalten', (tester) async {
    await start(tester, landscape: true);
    // Navigationsleiste steht links, nicht unten
    expect(tester.getCenter(find.byIcon(Icons.apps_outlined)).dx, lessThan(100));
    // "Über den Tag" (links) und "Meistgenutzt" (rechts) nebeneinander
    final chart = tester.getTopLeft(find.text('Über den Tag'));
    final top = tester.getTopLeft(find.text('Meistgenutzt'));
    expect(top.dx, greaterThan(chart.dx + 200));
    expect(tester.takeException(), isNull);

    for (final icon in [
      Icons.apps_outlined,
      Icons.insights_outlined,
      Icons.emoji_events_outlined,
      Icons.settings_outlined,
    ]) {
      await tester.tap(find.byIcon(icon));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
    }
  });

  testWidgets('Einrichtung: Schritte, Überspringen, Abschluss', (tester) async {
    android.mediaAccess = false;
    android.notificationsOn = false;
    await start(tester, onboarding: true);
    expect(find.text('Willkommen bei\nGetAddicted'), findsOneWidget);
    await tester.tap(find.text('Einrichten (1 Minute)'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    // Nutzungszugriff ist im Fake schon erteilt
    expect(find.text('Nutzungszugriff'), findsOneWidget);
    expect(find.text('Erlaubt, super!'), findsOneWidget);
    await tester.tap(find.text('Weiter'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Benachrichtigungen'), findsOneWidget);
    await tester.tap(find.text('Überspringen'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Musik & Benachrichtigungen erkennen'), findsOneWidget);
    await tester.ensureVisible(find.text('Überspringen'));
    await tester.pump();
    await tester.tap(find.text('Überspringen'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Alles bereit!'), findsOneWidget);
    await tester.tap(find.text('Los geht’s'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 500)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    // Rundgang: durchblättern bis "Fertig"
    expect(find.text('Rundgang 1/6'), findsOneWidget);
    for (var i = 0; i < 5; i++) {
      await tester.tap(find.text('Weiter'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
    }
    expect(find.text('Tipp: Widget'), findsOneWidget);
    await tester.tap(find.text('Fertig'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Heute'), findsWidgets);
    expect(await tester.runAsync(() => db.getMeta('onboardingDone')), '1');
    expect(await tester.runAsync(() => db.getMeta('tourDone')), '1');
    expect(tester.takeException(), isNull);
  });
}
