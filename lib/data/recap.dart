import 'package:usage_collector/usage_collector.dart';

import '../usage/period.dart';
import '../util/format.dart';
import 'achievement_repository.dart';
import 'database.dart';
import 'insights_repository.dart';

/// Ab dieser Uhrzeit am Sonntag kommt der Wochenrückblick.
const recapHour = 19;

/// Wochenrückblick als Benachrichtigung: sonntags ab 19 Uhr, einmal pro
/// Woche. Vergleicht fair mit der Vorwoche bis zur gleichen Uhrzeit.
Future<bool> notifyWeeklyRecap(
  AppDatabase db,
  UsageCollector collector,
  DateTime now, {
  AchievementsData? achievements,
}) async {
  if (now.weekday != DateTime.sunday || now.hour < recapHour) return false;
  final week = Period.containing(PeriodKind.week, now);
  final metaKey = 'weeklyRecap:${week.startKey}';
  if (await db.getMeta(metaKey) != null) return false;

  final launchers = await db.launcherPackages();
  final thisWeek = await appTimeBetween(db, week.start, now, launchers);
  final total = thisWeek.values.fold(Duration.zero, (s, d) => s + d);
  if (total < const Duration(minutes: 30)) return false;
  await db.setMeta(metaKey, '1');

  final before = await appTimeBetween(db, week.shift(-1).start, sameTimeDaysAgo(now, 7), launchers);
  final lastTotal = before.values.fold(Duration.zero, (s, d) => s + d);
  final top = (thisWeek.entries.toList()..sort((a, b) => b.value.compareTo(a.value))).firstOrNull;
  final infos = await db.appInfos();
  final streak =
      (achievements ?? await AchievementRepository(db).load(now: now)).input.currentStreak;

  final parts = [
    if (lastTotal >= const Duration(minutes: 5))
      '${formatChange(total.inSeconds / lastTotal.inSeconds - 1)} zur Vorwoche',
    if (top != null) 'Nr. 1: ${infos[top.key]?.label ?? top.key}',
    if (streak > 1) '🔥 $streak Tage Serie',
  ];
  try {
    await collector.showNotification(
      0x57454b31,
      '📊 Deine Woche: ${formatCompact(total)} App-Zeit',
      parts.isEmpty ? 'Schau dir die Auswertung an.' : parts.join(' · '),
      channel: 'rewards',
      color: 0xFF2F5D8A,
      badge: '📊',
      tab: 'insights',
    );
  } catch (_) {
    // Benachrichtigungen sind optional
  }
  return true;
}
