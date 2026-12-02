import 'package:flutter/foundation.dart';
import 'package:usage_collector/usage_collector.dart';
import 'package:workmanager/workmanager.dart';

import '../data/achievement_repository.dart';
import '../data/harvester.dart';
import '../data/rewards.dart';
import '../data/insights_repository.dart';
import '../data/secure_db.dart';

const harvestTask = 'harvest';
const _periodicName = 'periodic-harvest';

/// Wird von Android (WorkManager) aufgerufen, auch wenn die App geschlossen
/// ist. Muss eine Top-Level-Funktion sein.
@pragma('vm:entry-point')
void callbackDispatcher() {
  Workmanager().executeTask((task, inputData) async {
    const collector = UsageCollector();
    final db = await openSecureDatabase(collector: collector);
    try {
      final result = await Harvester(db, collector).run(source: 'Hintergrund');
      debugPrint(
        result == null
            ? 'Hintergrund-Sammlung: kein Nutzungszugriff'
            : 'Hintergrund-Sammlung: ${result.inserted} neue Events',
      );
      if (result != null) {
        await checkLimits(db, collector, DateTime.now());
        await checkAchievements(db, collector, DateTime.now());
        final credit = await creditCookies(db, collector, DateTime.now());
        await notifyLevelUp(collector, credit.newLevels);
        await updateHomeWidget(db, collector, DateTime.now());
      }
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
}

/// Zum Testen: startet die Hintergrund-Sammlung sofort einmal.
Future<void> runBackgroundHarvestOnce() => Workmanager().registerOneOffTask(
  'test-harvest-${DateTime.now().millisecondsSinceEpoch}',
  harvestTask,
);
