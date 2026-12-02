import 'package:usage_collector/usage_collector.dart';

import '../util/days.dart';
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

  /// Roh-Events so lange behalten. Ältere Tage sind fertig berechnet
  /// (Sitzungen, Tageswerte, Erfolge bleiben dauerhaft); die Rohdaten
  /// braucht man nur, um Tage neu zu berechnen (z. B. nach einem Update der
  /// Rechenlogik).
  static const rawRetention = Duration(days: 90);

  /// So oft wird aufgeräumt.
  static const pruneEvery = Duration(days: 7);

  /// Überlappung mit der letzten Sammlung, damit an der Grenze nichts fehlt.
  static const overlap = Duration(minutes: 5);

  Harvester(this.db, this.collector, {DateTime Function()? now}) : _now = now ?? DateTime.now;

  /// [source]: wer sammelt, z. B. "App" oder "Hintergrund".
  /// Gibt null zurück, wenn der Nutzungszugriff fehlt.
  Future<HarvestResult?> run({required String source}) async {
    if (!await collector.hasPermission()) return null;

    final now = _now();
    final last = await db.lastHarvest();
    final from = last == null ? now.subtract(initialLookback) : last.time.subtract(overlap);

    final events = await collector.queryEvents(from, now);
    var inserted = await db.insertEvents(events);

    // Medien-Events aus dem Puffer (MediaListenerService); können älter sein
    // als [from], z. B. wenn die App lange nicht offen war
    var changedFrom = from;
    final media = await collector.drainMediaEvents();
    if (media.isNotEmpty) {
      inserted += await db.insertEvents(media);
      for (final e in media) {
        if (e.time.isBefore(changedFrom)) changedFrom = e.time;
      }
    }

    final missing = await db.packagesWithoutInfo();
    if (missing.isNotEmpty) {
      await db.upsertApps(await collector.appInfo(missing));
    }

    // Sitzungen und Tageswerte für betroffene Tage neu berechnen
    final days = await DailyAggregator(db).update(now: now, changedFrom: changedFrom);

    await _harvestNetwork(now, last == null);

    await db.setLastHarvest(now, source, inserted);
    await prune(now);
    return HarvestResult(from, now, events.length + media.length, inserted, days);
  }

  /// Alte Roh-Events löschen (höchstens einmal pro Woche) und die Datei
  /// verkleinern. Gibt die Zahl der gelöschten Events zurück.
  Future<int> prune(DateTime now, {bool force = false}) async {
    final last = int.tryParse(await db.getMeta('lastPrune') ?? '');
    if (!force &&
        last != null &&
        now.difference(DateTime.fromMillisecondsSinceEpoch(last)) < pruneEvery) {
      return 0;
    }
    final cutoff = dayStart(now.subtract(rawRetention));
    final deleted = await db.deleteEventsBefore(cutoff);
    await db.setMeta('lastPrune', '${now.millisecondsSinceEpoch}');
    if (deleted > 0) {
      try {
        // Freien Platz an das System zurückgeben
        await db.customStatement('VACUUM');
      } catch (_) {
        // z. B. gerade gesperrt: beim nächsten Mal
      }
    }
    return deleted;
  }

  /// Datenvolumen pro Tag. Gestern wird immer mit neu geholt, weil Android
  /// die letzten Stunden erst verzögert in seine Statistik schreibt.
  Future<void> _harvestNetwork(DateTime now, bool firstRun) async {
    final today = dayStart(now);
    final lastDay = await db.getMeta('networkHarvestDay');
    var start = firstRun || lastDay == null
        ? addDays(today, -initialLookback.inDays)
        : addDays(fromDayKey(int.parse(lastDay)), -1);
    if (start.isBefore(addDays(today, -initialLookback.inDays))) {
      start = addDays(today, -initialLookback.inDays);
    }
    for (final d in daysBetween(start, today)) {
      final end = nextDay(d).isAfter(now) ? now : nextDay(d);
      final List<NetworkUsage> usage;
      try {
        usage = await collector.networkUsage(d, end);
      } catch (_) {
        return; // z. B. ältere Geräte ohne Netzwerkstatistik
      }
      final rows = <String, (int, int, int)>{}; // Schlüssel pkg|netz
      for (final u in usage) {
        final net = u.network == 'mobile' ? 1 : 0;
        final key = '${u.package}|$net';
        final (_, fg, bg) = rows[key] ?? (net, 0, 0);
        rows[key] = (net, fg + u.fgRx + u.fgTx, bg + u.bgRx + u.bgTx);
      }
      await db.replaceNetworkDay(dayKey(d), [
        for (final MapEntry(key: k, value: (net, fg, bg)) in rows.entries)
          if (fg + bg > 0)
            NetworkUsagesCompanion.insert(
              dayKey: dayKey(d),
              packageName: k.substring(0, k.lastIndexOf('|')),
              network: net,
              fgBytes: fg,
              bgBytes: bg,
            ),
      ]);
    }
    await db.setMeta('networkHarvestDay', '${dayKey(today)}');
  }
}
