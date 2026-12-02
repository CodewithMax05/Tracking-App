import 'package:usage_collector/usage_collector.dart';

import 'achievement_repository.dart';
import 'database.dart';
import 'quests.dart';
import 'recap.dart';
import 'rewards.dart';
import 'year_review_repository.dart';

/// Alles, was nach einer Sammlung passiert (App und Hintergrund-Job):
/// Erfolge freischalten, Cookies gutschreiben, Tagesaufgaben prüfen,
/// Wochen- und Jahresrückblick, Widget. Die Erfolge-Kennzahlen werden dabei nur einmal
/// berechnet und weitergereicht.
Future<(AchievementsData, CreditResult)> afterHarvest(
  AppDatabase db,
  UsageCollector collector,
  DateTime now,
) async {
  final repo = AchievementRepository(db);
  var ach = await repo.load(now: now);
  await checkAchievements(db, collector, now, data: ach);
  ach = await repo.withClaims(ach, now: now);
  final credit = await creditCookies(db, collector, now, achievements: ach);
  await checkQuests(db, collector, now);
  await notifyWeeklyRecap(db, collector, now, achievements: ach);
  await yearReviewTasks(db, collector, now);
  await updateHomeWidget(db, collector, now, achievements: ach);
  return (ach, credit);
}
