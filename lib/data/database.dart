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

  @override
  Set<Column> get primaryKey => {id, tier};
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
  /// 7 = Rollen-Hinweis für Kategorien, 8 = Hintergrund-Zeit pro Tag.
  @override
  int get schemaVersion => 8;

  @override
  MigrationStrategy get migration => MigrationStrategy(
    onCreate: (m) => m.createAll(),
    onUpgrade: (m, from, to) async {
      if (from < 2) {
        await m.addColumn(apps, apps.isLauncher);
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
        await m.addColumn(dailyAppStats, dailyAppStats.mediaMs);
        await m.createTable(networkUsages);
      }
      if (from < 5) {
        await m.addColumn(dailyAppStats, dailyAppStats.notifications);
        await m.createTable(achievements);
      }
      if (from < 6) {
        await m.createTable(categoryChoices);
      }
      if (from < 7) {
        await m.addColumn(apps, apps.hint);
        // App-Infos neu holen, damit der Hinweis gefüllt wird
        await delete(apps).go();
      }
      if (from < 8) {
        await m.addColumn(dailyStats, dailyStats.backgroundMs);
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

  Future<void> unlockAchievement(String id, int tier, DateTime at) => into(achievements).insert(
    AchievementsCompanion.insert(id: id, tier: tier, unlockedAt: at.millisecondsSinceEpoch),
    mode: InsertMode.insertOrIgnore,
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
