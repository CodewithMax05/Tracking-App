import 'dart:convert';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/data/database.dart';
import 'package:tracking_app/data/harvester.dart';
import 'package:tracking_app/data/year_review_repository.dart';
import 'package:tracking_app/usage/period.dart';
import 'package:tracking_app/usage/period_stats.dart';
import 'package:tracking_app/usage/year_review.dart';
import 'package:tracking_app/util/categories.dart';
import 'package:usage_collector/usage_collector.dart';

import 'fakes.dart';

DateTime t(int m, int d, int h, [int min = 0]) => DateTime(2026, m, d, h, min);

UsageEvent ev(String pkg, int type, DateTime time) =>
    UsageEvent(package: pkg, className: 'Main', type: type, time: time);

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;

  group('Kategorien', () {
    test('bekannte Apps, Präfixe, Android-Angabe, Regeln, System, eigene Wahl', () {
      expect(resolveCategory('com.whatsapp', null), AppCategory.communication);
      expect(resolveCategory('org.telegram.messenger', null), AppCategory.communication);
      expect(resolveCategory('org.mozilla.firefox', null), AppCategory.browser);
      expect(
        resolveCategory('com.example.x', const AppInfo(label: 'X', category: 0)),
        AppCategory.game,
      );
      expect(resolveCategory('com.example.supergame', null), AppCategory.game);
      expect(
        resolveCategory('com.example.tool', const AppInfo(label: 'T', isSystem: true)),
        AppCategory.system,
      );
      expect(resolveCategory('com.example.tool', const AppInfo(label: 'T')), AppCategory.unknown);
      expect(
        resolveCategory(
          'com.google.android.apps.nexuslauncher',
          const AppInfo(label: 'Pixel', isLauncher: true),
        ),
        AppCategory.launcher,
      );
      expect(
        resolveCategory('com.whatsapp', null, userChoice: AppCategory.social),
        AppCategory.social,
      );
    });

    test('unbekannte Apps: Rolle laut System und App-Name als Rückfall', () {
      // z. B. ein Musik-Player, der nicht in der Liste steht
      expect(
        resolveCategory('com.example.player', const AppInfo(label: 'Player', hint: 'audio')),
        AppCategory.audio,
      );
      expect(
        resolveCategory('com.example.x', const AppInfo(label: 'X', hint: 'game')),
        AppCategory.game,
      );
      // Angabe des Entwicklers hat Vorrang vor der Rolle
      expect(
        resolveCategory('com.example.x', const AppInfo(label: 'X', category: 2, hint: 'audio')),
        AppCategory.video,
      );
      expect(
        resolveCategory('com.example.abc', const AppInfo(label: 'Wetter Pro')),
        AppCategory.tools,
      );
      expect(
        resolveCategory('com.example.abc', const AppInfo(label: 'Sparkasse Bank')),
        AppCategory.finance,
      );
      // "tv" nur als eigenes Wort
      expect(
        resolveCategory('com.example.abc', const AppInfo(label: 'Activity')),
        AppCategory.unknown,
      );
      expect(
        resolveCategory('com.example.abc', const AppInfo(label: 'Joyn TV')),
        AppCategory.video,
      );
    });

    test('bekannte App schlägt falsche Android-Angabe', () {
      expect(
        resolveCategory('com.android.chrome', const AppInfo(label: 'Chrome', category: 7)),
        AppCategory.browser,
      );
    });
  });

  group('Jahr', () {
    test('Zeitraum Jahr', () {
      final y = Period.containing(PeriodKind.year, DateTime(2026, 7, 4));
      expect(y.start, DateTime(2026));
      expect(y.end, DateTime(2027));
      expect(y.days, hasLength(365));
      expect(y.shift(-1).start, DateTime(2025));
      expect(y.title(DateTime(2026, 12, 1)), 'Dieses Jahr');
      expect(y.shift(-1).title(DateTime(2026, 12, 1)), 'Letztes Jahr');
      expect(y.shift(-3).title(DateTime(2026, 12, 1)), '2023');
    });

    test('Monatssummen', () {
      final m = monthlySums([
        (DateTime(2026, 1, 3), const Duration(hours: 1)),
        (DateTime(2026, 1, 9), const Duration(hours: 2)),
        (DateTime(2026, 12, 31), const Duration(minutes: 5)),
      ]);
      expect(m[0], const Duration(hours: 3));
      expect(m[11], const Duration(minutes: 5));
      expect(m[5], Duration.zero);
    });
  });

  group('Rückblick-Logik', () {
    test('Nutzungstyp nach Tageszeit', () {
      List<Duration> at(List<int> hours) => [
        for (var h = 0; h < 24; h++) hours.contains(h) ? const Duration(hours: 1) : Duration.zero,
      ];
      expect(usageTypeFor(at([23, 0, 1])).name, 'Nachteule');
      expect(usageTypeFor(at([6, 7])).name, 'Frühaufsteher');
      expect(usageTypeFor(at([12, 13, 14])).name, 'Tagaktiv');
      expect(usageTypeFor(at([19, 20])).name, 'Feierabend-Profi');
    });

    test('Wochentags-Durchschnitt ignoriert Tage ohne Nutzung', () {
      final w = weekdayAverages([
        (DateTime(2026, 11, 30), const Duration(hours: 2)), // Mo
        (DateTime(2026, 12, 7), const Duration(hours: 4)), // Mo
        (DateTime(2026, 12, 8), Duration.zero), // Di
      ]);
      expect(w[0], const Duration(hours: 3));
      expect(w[1], Duration.zero);
      expect(indexOfMax(w), 0);
    });
  });

  test('Jahresrückblick aus der Datenbank', () async {
    final db = AppDatabase(NativeDatabase.memory());
    final android = FakeCollector();
    android.events.addAll([
      ev('com.whatsapp', UsageEventType.activityResumed, t(12, 1, 20)),
      ev('com.whatsapp', UsageEventType.activityPaused, t(12, 1, 22)),
      ev('com.android.chrome', UsageEventType.activityResumed, t(12, 2, 9)),
      ev('com.android.chrome', UsageEventType.activityPaused, t(12, 2, 9, 30)),
      ev('android', UsageEventType.keyguardHidden, t(12, 2, 9)),
    ]);
    android.mediaBuffer.addAll([
      for (var i = 0; i < 4; i++)
        ev('com.whatsapp', UsageEventType.notificationPosted, t(12, 1, 10, i)),
    ]);
    await Harvester(db, android, now: () => t(12, 2, 12)).run(source: 'App');

    final r = await YearReviewRepository(db).load(2026);
    expect(r.total, const Duration(hours: 2, minutes: 30));
    expect(r.topApps.first, ('com.whatsapp', const Duration(hours: 2)));
    expect(r.categories.first.$1, AppCategory.communication);
    expect(r.bestDay!.$1, DateTime(2026, 12, 1));
    expect(r.bestMonth, 11);
    expect(r.peakHour, 20);
    expect(r.type.name, 'Feierabend-Profi');
    expect(r.notifications, 4);
    expect(r.topNotifier, ('com.whatsapp', 4));
    expect(r.unlocks, 1);
    expect(r.distinctApps, 2);
    expect(r.longestSession!.$2, const Duration(hours: 2));

    final empty = await YearReviewRepository(db).load(2025);
    expect(empty.isEmpty, isTrue);

    // Dauerhaft speichern: JSON hin und zurück ergibt denselben Rückblick
    final copy = YearReview.fromJson(
      jsonDecode(jsonEncode(r.toJson(savedAt: t(12, 2, 12)))) as Map<String, Object?>,
    );
    expect(copy.total, r.total);
    expect(copy.topApps, r.topApps);
    expect(copy.categories, r.categories);
    expect(copy.bestDay, r.bestDay);
    expect(copy.firstDay, r.firstDay);
    expect(copy.hourly, r.hourly);
    expect(copy.months, r.months);
    expect(copy.weekdays, r.weekdays);
    expect(copy.longestSession, r.longestSession);
    expect(copy.topNotifier, r.topNotifier);
    expect(copy.type.name, r.type.name);
    expect(copy.labels['com.whatsapp'], 'Label com.whatsapp');
    expect(copy.savedAt, t(12, 2, 12));

    // Ab 1. Dezember verfügbar, im Dezember einmal Bescheid geben
    expect(reviewAvailableFrom(2026), DateTime(2026, 12));
    await yearReviewTasks(db, android, t(12, 2, 13));
    expect(android.notifications.last.$2, contains('Jahresrückblick 2026 ist da'));
    expect(android.notifications.last.$1, isNot(0));
    final count = android.notifications.length;
    await yearReviewTasks(db, android, t(12, 2, 14));
    expect(android.notifications, hasLength(count), reason: 'nur einmal');
    expect(await db.getMeta(yearReviewKey(2026)), isNull, reason: 'Dezember: noch live');

    // Neujahr: Rückblick 2026 wird dauerhaft gespeichert
    final newYear = DateTime(2027, 1, 1, 0, 30);
    await yearReviewTasks(db, android, newYear);
    expect(android.notifications.last.$2, contains('2026 ist komplett'));
    // Spätere Änderungen an den Daten ändern den gespeicherten Rückblick nicht
    await db.customStatement('DELETE FROM daily_stats');
    await db.customStatement('DELETE FROM sessions');
    final saved = await YearReviewRepository(db).load(2026);
    expect(saved.total, r.total);
    expect(saved.topApps, r.topApps);
    expect(saved.savedAt, newYear);
    await yearReviewTasks(db, android, DateTime(2027, 1, 2));
    expect(android.notifications, hasLength(count + 1), reason: 'nur einmal speichern');
    // Jahr ohne Daten: nichts speichern, keine Benachrichtigung
    expect(await YearReviewRepository(db).saveYear(2025, newYear), isNull);
    await db.close();
  });
}
