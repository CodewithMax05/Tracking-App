import '../usage/achievements.dart';
import '../usage/period_stats.dart';
import '../usage/session_builder.dart';
import '../usage/year_review.dart';
import '../util/categories.dart';
import '../util/days.dart';
import 'achievement_repository.dart';
import 'database.dart';

/// Sammelt die Daten für den Jahresrückblick eines Jahres.
class YearReviewRepository {
  final AppDatabase db;

  YearReviewRepository(this.db);

  Future<YearReview> load(int year) async {
    final from = DateTime(year);
    final to = DateTime(year + 1);
    final fromKey = dayKey(from), toKey = dayKey(to);
    final launchers = await db.launcherPackages();
    final infos = await db.appInfos();
    final choices = await db.categoryChoicesMap();

    // Tage
    final days = await db.dailyStatsBetween(fromKey, toKey);
    final withData = days.where((d) => d.appTimeMs > 0).toList();
    final total = Duration(milliseconds: withData.fold(0, (s, d) => s + d.appTimeMs));
    final dayValues = [
      for (final d in withData) (fromDayKey(d.dayKey), Duration(milliseconds: d.appTimeMs)),
    ];
    (DateTime, Duration)? bestDay;
    for (final v in dayValues) {
      if (bestDay == null || v.$2 > bestDay.$2) bestDay = v;
    }

    // Apps
    final apps = await db.appTotalsBetween(fromKey, toKey);
    final topApps = <(String, Duration)>[];
    final byCategory = <int, Duration>{};
    var launches = 0, notifications = 0, distinct = 0;
    var media = Duration.zero;
    (String, int)? topNotifier, mostOpened;
    for (final MapEntry(key: pkg, value: (act, _, l, m, n)) in apps.entries) {
      notifications += n;
      media += Duration(milliseconds: m);
      if (topNotifier == null || n > topNotifier.$2) topNotifier = (pkg, n);
      if (launchers.contains(pkg)) continue;
      launches += l;
      if (mostOpened == null || l > mostOpened.$2) mostOpened = (pkg, l);
      final active = Duration(milliseconds: act);
      if (active < const Duration(minutes: 1)) continue;
      distinct++;
      topApps.add((pkg, active));
      final cat = resolveCategory(pkg, infos[pkg], userChoice: choices[pkg]);
      byCategory[cat] = (byCategory[cat] ?? Duration.zero) + active;
    }
    topApps.sort((a, b) => b.$2.compareTo(a.$2));
    final categories = [for (final e in byCategory.entries) (e.key, e.value)]
      ..sort((a, b) => b.$2.compareTo(a.$2));

    // Sitzungen: Tageszeiten und längste Sitzung
    final sessions = [
      for (final s in await db.sessionsBetween(fromKey, toKey))
        if (s.type == SessionType.active.index && !launchers.contains(s.packageName)) s,
    ];
    final hourly = List.filled(24, Duration.zero);
    final spansPerDay = <int, List<TimeSpan>>{};
    (String, Duration)? longest;
    for (final s in sessions) {
      final span = TimeSpan(
        DateTime.fromMillisecondsSinceEpoch(s.start),
        DateTime.fromMillisecondsSinceEpoch(s.end),
      );
      spansPerDay.putIfAbsent(s.dayKey, () => []).add(span);
      if (longest == null || span.duration > longest.$2) longest = (s.packageName, span.duration);
    }
    for (final MapEntry(key: k, value: spans) in spansPerDay.entries) {
      final h = hourlyTotals(spans, fromDayKey(k));
      for (var i = 0; i < 24; i++) {
        hourly[i] += h[i];
      }
    }

    // Datenvolumen
    final net = await db.networkTotalsBetween(fromKey, toKey);
    final bytes = net.values.fold(0, (s, v) => s + v.$1 + v.$2);

    // Erfolge
    final ach = await AchievementRepository(db).load();
    final tiersThisYear = ach.unlockedAt.values.where((t) => t.year == year).length;

    return YearReview(
      year: year,
      firstDay: dayValues.isEmpty ? null : dayValues.first.$1,
      lastDay: dayValues.isEmpty ? null : dayValues.last.$1,
      daysWithData: withData.length,
      total: total,
      screenOn: Duration(milliseconds: days.fold(0, (s, d) => s + d.screenOnMs)),
      unlocks: days.fold(0, (s, d) => s + d.unlocks),
      launches: launches,
      notifications: notifications,
      media: media,
      bytes: bytes,
      distinctApps: distinct,
      topApps: topApps,
      categories: categories,
      bestDay: bestDay,
      months: monthlySums(dayValues),
      weekdays: weekdayAverages(dayValues),
      hourly: hourly,
      longestSession: longest,
      topNotifier: (topNotifier?.$2 ?? 0) > 0 ? topNotifier : null,
      mostOpened: (mostOpened?.$2 ?? 0) > 0 ? mostOpened : null,
      achievementTiers: tiersThisYear,
      level: levelFor(ach.xp).$1,
    );
  }
}
