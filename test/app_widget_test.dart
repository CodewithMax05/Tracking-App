import 'dart:convert';

import 'package:drift/drift.dart' show LazyDatabase, driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:tracking_app/app_state.dart';
import 'package:tracking_app/data/database.dart';
import 'package:tracking_app/main.dart';
import 'package:tracking_app/security/app_lock.dart';
import 'package:tracking_app/screens/achievements_screen.dart';
import 'package:tracking_app/screens/dashboard_screen.dart' show groupSmallCategories;
import 'package:tracking_app/screens/privacy_screen.dart';
import 'package:tracking_app/screens/shop_screen.dart';
import 'package:tracking_app/screens/year_review_screen.dart' show reviewClock;
import 'package:tracking_app/ui/coach_tour.dart';
import 'package:tracking_app/version.dart';
import 'package:tracking_app/usage/period.dart';
import 'package:tracking_app/usage/year_review.dart';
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
    AppLock? lock,
    Map<String, String> meta = const {},
  }) async {
    tester.view.physicalSize = landscape ? const Size(2400, 1080) : const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    // Feste Uhr für den Jahresrückblick: ohne Dezember-Karte oben, sonst
    // hingen die Tests vom Monat ab
    reviewClock = () => DateTime(DateTime.now().year, 6, 15);
    if (!onboarding) {
      await tester.runAsync(() async {
        await db.setMeta('onboardingDone', '1');
        await db.setMeta('tourDone', '1');
        for (final e in meta.entries) {
          await db.setMeta(e.key, e.value);
        }
      });
    }
    final state = AppState(db, collector: android, system: system ?? FakeSystem(), lock: lock);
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
    // Im Dezember steht der Rückblick auch in der Tagesansicht ganz oben
    await tester.tap(find.text('Tag'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Jahresrückblick $year'), findsOneWidget);
    expect(find.text('Stand heute. Wächst bis Silvester mit.'), findsOneWidget);
    reviewClock = () => DateTime(year, 6, 15);
    await tester.tap(find.byTooltip('Aktualisieren'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Jahresrückblick $year'), findsNothing, reason: 'nur Dezember/Januar');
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

  testWidgets('Fertiger Rückblick vom Vorjahr: Markierung bis zum Ansehen', (tester) async {
    final last = DateTime.now().year - 1;
    final saved = YearReview(
      year: last,
      daysWithData: 1,
      total: const Duration(hours: 2),
      topApps: const [('com.example.chat', Duration(hours: 2))],
    ).toJson(savedAt: DateTime(last + 1, 1, 1));
    final state = await start(tester, meta: {'yearReview:$last': jsonEncode(saved)});
    expect(state.newReviewYear, last);
    Iterable<Badge> visibleBadges() =>
        tester.widgetList<Badge>(find.byType(Badge)).where((b) => b.isLabelVisible);
    // Punkte an "Übersicht" (Leiste) und "Jahr" (Auswahl)
    expect(visibleBadges().length, greaterThanOrEqualTo(2));

    // Altes Jahr öffnen: Karte mit "NEU", Antippen zeigt den gespeicherten Stand
    await tester.tap(find.text('Jahr'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    await tester.runAsync(
      () => state.jumpTo(Period.containing(PeriodKind.year, DateTime(last, 6))),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('NEU'), findsOneWidget);
    await tester.tap(find.text('Jahresrückblick $last'));
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Dein Jahr auf dem Bildschirm'), findsOneWidget);
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    expect(state.newReviewYear, isNull, reason: 'angesehen');
    await tester.tap(find.byTooltip('Schließen'));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('NEU'), findsNothing);
    // Übrig bleibt höchstens der Punkt an "Erfolge" (etwas zum Abholen)
    expect(visibleBadges().length, state.hasClaimable ? 1 : 0);
    expect(tester.takeException(), isNull);
  });

  test('Kategorien: kleine (< 1 %) werden zu "Weitere" zusammengefasst', () {
    MapEntry<int, Duration> e(int cat, int min) => MapEntry(cat, Duration(minutes: min));
    // 95 %, 3 %, dazu drei Kategorien unter 1 %
    var (shown, rest) = groupSmallCategories([e(1, 950), e(2, 30), e(3, 8), e(4, 7), e(5, 5)]);
    expect(shown.map((x) => x.key), [1, 2]);
    expect(rest.map((x) => x.key), [3, 4, 5]);
    // Nur eine kleine: bleibt einzeln
    (shown, rest) = groupSmallCategories([e(1, 990), e(2, 5)]);
    expect(shown.map((x) => x.key), [1, 2]);
    expect(rest, isEmpty);
    // Höchstens 5 einzeln, auch wenn mehr über 1 % liegen
    (shown, rest) = groupSmallCategories([for (var i = 0; i < 8; i++) e(i, 100)]);
    expect(shown, hasLength(5));
    expect(rest, hasLength(3));
  });

  testWidgets('Einstellungen: Entwickler-Optionen erst nach 7× Tippen', (tester) async {
    await start(tester);
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Hintergrund-Sammlung testen', skipOffstage: false), findsNothing);
    expect(find.text('Rohdaten ansehen', skipOffstage: false), findsNothing);
    final version = find.text('Version $appVersion', skipOffstage: false);
    expect(version, findsOneWidget);
    await tester.ensureVisible(version);
    await tester.pump();
    for (var i = 0; i < 7; i++) {
      await tester.tap(version);
      await tester.pump();
    }
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Hintergrund-Sammlung testen', skipOffstage: false), findsOneWidget);
    expect(find.text('Rohdaten ansehen', skipOffstage: false), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Limit-Sperre: einschalten mit PIN, lockern und ausschalten nur mit PIN', (tester) async {
    await tester.runAsync(() => db.setLimit('com.example.chat', 30));
    android.overlay = false; // Freigabe fehlt noch
    final system = FakeSystem();
    final state = await start(tester, system: system);
    await tester.tap(find.byIcon(Icons.insights_outlined));
    await tester.pump(const Duration(seconds: 1));
    final label = find.text('Apps sperren, wenn das Limit erreicht ist', skipOffstage: false);
    await tester.ensureVisible(label);
    await tester.pump();
    expect(find.text('Sonst gibt es nur eine Benachrichtigung'), findsOneWidget);

    Future<void> enterPin(String pin) async {
      await tester.enterText(find.byType(TextField), pin);
      await tester.tap(find.text('OK'));
      await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
      await tester.pump();
      await tester.pump(const Duration(milliseconds: 500));
    }

    // Einschalten: Erklärung, PIN zweimal, dann Weg zur Overlay-Freigabe
    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await tester.ensureVisible(find.text('Einrichten'));
    await tester.pump();
    await tester.tap(find.text('Einrichten'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Sperr-PIN festlegen'), findsOneWidget);
    await enterPin('1234');
    expect(find.text('PIN wiederholen'), findsOneWidget);
    await enterPin('1234');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(seconds: 1));
    expect(android.blockPin, '1234');
    expect(android.blockEnabled, isTrue);
    expect(android.blockLimits, {'com.example.chat': 30}, reason: 'Gesamtlimit sperrt nicht');
    expect(system.guided, contains('overlay'));
    expect(find.text('Freigabe „Über anderen Apps einblenden“ fehlt'), findsOneWidget);

    // Strenger geht ohne PIN, lockern/entfernen nur mit PIN
    expect(state.limitChangeNeedsPin('com.example.chat', 20), isFalse);
    expect(state.limitChangeNeedsPin('com.example.chat', 45), isTrue);
    expect(state.limitChangeNeedsPin('com.example.chat', null), isTrue);
    expect(state.limitChangeNeedsPin('*', null), isFalse);
    expect(state.limitChangeNeedsPin('com.example.neu', 10), isFalse);

    // PIN ändern mit zufälliger PIN: bleibt verborgen, kein Wiederholen nötig
    await tester.ensureVisible(find.text('PIN ändern'));
    await tester.pump();
    await tester.tap(find.text('PIN ändern'));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await enterPin('1234');
    await tester.tap(find.text('Zufällige PIN erzeugen'));
    await tester.pump();
    final field = tester.widget<TextField>(find.byType(TextField));
    expect(field.obscureText, isTrue, reason: 'erzeugte PIN bleibt verborgen');
    final generated = field.controller!.text;
    expect(generated, matches(RegExp(r'^\d{6}$')));
    await tester.tap(find.byTooltip('PIN anzeigen'));
    await tester.pump();
    expect(tester.widget<TextField>(find.byType(TextField)).obscureText, isFalse);
    await tester.tap(find.text('OK'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('PIN wiederholen'), findsNothing);
    expect(android.blockPin, generated);
    android.blockPin = '1234'; // für den Rest des Tests wieder bekannt

    // Ausschalten: falsche PIN hält die Sperre an, richtige schaltet aus
    await tester.ensureVisible(find.byType(Switch));
    await tester.pump();
    await tester.tap(find.byType(Switch));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    await enterPin('0000');
    expect(find.text('Falsche PIN'), findsOneWidget);
    expect(android.blockEnabled, isTrue);
    await enterPin('1234');
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(seconds: 1));
    expect(android.blockEnabled, isFalse);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Cookie-Zähler: Menü mit Erklärung und Shop', (tester) async {
    await start(tester);
    await tester.tap(find.byIcon(Icons.emoji_events_outlined));
    await tester.pump(const Duration(seconds: 1));
    await tester.tap(find.byIcon(Icons.expand_more_rounded));
    await tester.pump();
    await tester.pump(const Duration(milliseconds: 500));
    expect(find.text('Was sind Cookies?'), findsOneWidget);
    expect(find.textContaining('Shop'), findsWidgets);
    await tester.tap(find.text('Was sind Cookies?'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('So bekommst du Cookies'), findsOneWidget);
    expect(find.text('Jede volle Stunde App-Zeit'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('Datenbank lässt sich nicht öffnen: Fehlerseite statt Hängen', (tester) async {
    tester.view.physicalSize = const Size(1080, 2400);
    tester.view.devicePixelRatio = 2.75;
    addTearDown(tester.view.reset);
    final broken = AppDatabase(
      LazyDatabase(() async => throw StateError('duplicate column name: ref')),
    );
    final state = AppState(broken, collector: android, system: FakeSystem());
    await tester.pumpWidget(TrackingApp(state: state));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump(const Duration(seconds: 1));
    expect(state.startupError, contains('duplicate column'));
    expect(find.text('Deine Daten lassen sich gerade nicht öffnen'), findsOneWidget);
    expect(find.textContaining('duplicate column'), findsOneWidget);
    expect(find.text('Erneut versuchen'), findsOneWidget);
    expect(tester.takeException(), isNull);
  });

  testWidgets('App-Sperre: offene Unterseiten verschwinden beim erneuten Sperren', (tester) async {
    final lock = _FakeLock();
    final state = await start(tester, lock: lock, meta: {'appLock': '1'});
    await tester.pump(const Duration(seconds: 1));
    expect(state.locked, isFalse, reason: 'Fake-Entsperren klappt');
    // Unterseite öffnen: Datenschutz
    await tester.tap(find.byIcon(Icons.settings_outlined));
    await tester.pump(const Duration(seconds: 1));
    await tester.ensureVisible(find.text('Datenschutz', skipOffstage: false));
    await tester.pump();
    await tester.tap(find.text('Datenschutz'));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(PrivacyScreen), findsOneWidget);

    // In den Hintergrund, Sperrzeit abgelaufen, Entsperren schlägt fehl
    state.lockDelay = Duration.zero;
    lock.ok = false;
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    await tester.pump();
    tester.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    await tester.pump();
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 200)));
    await tester.pump(const Duration(seconds: 1));
    expect(state.locked, isTrue);
    expect(find.byType(PrivacyScreen), findsNothing, reason: 'nichts über der Sperre');
    expect(find.text('Entsperren'), findsOneWidget);

    // Fremde App startet mit unsinnigem Ziel: wird ignoriert
    expect(tester.takeException(), isNull);
  });

  testWidgets('Quermodus: Navigation links, Karten in zwei Spalten', (tester) async {
    final state = await start(tester, landscape: true);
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

    // Rundgang aus den Einstellungen: auch quer ohne Überlauf, jede Stelle
    // wird gefunden und hervorgehoben
    state.replayTour();
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Kurzer Rundgang'), findsOneWidget);
    for (var i = 0; i < appTourSteps.length - 1; i++) {
      await tester.tap(find.text('Weiter'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      final step = appTourSteps[i + 1];
      if (step.target != null) {
        expect(step.target!.currentContext, isNotNull, reason: step.title);
      }
    }
    // Zurück und Abbrechen
    await tester.tap(
      find.descendant(of: find.byType(CoachTour), matching: find.byTooltip('Zurück')),
    );
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(
      find.descendant(of: find.byType(CoachTour), matching: find.text('Einstellungen')),
      findsOneWidget,
    );
    await tester.tap(find.byTooltip('Rundgang beenden'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 100)));
    await tester.pump(const Duration(seconds: 1));
    expect(find.byType(CoachTour), findsNothing);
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
    // Rundgang mit Lichtkegel: führt durch alle Tabs bis "Alles bereit!"
    expect(find.text('Kurzer Rundgang'), findsOneWidget);
    const expected = [
      'Zeitraum wählen',
      'Deine Übersicht',
      'Alle Apps',
      'Auswertung',
      'Level und XP',
      'Cookies 🍪',
      'Shop',
      'Einstellungen',
      'Alles bereit!',
    ];
    for (final title in expected) {
      await tester.tap(find.text('Weiter'));
      await tester.pump();
      await tester.pump(const Duration(seconds: 1));
      expect(tester.takeException(), isNull);
      expect(
        find.descendant(of: find.byType(CoachTour), matching: find.text(title)),
        findsOneWidget,
        reason: title,
      );
    }
    await tester.tap(find.text('Los geht’s'));
    await tester.runAsync(() => Future<void>.delayed(const Duration(milliseconds: 300)));
    await tester.pump();
    await tester.pump(const Duration(seconds: 1));
    expect(find.text('Heute'), findsWidgets);
    expect(await tester.runAsync(() => db.getMeta('onboardingDone')), '1');
    expect(await tester.runAsync(() => db.getMeta('tourDone')), '1');
    expect(tester.takeException(), isNull);
  });
}

/// App-Sperre ohne echten System-Dialog.
class _FakeLock extends AppLock {
  bool ok = true;

  @override
  Future<bool> isSupported() async => true;

  @override
  Future<bool> authenticate(String reason) async => ok;
}
