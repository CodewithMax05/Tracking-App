import 'package:usage_collector/usage_collector.dart';

import 'aggregator.dart';
import 'database.dart';

class HarvestResult {
  final DateTime from;
  final DateTime to;
  final int fetched;
  final int inserted;

  /// Anzahl neu berechneter Tage (Sitzungen + Tageswerte)
  final int daysComputed;

  const HarvestResult(this.from, this.to, this.fetched, this.inserted, this.daysComputed);
}

/// Holt neue Events von Android und speichert sie in der Datenbank.
///
/// Wird von der App beim Öffnen und vom Hintergrund-Job (WorkManager)
/// aufgerufen. Mehrfaches Aufrufen ist unschädlich: Duplikate werden von der
/// Datenbank ignoriert.
class Harvester {
  final AppDatabase db;
  final UsageCollector collector;
  final DateTime Function() _now;

  /// Beim allerersten Lauf so weit zurückgehen. Android liefert ohnehin nur,
  /// was es noch hat (meist wenige Tage).
  static const initialLookback = Duration(days: 30);

  /// Überlappung mit der letzten Sammlung, damit an der Grenze nichts fehlt.
  static const overlap = Duration(minutes: 5);

  Harvester(this.db, this.collector, {DateTime Function()? now})
      : _now = now ?? DateTime.now;

  /// [source]: wer sammelt, z. B. "App" oder "Hintergrund".
  /// Gibt null zurück, wenn der Nutzungszugriff fehlt.
  Future<HarvestResult?> run({required String source}) async {
    if (!await collector.hasPermission()) return null;

    final now = _now();
    final last = await db.lastHarvest();
    final from = last == null ? now.subtract(initialLookback) : last.time.subtract(overlap);

    final events = await collector.queryEvents(from, now);
    final inserted = await db.insertEvents(events);

    final missing = await db.packagesWithoutInfo();
    if (missing.isNotEmpty) {
      await db.upsertApps(await collector.appInfo(missing));
    }

    // Sitzungen und Tageswerte für betroffene Tage neu berechnen
    final days = await DailyAggregator(db).update(now: now, changedFrom: from);

    await db.setLastHarvest(now, source, inserted);
    return HarvestResult(from, now, events.length, inserted, days);
  }
}
