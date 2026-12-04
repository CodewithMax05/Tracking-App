import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:tracking_app/data/database.dart';

/// Updates von älteren Versionen: Der Datenbank-Umbau muss von jedem alten
/// Stand aus klappen, auch wenn ein früherer Versuch mittendrin abgebrochen
/// ist (drift führt die Schritte ohne gemeinsame Transaktion aus).
///
/// Vorgehen: heutige Datenbank mit Daten anlegen, per SQL auf einen alten
/// Stand zurückbauen, Versionsnummer zurücksetzen und neu öffnen.
void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory dir;
  late File file;

  setUp(() async {
    dir = await Directory.systemTemp.createTemp('migration_test');
    file = File('${dir.path}/tracking.sqlite');
  });

  tearDown(() => dir.delete(recursive: true));

  Future<void> createOld(int version, List<String> downgrade) async {
    final db = AppDatabase(NativeDatabase(file));
    await db.setMeta('onboardingDone', '1');
    await db.customStatement(
      'INSERT INTO daily_stats (day_key, screen_on_ms, app_time_ms, unlocks, computed_at) '
      'VALUES (20261201, 1000, 3600000, 2, 0)',
    );
    for (final sql in downgrade) {
      await db.customStatement(sql);
    }
    await db.customStatement('PRAGMA user_version = $version');
    await db.close();
  }

  Future<Set<String>> columns(AppDatabase db, String table) async => {
    for (final r in await db.customSelect('PRAGMA table_info($table)').get())
      r.read<String>('name'),
  };

  Future<void> expectCurrent() async {
    // Zweimal öffnen: Der zweite Start darf nicht noch einmal umbauen wollen
    for (var run = 0; run < 2; run++) {
      final db = AppDatabase(NativeDatabase(file));
      expect(await db.getMeta('onboardingDone'), '1', reason: 'Einrichtung bleibt erhalten');
      final day = await db.dailyStat(20261201);
      expect(day?.appTimeMs, 3600000, reason: 'Nutzungsdaten bleiben erhalten');
      expect(
        await columns(db, 'daily_stats'),
        containsAll(['background_ms', 'golden_ms', 'hourly_sec', 'scroll_marathons']),
      );
      expect(
        await columns(db, 'daily_app_stats'),
        containsAll(['media_plays', 'reaction_ms', 'reactions', 'scroll_marathons']),
      );
      expect(await columns(db, 'cookie_ledger'), contains('ref'));
      expect(await columns(db, 'achievements'), contains('claimed_at'));
      final index = await db
          .customSelect("SELECT name FROM sqlite_master WHERE name = 'cookie_ledger_ref'")
          .get();
      expect(index, hasLength(1));
      final version = await db.customSelect('PRAGMA user_version').getSingle();
      expect(version.data.values.single, db.schemaVersion);
      // Schreiben klappt (vorher scheiterte hier "Los geht's")
      await db.setMeta('tourDone', '1');
      await db.addCookiesOnce('test:x', 5, 'Test', DateTime(2026, 12, 3));
      await db.close();
    }
  }

  const extrasOf10 = [
    'ALTER TABLE daily_stats DROP COLUMN longest_session_ms',
    'ALTER TABLE daily_stats DROP COLUMN night_ms',
    'ALTER TABLE daily_stats DROP COLUMN early_ms',
    'ALTER TABLE daily_stats DROP COLUMN golden_ms',
  ];
  const hourlyOf11 = ['ALTER TABLE daily_stats DROP COLUMN hourly_sec'];
  const extrasOf12 = [
    'ALTER TABLE daily_app_stats DROP COLUMN media_plays',
    'ALTER TABLE daily_app_stats DROP COLUMN reaction_ms',
    'ALTER TABLE daily_app_stats DROP COLUMN reactions',
    'ALTER TABLE daily_app_stats DROP COLUMN scroll_marathons',
    'ALTER TABLE daily_stats DROP COLUMN scroll_marathons',
    'ALTER TABLE daily_stats DROP COLUMN longest_scroll_ms',
    'ALTER TABLE daily_stats DROP COLUMN longest_scroll_pkg',
  ];

  test('Update von Schema 8 (Stand vor Cookies und Shop)', () async {
    await createOld(8, [
      ...extrasOf12,
      ...hourlyOf11,
      ...extrasOf10,
      'DROP INDEX cookie_ledger_ref',
      'DROP TABLE cookie_ledger',
      'DROP TABLE purchases',
      'ALTER TABLE achievements DROP COLUMN claimed_at',
    ]);
    await expectCurrent();
  });

  test('Halb abgebrochener Umbau von 8 (Fehler beim Freund am 03.12.)', () async {
    // Schritt 9 lief durch (Tabellen mit Spalte ref angelegt), Schritt 10
    // brach bei "ref noch einmal anlegen" ab; Version blieb 8
    await createOld(8, [
      ...extrasOf12,
      ...hourlyOf11,
      ...extrasOf10,
      'DROP INDEX cookie_ledger_ref',
    ]);
    await expectCurrent();
  });

  test('Update von Schema 10', () async {
    await createOld(10, [...extrasOf12, ...hourlyOf11]);
    await expectCurrent();
  });

  test('Update von Schema 11 (Wiedergaben, Reaktionszeit, Scroll-Marathons)', () async {
    await createOld(11, extrasOf12);
    await expectCurrent();
  });

  test('Uralt-Version 1: jeder Schritt verträgt schon vorhandene Spalten', () async {
    await createOld(1, const []);
    await expectCurrent();
  });
}
