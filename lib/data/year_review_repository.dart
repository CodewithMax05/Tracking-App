import 'dart:convert';

import 'package:usage_collector/usage_collector.dart';

import '../usage/achievements.dart';
import '../usage/period_stats.dart';
import '../usage/session_builder.dart';
import '../usage/year_review.dart';
import '../util/categories.dart';
import '../util/days.dart';
import 'achievement_repository.dart';
import 'database.dart';

/// Meta-Schlüssel für den dauerhaft gespeicherten Rückblick eines Jahres.
String yearReviewKey(int year) => 'yearReview:$year';

/// Meta-Schlüssel: fertiger Rückblick wurde angesehen (Markierung weg).
String yearReviewSeenKey(int year) => 'yearReviewSeen:$year';

/// Ab wann der Rückblick eines Jahres verfügbar ist: 1. Dezember. Bis
/// Silvester wird er live berechnet und wächst mit, danach bleibt er
/// dauerhaft gespeichert.
DateTime reviewAvailableFrom(int year) => DateTime(year, 12);

/// Sammelt die Daten für den Jahresrückblick eines Jahres.
class YearReviewRepository {
  final AppDatabase db;

  YearReviewRepository(this.db);

  /// Gespeicherter Rückblick (abgeschlossenes Jahr) oder live berechnet.
  Future<YearReview> load(int year) async {
    final saved = await db.getMeta(yearReviewKey(year));
    if (saved != null && saved != 'none') {
      try {
        return YearReview.fromJson(jsonDecode(saved) as Map<String, Object?>);
      } catch (_) {
        // Beschädigt: live berechnen
      }
    }
    return compute(year);
  }

  /// Rückblick eines abgeschlossenen Jahres einmalig dauerhaft speichern.
  /// Gibt den gespeicherten Rückblick zurück (null = schon gespeichert
  /// oder keine Daten).
  Future<YearReview?> saveYear(int year, DateTime now) async {
    if (await db.getMeta(yearReviewKey(year)) != null) return null;
    final review = await compute(year);
    if (review.isEmpty) {
      await db.setMeta(yearReviewKey(year), 'none');
      return null;
    }
    await db.setMeta(yearReviewKey(year), jsonEncode(review.toJson(savedAt: now)));
    return review;
  }

  /// Aus den gespeicherten Tages- und Sitzungsdaten berechnen.
  Future<YearReview> compute(int year) async {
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

    // App-Namen merken (falls eine App später deinstalliert wird)
    final labels = <String, String>{
      for (final pkg in [
        ...topApps.take(5).map((a) => a.$1),
        ?longest?.$1,
        ?topNotifier?.$1,
        ?mostOpened?.$1,
      ])
        pkg: ?infos[pkg]?.label,
    };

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
      labels: labels,
    );
  }
}

/// Nach jeder Sammlung: Am 1. Dezember Bescheid geben, dass der Rückblick
/// da ist. Nach Silvester den Rückblick des alten Jahres dauerhaft
/// speichern (die erste Sammlung im neuen Jahr hat den 31.12. komplett).
Future<void> yearReviewTasks(AppDatabase db, UsageCollector collector, DateTime now) async {
  final repo = YearReviewRepository(db);
  final finished = await repo.saveYear(now.year - 1, now);
  if (finished != null) {
    await _notify(
      collector,
      0x4a524231,
      '🎉 Dein Jahr ${finished.year} ist komplett',
      'Dein Jahresrückblick ist fertig und bleibt dauerhaft gespeichert.',
      finished.year,
    );
  }
  if (!now.isBefore(reviewAvailableFrom(now.year))) {
    final key = 'yearReviewOpen:${now.year}';
    if (await db.getMeta(key) != null) return;
    final days = await db.dailyStatsBetween(dayKey(DateTime(now.year)), dayKey(now) + 1);
    if (!days.any((d) => d.appTimeMs > 0)) return;
    await db.setMeta(key, '1');
    await _notify(
      collector,
      0x4a524230,
      '🎁 Dein Jahresrückblick ${now.year} ist da',
      'Top-Apps, Rekordtag und dein Nutzungstyp. Er wächst bis Silvester mit.',
      now.year,
    );
  }
}

Future<void> _notify(UsageCollector c, int id, String title, String text, int year) async {
  try {
    await c.showNotification(
      id,
      title,
      text,
      channel: 'rewards',
      color: 0xFF2F5D8A,
      badge: '🎁',
      tab: 'review:$year',
    );
  } catch (_) {
    // Benachrichtigungen sind optional
  }
}
