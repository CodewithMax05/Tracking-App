import 'package:drift/drift.dart';
import 'package:usage_collector/usage_collector.dart';

part 'database.g.dart';

/// Roh-Events, so wie Android sie liefert. Android löscht sie nach wenigen
/// Tagen, deshalb sichern wir sie hier dauerhaft.
@TableIndex(name: 'raw_events_timestamp', columns: {#timestamp})
class RawEvents extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get packageName => text()();
  // Leerer String statt NULL, damit der UNIQUE-Schlüssel Duplikate erkennt
  TextColumn get className => text().withDefault(const Constant(''))();
  IntColumn get type => integer()();

  /// Millisekunden seit 1970 (UTC)
  IntColumn get timestamp => integer()();

  @override
  List<Set<Column>> get uniqueKeys => [
    {timestamp, packageName, className, type},
  ];
}

/// Anzeigename und Kategorie pro App.
class Apps extends Table {
  TextColumn get packageName => text()();
  TextColumn get label => text()();
  IntColumn get category => integer().withDefault(const Constant(-1))();
  BoolColumn get isSystem => boolean().withDefault(const Constant(false))();

  /// Standard-Startbildschirm (seit Schema 2)
  BoolColumn get isLauncher => boolean().withDefault(const Constant(false))();

  /// Rolle laut System für die Kategorie-Erkennung (seit Schema 7)
  TextColumn get hint => text().nullable()();

  @override
  Set<Column> get primaryKey => {packageName};
}

/// Berechnete Sitzungen, pro Tag zugeschnitten (seit Schema 2).
/// Wird aus [RawEvents] neu berechnet und kann jederzeit gelöscht werden.
@DataClassName('StoredSession')
@TableIndex(name: 'sessions_day', columns: {#dayKey})
class Sessions extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// Tag als Zahl, z. B. 20261201
  IntColumn get dayKey => integer()();
  TextColumn get packageName => text()();
  IntColumn get start => integer()();
  IntColumn get end => integer()();

  /// 0 = aktiv, 1 = Hintergrund-Dienst (Index von SessionType)
  IntColumn get type => integer()();
}

/// Tageswerte pro App (seit Schema 2).
@DataClassName('DailyAppStat')
class DailyAppStats extends Table {
  IntColumn get dayKey => integer()();
  TextColumn get packageName => text()();
  IntColumn get activeMs => integer()();
  IntColumn get serviceMs => integer()();
  IntColumn get launches => integer()();

  /// Medienwiedergabe (seit Schema 4, M5)
  IntColumn get mediaMs => integer().withDefault(const Constant(0))();

  /// Anzahl Benachrichtigungen (seit Schema 5)
  IntColumn get notifications => integer().withDefault(const Constant(0))();

  /// Seit Schema 12: gestartete Wiedergaben, Reaktionszeit auf
  /// Benachrichtigungen (Summe ms + Anzahl), Scroll-Marathons
  IntColumn get mediaPlays => integer().withDefault(const Constant(0))();
  IntColumn get reactionMs => integer().withDefault(const Constant(0))();
  IntColumn get reactions => integer().withDefault(const Constant(0))();
  IntColumn get scrollMarathons => integer().withDefault(const Constant(0))();

  @override
  Set<Column> get primaryKey => {dayKey, packageName};
}

/// Tageswerte gesamt (seit Schema 2).
@DataClassName('DailyStat')
class DailyStats extends Table {
  IntColumn get dayKey => integer()();
  IntColumn get screenOnMs => integer()();

  /// Aktive Zeit aller Apps ohne Startbildschirm, Überlappungen einfach gezählt
  IntColumn get appTimeMs => integer()();
  IntColumn get unlocks => integer()();

  /// Hintergrund-Zeit aller Apps, gleichzeitige Dienste einfach gezählt
  /// (seit Schema 8)
  IntColumn get backgroundMs => integer().withDefault(const Constant(0))();

  /// Wann berechnet (ms seit 1970)
  IntColumn get computedAt => integer()();

  /// Vorberechnet für Erfolge und Tagesaufgaben (seit Schema 10; null =
  /// noch nicht berechnet, wird aus den Sitzungen nachgeholt):
  /// längste Sitzung, Nutzung 0–4 Uhr, 5–7 Uhr und in der goldenen Stunde.
  IntColumn get longestSessionMs => integer().nullable()();
  IntColumn get nightMs => integer().nullable()();
  IntColumn get earlyMs => integer().nullable()();
  IntColumn get goldenMs => integer().nullable()();

  /// App-Zeit pro Stunde (24 Werte in Sekunden, mit Komma getrennt; seit
  /// Schema 11, null = wird aus den Sitzungen nachgeholt). Für den Erfolg
  /// "Rund um die Uhr" (Zeit in bestimmten Tageszeiten).
  TextColumn get hourlySec => text().nullable()();

  /// Scroll-Marathons des Tages (seit Schema 12): Anzahl, längster und
  /// in welcher App
  IntColumn get scrollMarathons => integer().withDefault(const Constant(0))();
  IntColumn get longestScrollMs => integer().withDefault(const Constant(0))();
  TextColumn get longestScrollPkg => text().nullable()();

  @override
  Set<Column> get primaryKey => {dayKey};
}

/// Einfache Schlüssel/Wert-Ablage, z. B. Zeitpunkt der letzten Sammlung.
class Meta extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column> get primaryKey => {key};
}

/// Infos zur letzten Datensammlung.
class HarvestInfo {
  final DateTime time;
  final String source;
  final int inserted;

  const HarvestInfo(this.time, this.source, this.inserted);
}

/// Schlüssel in [AppLimits] für das Gesamtlimit aller Apps.
const totalLimitKey = '*';

/// Vom Nutzer gewählte Kategorie einer App (seit Schema 6).
class CategoryChoices extends Table {
  TextColumn get packageName => text()();
  IntColumn get category => integer()();

  @override
  Set<Column> get primaryKey => {packageName};
}

/// Freigeschaltete Erfolge (seit Schema 5). Eine Zeile pro Erfolg und Stufe.
@DataClassName('UnlockedAchievement')
class Achievements extends Table {
  TextColumn get id => text()();
  IntColumn get tier => integer()();

  /// ms seit 1970
  IntColumn get unlockedAt => integer()();

  /// Wann abgeholt (ms seit 1970), null = noch nicht (seit Schema 9)
  IntColumn get claimedAt => integer().nullable()();

  @override
  Set<Column> get primaryKey => {id, tier};
}

/// Kontobuch der Cookies: jede Gutschrift und jeder Kauf eine Zeile
/// (seit Schema 9). Kontostand = Summe aller Beträge.
@DataClassName('CookieEntry')
@TableIndex(name: 'cookie_ledger_ref', columns: {#ref}, unique: true)
class CookieLedger extends Table {
  IntColumn get id => integer().autoIncrement()();

  /// ms seit 1970
  IntColumn get at => integer()();

  /// Positiv = verdient, negativ = ausgegeben
  IntColumn get amount => integer()();

  /// Grund, z. B. "Nutzung", "Erfolg", "Level 6", "Kauf: Sunset"
  TextColumn get reason => text()();

  /// Eindeutiger Schlüssel einer Gutschrift, z. B. "usage:20261202",
  /// "level:6", "claim:streak#2" (seit Schema 10). Verhindert doppelte
  /// Gutschriften, wenn App und Hintergrund-Job gleichzeitig rechnen.
  /// Käufe haben keinen Schlüssel.
  TextColumn get ref => text().nullable()();
}

/// Gekaufte Shop-Artikel (seit Schema 9).
@DataClassName('Purchase')
class Purchases extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get item => text()();

  /// ms seit 1970
  IntColumn get at => integer()();

  /// Für Artikel, die für einen Tag gelten (Serien-Schutz)
  IntColumn get dayKey => integer().nullable()();
}

/// Datenvolumen pro Tag, App und Netz in Bytes (seit Schema 4, M5).
@DataClassName('NetworkDay')
class NetworkUsages extends Table {
  IntColumn get dayKey => integer()();
  TextColumn get packageName => text()();

  /// 0 = WLAN, 1 = Mobil
  IntColumn get network => integer()();
  IntColumn get fgBytes => integer()();
  IntColumn get bgBytes => integer()();

  @override
  Set<Column> get primaryKey => {dayKey, packageName, network};
}

/// Tageslimit pro App in Minuten (seit Schema 3, M4). Der Schlüssel
/// [totalLimitKey] steht für "alle Apps zusammen".
class AppLimits extends Table {
  TextColumn get packageName => text()();
  IntColumn get minutesPerDay => integer()();

  @override
  Set<Column> get primaryKey => {packageName};
}

@DriftDatabase(
  tables: [
    RawEvents,
    Apps,
    Meta,
    Sessions,
    DailyAppStats,
    DailyStats,
    AppLimits,
    NetworkUsages,
    Achievements,
    CategoryChoices,
    CookieLedger,
    Purchases,
  ],
)
class AppDatabase extends _$AppDatabase {
  /// Normalerweise über `openSecureDatabase()` (secure_db.dart) erzeugen,
  /// damit die Datei verschlüsselt ist. Tests übergeben eine
  /// In-Memory-Datenbank.
  AppDatabase(super.executor);

  /// Bei jeder Änderung an den Tabellen erhöhen und unten in [migration]
  /// den Schritt ergänzen. 1 = M1, 2 = M2 (Sitzungen, Tageswerte, Launcher),
  /// 3 = M4 (Tageslimits), 4 = M5 (Medien, Datenvolumen),
  /// 5 = Benachrichtigungen und Erfolge, 6 = eigene Kategorien,
  /// 7 = Rollen-Hinweis für Kategorien, 8 = Hintergrund-Zeit pro Tag,
  /// 9 = Cookies, Abholen von Erfolgen, Shop, 10 = Schlüssel für
  /// Gutschriften, vorberechnete Tageskennzahlen.
  @override
  int get schemaVersion => 12;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    // Wichtig: drift führt die Schritte NICHT in einer Transaktion aus. Bricht
    // ein Schritt ab, bleibt die alte Versionsnummer stehen und beim nächsten
    // Start läuft alles noch einmal. Deshalb muss jeder Schritt wiederholbar
    // sein: Tabellen mit IF NOT EXISTS (macht createTable), Spalten nur, wenn
    // sie fehlen (_addColumn). Sonst: "duplicate column" bei jedem Start
    // (passiert beim Update von Schema 8: createTable(cookieLedger) legte
    // die Spalte ref schon an, der Schritt für 10 wollte sie noch einmal).
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await _addColumn(m, apps, apps.isLauncher);
        await m.createTable(sessions);
        await m.createTable(dailyAppStats);
        await m.createTable(dailyStats);
        // App-Infos sind nur ein Zwischenspeicher: löschen, damit sie
        // beim nächsten Sammeln mit Launcher-Flag neu geholt werden
        await delete(apps).go();
      }
      if (from < 3) {
        await m.createTable(appLimits);
      }
      if (from < 4) {
        await _addColumn(m, dailyAppStats, dailyAppStats.mediaMs);
        await m.createTable(networkUsages);
      }
      if (from < 5) {
        await _addColumn(m, dailyAppStats, dailyAppStats.notifications);
        await m.createTable(achievements);
      }
      if (from < 6) {
        await m.createTable(categoryChoices);
      }
      if (from < 7) {
        await _addColumn(m, apps, apps.hint);
        // App-Infos neu holen, damit der Hinweis gefüllt wird
        await delete(apps).go();
      }
      if (from < 8) {
        await _addColumn(m, dailyStats, dailyStats.backgroundMs);
      }
      if (from < 9) {
        await _addColumn(m, achievements, achievements.claimedAt);
        await m.createTable(cookieLedger);
        await m.createTable(purchases);
      }
      if (from < 10) {
        await _addColumn(m, cookieLedger, cookieLedger.ref);
        await customStatement(
          'CREATE UNIQUE INDEX IF NOT EXISTS cookie_ledger_ref ON cookie_ledger (ref)',
        );
        for (final c in [
          dailyStats.longestSessionMs,
          dailyStats.nightMs,
          dailyStats.earlyMs,
          dailyStats.goldenMs,
        ]) {
          await _addColumn(m, dailyStats, c);
        }
        await _migrateLedgerTo10();
      }
      if (from < 11) {
        await _addColumn(m, dailyStats, dailyStats.hourlySec);
      }
      if (from < 12) {
        for (final c in [
          dailyAppStats.mediaPlays,
          dailyAppStats.reactionMs,
          dailyAppStats.reactions,
          dailyAppStats.scrollMarathons,
        ]) {
          await _addColumn(m, dailyAppStats, c);
        }
        for (final c in [
          dailyStats.scrollMarathons,
          dailyStats.longestScrollMs,
          dailyStats.longestScrollPkg,
        ]) {
          await _addColumn(m, dailyStats, c);
        }
      }
    },
    beforeOpen: (details) async {
      // WAL erlaubt gleichzeitiges Lesen und Schreiben
      await customStatement('PRAGMA journal_mode = WAL');
      await customStatement('PRAGMA busy_timeout = 5000');
      // Gelöschte Daten mit Nullen überschreiben statt nur freizugeben
      await customStatement('PRAGMA secure_delete = ON');
    },
  );

  /// Spalte nur anlegen, wenn sie fehlt (Migration wiederholbar).
  Future<void> _addColumn(Migrator m, TableInfo table, GeneratedColumn column) async {
    final cols = await customSelect('PRAGMA table_info(${table.actualTableName})').get();
    if (cols.any((r) => r.read<String>('name') == column.name)) return;
    await m.addColumn(table, column);
  }

  /// Bisherige Gutschriften auf Schlüssel umstellen: Nutzung als eine Zeile
  /// pro Tag (Betrag = bis dahin verdient), Level mit "level:n".
  Future<void> _migrateLedgerTo10() async {
    await customStatement(
      "UPDATE cookie_ledger SET ref = 'level:' || substr(reason, 7) "
      "WHERE reason LIKE 'Level %' AND ref IS NULL",
    );
    final earned = await (select(meta)..where((t) => t.key.like('cookiesEarned:%'))).get();
    await customStatement(
      "DELETE FROM cookie_ledger WHERE reason LIKE 'Nutzung %' AND ref IS NULL",
    );
    final now = DateTime.now().millisecondsSinceEpoch;
    for (final e in earned) {
      final dk = e.key.substring('cookiesEarned:'.length);
      final amount = int.tryParse(e.value) ?? 0;
      if (amount <= 0) continue;
      await into(cookieLedger).insert(
        CookieLedgerCompanion.insert(
          at: now,
          amount: amount,
          reason: 'Nutzung ${dk.substring(6)}.${dk.substring(4, 6)}.',
          ref: Value('usage:$dk'),
        ),
        mode: InsertMode.insertOrIgnore,
      );
    }
    // Ab jetzt nur Tage gutschreiben, die nach dem Update neu berechnet werden
    await setMeta('cookiesCreditedAt', '$now');
  }

  // ---------- Events ----------

  /// Speichert Events, Duplikate werden ignoriert. Gibt die Zahl der neuen
  /// Zeilen zurück.
  Future<int> insertEvents(List<UsageEvent> events) async {
    if (events.isEmpty) return 0;
    final before = await eventCount();
    await batch((b) {
      b.insertAll(
        rawEvents,
        events.map(
          (e) => RawEventsCompanion.insert(
            packageName: e.package,
            className: Value(e.className ?? ''),
            type: e.type,
            timestamp: e.time.millisecondsSinceEpoch,
          ),
        ),
        mode: InsertMode.insertOrIgnore,
      );
    });
    return await eventCount() - before;
  }

  /// Events im Zeitraum [start, end), nach Zeit sortiert.
  Future<List<UsageEvent>> eventsBetween(DateTime start, DateTime end) async {
    final rows =
        await (select(rawEvents)
              ..where(
                (t) => t.timestamp.isBetweenValues(
                  start.millisecondsSinceEpoch,
                  end.millisecondsSinceEpoch - 1,
                ),
              )
              ..orderBy([(t) => OrderingTerm.asc(t.timestamp), (t) => OrderingTerm.asc(t.id)]))
            .get();
    return rows
        .map(
          (r) => UsageEvent(
            package: r.packageName,
            className: r.className.isEmpty ? null : r.className,
            type: r.type,
            time: DateTime.fromMillisecondsSinceEpoch(r.timestamp),
          ),
        )
        .toList();
  }

  /// Die ersten [limit] Events ab [from] (einschließlich).
  Future<List<UsageEvent>> eventsFrom(DateTime from, {int limit = 50}) async {
    final rows =
        await (select(rawEvents)
              ..where((t) => t.timestamp.isBiggerOrEqualValue(from.millisecondsSinceEpoch))
              ..orderBy([(t) => OrderingTerm.asc(t.timestamp), (t) => OrderingTerm.asc(t.id)])
              ..limit(limit))
            .get();
    return rows
        .map(
          (r) => UsageEvent(
            package: r.packageName,
            className: r.className.isEmpty ? null : r.className,
            type: r.type,
            time: DateTime.fromMillisecondsSinceEpoch(r.timestamp),
          ),
        )
        .toList();
  }

  /// Löscht Roh-Events vor [before]. Sitzungen und Tageswerte bleiben.
  Future<int> deleteEventsBefore(DateTime before) => (delete(
    rawEvents,
  )..where((t) => t.timestamp.isSmallerThanValue(before.millisecondsSinceEpoch))).go();

  Future<int> eventCount() async {
    final count = rawEvents.id.count();
    final row = await (selectOnly(rawEvents)..addColumns([count])).getSingle();
    return row.read(count) ?? 0;
  }

  /// Zeitpunkt des ältesten gespeicherten Events (null = noch nichts da).
  Future<DateTime?> oldestEvent() async {
    final min = rawEvents.timestamp.min();
    final row = await (selectOnly(rawEvents)..addColumns([min])).getSingle();
    final ms = row.read(min);
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(ms);
  }

  // ---------- Apps ----------

  Future<Map<String, AppInfo>> appInfos() async {
    final rows = await select(apps).get();
    return {
      for (final r in rows)
        r.packageName: AppInfo(
          label: r.label,
          category: r.category,
          isSystem: r.isSystem,
          isLauncher: r.isLauncher,
          hint: r.hint,
        ),
    };
  }

  Future<Set<String>> launcherPackages() async {
    final rows = await (select(apps)..where((t) => t.isLauncher.equals(true))).get();
    return rows.map((r) => r.packageName).toSet();
  }

  Future<void> upsertApps(Map<String, AppInfo> infos) async {
    await batch((b) {
      b.insertAllOnConflictUpdate(
        apps,
        infos.entries.map(
          (e) => AppsCompanion.insert(
            packageName: e.key,
            label: e.value.label,
            category: Value(e.value.category),
            isSystem: Value(e.value.isSystem),
            isLauncher: Value(e.value.isLauncher),
            hint: Value(e.value.hint),
          ),
        ),
      );
    });
  }

  // ---------- Tageswerte ----------

  /// Ersetzt alle berechneten Werte eines Tages.
  Future<void> replaceDay({
    required int dayKey,
    required DailyStatsCompanion total,
    required List<DailyAppStatsCompanion> perApp,
    required List<SessionsCompanion> daySessions,
  }) async {
    await transaction(() async {
      await (delete(sessions)..where((t) => t.dayKey.equals(dayKey))).go();
      await (delete(dailyAppStats)..where((t) => t.dayKey.equals(dayKey))).go();
      await batch((b) {
        b.insertAll(sessions, daySessions);
        b.insertAll(dailyAppStats, perApp);
      });
      await into(dailyStats).insertOnConflictUpdate(total);
    });
  }

  /// Vorberechnete Tageskennzahlen nachtragen (für ältere Tage).
  Future<void> updateDayExtras(
    int dayKey, {
    required int longestSessionMs,
    required int nightMs,
    required int earlyMs,
    required int goldenMs,
    required String hourlySec,
  }) => (update(dailyStats)..where((t) => t.dayKey.equals(dayKey))).write(
    DailyStatsCompanion(
      longestSessionMs: Value(longestSessionMs),
      nightMs: Value(nightMs),
      earlyMs: Value(earlyMs),
      goldenMs: Value(goldenMs),
      hourlySec: Value(hourlySec),
    ),
  );

  Future<DailyStat?> dailyStat(int dayKey) =>
      (select(dailyStats)..where((t) => t.dayKey.equals(dayKey))).getSingleOrNull();

  Future<List<DailyAppStat>> dailyAppStatsOf(int dayKey) =>
      (select(dailyAppStats)..where((t) => t.dayKey.equals(dayKey))).get();

  Future<List<StoredSession>> sessionsOf(int dayKey) =>
      (select(sessions)
            ..where((t) => t.dayKey.equals(dayKey))
            ..orderBy([(t) => OrderingTerm.asc(t.start)]))
          .get();

  /// Tageswerte für alle Tage mit fromKey <= dayKey < toKey.
  Future<List<DailyStat>> dailyStatsBetween(int fromKey, int toKey) =>
      (select(dailyStats)
            ..where(
              (t) => t.dayKey.isBiggerOrEqualValue(fromKey) & t.dayKey.isSmallerThanValue(toKey),
            )
            ..orderBy([(t) => OrderingTerm.asc(t.dayKey)]))
          .get();

  /// Summen pro App für fromKey <= dayKey < toKey: (aktiv ms, Dienst ms,
  /// Öffnungen, Medien ms, Benachrichtigungen).
  Future<Map<String, (int, int, int, int, int)>> appTotalsBetween(int fromKey, int toKey) async {
    final notif = dailyAppStats.notifications.sum();
    final media = dailyAppStats.mediaMs.sum();
    final active = dailyAppStats.activeMs.sum();
    final service = dailyAppStats.serviceMs.sum();
    final launches = dailyAppStats.launches.sum();
    final rows =
        await (selectOnly(dailyAppStats)
              ..addColumns([dailyAppStats.packageName, active, service, launches, media, notif])
              ..where(
                dailyAppStats.dayKey.isBiggerOrEqualValue(fromKey) &
                    dailyAppStats.dayKey.isSmallerThanValue(toKey),
              )
              ..groupBy([dailyAppStats.packageName]))
            .get();
    return {
      for (final r in rows)
        r.read(dailyAppStats.packageName)!: (
          r.read(active) ?? 0,
          r.read(service) ?? 0,
          r.read(launches) ?? 0,
          r.read(media) ?? 0,
          r.read(notif) ?? 0,
        ),
    };
  }

  /// Tageswerte einer App für fromKey <= dayKey < toKey.
  Future<List<DailyAppStat>> appDays(String package, int fromKey, int toKey) =>
      (select(dailyAppStats)
            ..where(
              (t) =>
                  t.packageName.equals(package) &
                  t.dayKey.isBiggerOrEqualValue(fromKey) &
                  t.dayKey.isSmallerThanValue(toKey),
            )
            ..orderBy([(t) => OrderingTerm.asc(t.dayKey)]))
          .get();

  /// Tage, für die schon Tageswerte berechnet sind.
  Future<Set<int>> computedDays() async {
    final rows = await (selectOnly(dailyStats)..addColumns([dailyStats.dayKey])).get();
    return rows.map((r) => r.read(dailyStats.dayKey)!).toSet();
  }

  /// Pakete, die in Events vorkommen, aber noch keinen Eintrag in [apps] haben.
  Future<List<String>> packagesWithoutInfo() async {
    final rows = await customSelect(
      'SELECT DISTINCT package_name FROM raw_events '
      'WHERE package_name NOT IN (SELECT package_name FROM apps)',
      readsFrom: {rawEvents, apps},
    ).get();
    return rows.map((r) => r.read<String>('package_name')).toList();
  }

  /// Sitzungen aller Tage mit fromKey <= dayKey < toKey.
  Future<List<StoredSession>> sessionsBetween(int fromKey, int toKey) =>
      (select(sessions)
            ..where(
              (t) => t.dayKey.isBiggerOrEqualValue(fromKey) & t.dayKey.isSmallerThanValue(toKey),
            )
            ..orderBy([(t) => OrderingTerm.asc(t.start)]))
          .get();

  // ---------- Datenvolumen ----------

  /// Ersetzt das Datenvolumen eines Tages.
  Future<void> replaceNetworkDay(int dayKey, List<NetworkUsagesCompanion> rows) async {
    await transaction(() async {
      await (delete(networkUsages)..where((t) => t.dayKey.equals(dayKey))).go();
      await batch((b) => b.insertAll(networkUsages, rows));
    });
  }

  /// Summen pro App für fromKey <= dayKey < toKey:
  /// (WLAN, Mobil, Vordergrund, Hintergrund) in Bytes.
  Future<Map<String, (int, int, int, int)>> networkTotalsBetween(int fromKey, int toKey) async {
    final rows =
        await (select(networkUsages)..where(
              (t) => t.dayKey.isBiggerOrEqualValue(fromKey) & t.dayKey.isSmallerThanValue(toKey),
            ))
            .get();
    final out = <String, (int, int, int, int)>{};
    for (final r in rows) {
      final prev = out[r.packageName] ?? (0, 0, 0, 0);
      final sum = r.fgBytes + r.bgBytes;
      out[r.packageName] = (
        prev.$1 + (r.network == 0 ? sum : 0),
        prev.$2 + (r.network == 1 ? sum : 0),
        prev.$3 + r.fgBytes,
        prev.$4 + r.bgBytes,
      );
    }
    return out;
  }

  // ---------- Kategorien ----------

  Future<Map<String, int>> categoryChoicesMap() async => {
    for (final r in await select(categoryChoices).get()) r.packageName: r.category,
  };

  /// Eigene Kategorie setzen; null = wieder automatisch.
  Future<void> setCategoryChoice(String package, int? category) async {
    if (category == null) {
      await (delete(categoryChoices)..where((t) => t.packageName.equals(package))).go();
    } else {
      await into(categoryChoices).insertOnConflictUpdate(
        CategoryChoicesCompanion.insert(packageName: package, category: category),
      );
    }
  }

  // ---------- Erfolge ----------

  Future<Map<String, (int, DateTime)>> unlockedAchievements() async => {
    for (final r in await select(achievements).get())
      if ((r.tier) > 0)
        '${r.id}#${r.tier}': (r.tier, DateTime.fromMillisecondsSinceEpoch(r.unlockedAt)),
  };

  /// Offene Stufen von Erfolgen löschen, die es nicht mehr gibt. Schon
  /// abgeholte bleiben stehen, damit ihre XP (und damit das Level) erhalten
  /// bleiben; angezeigt werden sie nicht mehr.
  Future<void> deleteAchievementsExcept(Set<String> ids) =>
      (delete(achievements)..where((t) => t.id.isNotIn(ids) & t.claimedAt.isNull())).go();

  Future<void> unlockAchievement(String id, int tier, DateTime at) => into(achievements).insert(
    AchievementsCompanion.insert(id: id, tier: tier, unlockedAt: at.millisecondsSinceEpoch),
    mode: InsertMode.insertOrIgnore,
  );

  /// Stufen, die noch abgeholt werden können (Schlüssel "id#stufe").
  Future<Set<String>> unclaimedAchievements() async => {
    for (final r in await (select(achievements)..where((t) => t.claimedAt.isNull())).get())
      '${r.id}#${r.tier}',
  };

  Future<Set<String>> claimedAchievements() async => {
    for (final r in await (select(achievements)..where((t) => t.claimedAt.isNotNull())).get())
      '${r.id}#${r.tier}',
  };

  /// Markiert eine Stufe als abgeholt. Gibt false zurück, wenn sie schon
  /// abgeholt war oder nicht existiert.
  Future<bool> markClaimed(String id, int tier, DateTime at) async =>
      await (update(achievements)
            ..where((t) => t.id.equals(id) & t.tier.equals(tier) & t.claimedAt.isNull()))
          .write(AchievementsCompanion(claimedAt: Value(at.millisecondsSinceEpoch))) ==
      1;

  /// Nicht abgeholte Stufen oberhalb von [maxTier] löschen (z. B. nachdem
  /// ein Ziel schwerer geworden ist).
  Future<void> dropUnclaimedAbove(String id, int maxTier) => (delete(
    achievements,
  )..where((t) => t.id.equals(id) & t.tier.isBiggerThanValue(maxTier) & t.claimedAt.isNull())).go();

  // ---------- Cookies & Shop ----------

  Future<int> cookieBalance() async {
    final sum = cookieLedger.amount.sum();
    final row = await (selectOnly(cookieLedger)..addColumns([sum])).getSingle();
    return row.read(sum) ?? 0;
  }

  Future<void> addCookies(int amount, String reason, DateTime at) => into(cookieLedger).insert(
    CookieLedgerCompanion.insert(at: at.millisecondsSinceEpoch, amount: amount, reason: reason),
  );

  /// Gutschrift mit Schlüssel, nur einmal. true = neu gutgeschrieben.
  Future<bool> addCookiesOnce(String ref, int amount, String reason, DateTime at) async {
    final row = await into(cookieLedger).insertReturningOrNull(
      CookieLedgerCompanion.insert(
        at: at.millisecondsSinceEpoch,
        amount: amount,
        reason: reason,
        ref: Value(ref),
      ),
      mode: InsertMode.insertOrIgnore,
    );
    return row != null;
  }

  /// Gutschrift mit Schlüssel, die mitwachsen kann (Nutzung eines Tages):
  /// Der Betrag wird auf [amount] angehoben, nie gesenkt. Gibt zurück, wie
  /// viel dazugekommen ist.
  Future<int> raiseCookies(String ref, int amount, String reason, DateTime at) =>
      transaction(() async {
        final before =
            (await (select(
              cookieLedger,
            )..where((t) => t.ref.equals(ref))).getSingleOrNull())?.amount ??
            0;
        if (amount <= before) return 0;
        await customStatement(
          'INSERT INTO cookie_ledger (at, amount, reason, ref) VALUES (?, ?, ?, ?) '
          'ON CONFLICT(ref) DO UPDATE SET amount = MAX(amount, excluded.amount), at = excluded.at',
          [at.millisecondsSinceEpoch, amount, reason, ref],
        );
        return amount - before;
      });

  /// Reste des früheren Testmodus: Test-Cookies, alle Käufe und
  /// Freischaltungen seit [startMs] entfernen. Echte Gutschriften (Nutzung, Erfolge, Aufgaben)
  /// aus der Testzeit bleiben.
  Future<void> deleteTestData(int startMs) => transaction(() async {
    await (delete(cookieLedger)..where(
          (t) =>
              t.at.isBiggerOrEqualValue(startMs) & (t.ref.isNull() | t.ref.equals('test:cookies')),
        ))
        .go();
    await (delete(cookieLedger)..where((t) => t.ref.equals('test:cookies'))).go();
    await (delete(purchases)..where((t) => t.at.isBiggerOrEqualValue(startMs))).go();
    // "Sammlerstück" zählt Shop-Teile: im Test erreichte Stufen gelten nicht
    await (delete(
      cookieLedger,
    )..where((t) => t.ref.like('claim:shopper#%') & t.at.isBiggerOrEqualValue(startMs))).go();
    await (delete(
      achievements,
    )..where((t) => t.id.equals('shopper') & t.unlockedAt.isBiggerOrEqualValue(startMs))).go();
  });

  /// Level-Aufstiege seit [startMs] zurücknehmen, die über [level] liegen
  /// (nur durch den Testmodus erreicht): Level-Cookies löschen und die
  /// Merker zurücksetzen, damit es beim echten Aufstieg wieder eine Feier
  /// und Cookies gibt.
  Future<void> rollbackLevelsAbove(int level, int startMs) => transaction(() async {
    final rows = await (select(
      cookieLedger,
    )..where((t) => t.ref.like('level:%') & t.at.isBiggerOrEqualValue(startMs))).get();
    for (final r in rows) {
      final n = int.tryParse(r.ref!.substring('level:'.length));
      if (n != null && n > level) {
        await (delete(cookieLedger)..where((t) => t.id.equals(r.id))).go();
      }
    }
    for (final key in ['levelCredited', 'levelSeen']) {
      final v = int.tryParse(await getMeta(key) ?? '');
      if (v != null && v > level) await setMeta(key, '$level');
    }
  });

  /// Schon abgeholte Tagesaufgaben eines Tages (IDs, "all" = Bonus).
  Future<Set<String>> questRefs(int dayKey) async => {
    for (final r in await (select(cookieLedger)..where((t) => t.ref.like('quest:$dayKey:%'))).get())
      r.ref!.substring('quest:$dayKey:'.length),
  };

  /// Ist eine Gutschrift mit diesem Schlüssel schon gebucht?
  Future<bool> hasCookieRef(String ref) async =>
      await (select(cookieLedger)..where((t) => t.ref.equals(ref))).getSingleOrNull() != null;

  Future<List<CookieEntry>> recentCookies({int limit = 30}) =>
      (select(cookieLedger)
            ..orderBy([(t) => OrderingTerm.desc(t.at), (t) => OrderingTerm.desc(t.id)])
            ..limit(limit))
          .get();

  Future<List<Purchase>> allPurchases() => select(purchases).get();

  Future<void> addPurchase(String item, DateTime at, {int? dayKey}) => into(purchases).insert(
    PurchasesCompanion.insert(item: item, at: at.millisecondsSinceEpoch, dayKey: Value(dayKey)),
  );

  // ---------- Tageslimits ----------

  /// Limit in Minuten pro App.
  Future<Map<String, int>> limits() async => {
    for (final r in await select(appLimits).get()) r.packageName: r.minutesPerDay,
  };

  /// Setzt ein Limit; null oder 0 entfernt es.
  Future<void> setLimit(String package, int? minutes) async {
    if (minutes == null || minutes <= 0) {
      await (delete(appLimits)..where((t) => t.packageName.equals(package))).go();
    } else {
      await into(appLimits).insertOnConflictUpdate(
        AppLimitsCompanion.insert(packageName: package, minutesPerDay: minutes),
      );
    }
  }

  // ---------- Meta ----------

  Future<String?> getMeta(String key) async =>
      (await (select(meta)..where((t) => t.key.equals(key))).getSingleOrNull())?.value;

  Future<void> setMeta(String key, String value) =>
      into(meta).insertOnConflictUpdate(MetaCompanion.insert(key: key, value: value));

  Future<HarvestInfo?> lastHarvest() async {
    final time = await getMeta('lastHarvest');
    if (time == null) return null;
    return HarvestInfo(
      DateTime.fromMillisecondsSinceEpoch(int.parse(time)),
      await getMeta('lastHarvestSource') ?? '?',
      int.tryParse(await getMeta('lastHarvestInserted') ?? '') ?? 0,
    );
  }

  Future<void> setLastHarvest(DateTime time, String source, int inserted) async {
    await transaction(() async {
      await setMeta('lastHarvest', '${time.millisecondsSinceEpoch}');
      await setMeta('lastHarvestSource', source);
      await setMeta('lastHarvestInserted', '$inserted');
      // Zusätzlich pro Quelle merken, z. B. um zu sehen, ob der
      // Hintergrund-Job wirklich läuft
      await setMeta('lastHarvest:$source', '${time.millisecondsSinceEpoch}');
    });
  }

  /// Letzte Sammlung einer bestimmten Quelle ("App" / "Hintergrund").
  Future<DateTime?> lastHarvestBy(String source) async {
    final ms = await getMeta('lastHarvest:$source');
    return ms == null ? null : DateTime.fromMillisecondsSinceEpoch(int.parse(ms));
  }
}
