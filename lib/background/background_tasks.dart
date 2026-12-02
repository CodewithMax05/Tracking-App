import 'package:flutter/foundation.dart';
import 'package:usage_collector/usage_collector.dart';
import 'package:workmanager/workmanager.dart';

import '../data/harvester.dart';
import '../data/insights_repository.dart';
import '../data/pipeline.dart';
import '../data/rewards.dart';
import '../data/secure_db.dart';
import '../usage/shop.dart';
import '../util/days.dart';

const harvestTask = 'harvest';

/// Einmal-Job zum Beginn der goldenen Stunde (Benachrichtigung pünktlich)
const goldenTask = 'golden';
const _periodicName = 'periodic-harvest';

/// Wird von Android (WorkManager) aufgerufen, auch wenn die App geschlossen
/// ist. Muss eine Top-Level-Funktion sein.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    const collector = UsageCollector();
    final db = await openSecureDatabase(collector: collector);
    try {
      if (task == goldenTask) {
        await notifyGoldenHour(db, collector, DateTime.now());
        await scheduleGoldenHour(DateTime.now().add(const Duration(minutes: 1)));
        return true;
      }
      final result = await Harvester(db, collector).run(source: 'Hintergrund');
      debugPrint(
        result == null
            ? 'Hintergrund-Sammlung: kein Nutzungszugriff'
            : 'Hintergrund-Sammlung: ${result.inserted} neue Events',
      );
      if (result != null) {
        final now = DateTime.now();
        await checkLimits(db, collector, now);
        final (_, credit) = await afterHarvest(db, collector, now);
        await notifyLevelUp(collector, credit.newLevels);
      }
      await scheduleGoldenHour(DateTime.now());
      return true;
    } catch (e) {
      debugPrint('Hintergrund-Sammlung fehlgeschlagen: $e');
      return false; // WorkManager versucht es später erneut
    } finally {
      await db.close();
    }
  });
}

/// Richtet die stündliche Sammlung ein. Ist sie schon eingerichtet, bleibt
/// sie unverändert (keep).
Future<void> setupBackgroundHarvest() async {
  await Workmanager().initialize(callbackDispatcher);
  await Workmanager().registerPeriodicTask(
    _periodicName,
    harvestTask,
    frequency: const Duration(hours: 1),
    existingWorkPolicy: ExistingPeriodicWorkPolicy.keep,
  );
  await scheduleGoldenHour(DateTime.now());
}

/// Plant einen Einmal-Job zum Beginn der nächsten goldenen Stunde, damit
/// die Benachrichtigung pünktlich kommt (der Stundenjob kann bis zu einer
/// Stunde danebenliegen). Pro Tag nur ein Job (Name mit Datum, "keep").
Future<void> scheduleGoldenHour(DateTime now) async {
  var day = dayStart(now);
  var start = DateTime(day.year, day.month, day.day, goldenHourOf(day));
  if (!now.isBefore(start)) {
    day = nextDay(day);
    start = DateTime(day.year, day.month, day.day, goldenHourOf(day));
  }
  try {
    await Workmanager().registerOneOffTask(
      'golden-${dayKey(day)}',
      goldenTask,
      initialDelay: start.difference(now),
      existingWorkPolicy: ExistingWorkPolicy.keep,
    );
  } catch (e) {
    debugPrint('Goldene Stunde nicht geplant: $e');
  }
}

/// Zum Testen: startet die Hintergrund-Sammlung sofort einmal.
Future<void> runBackgroundHarvestOnce() => Workmanager().registerOneOffTask(
  'test-harvest-${DateTime.now().millisecondsSinceEpoch}',
  harvestTask,
);
