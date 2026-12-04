import 'package:material_ui/material_ui.dart' show IconData, Icons;
import 'package:usage_collector/usage_collector.dart';

import '../usage/session_builder.dart';
import '../util/categories.dart';
import '../util/days.dart';
import '../util/format.dart';
import 'database.dart';

/// Cookies pro geschaffter Tagesaufgabe und Bonus für alle drei.
const questReward = 20;
const questBonus = 30;

/// Eine Tagesaufgabe mit Fortschritt.
class Quest {
  final String id;
  final String title;
  final IconData icon;

  /// Ziel und aktueller Wert (Minuten oder Anzahl, siehe [minutes])
  final int target;
  final int value;
  final bool minutes;

  /// Schon abgeholt?
  final bool claimed;

  const Quest(
    this.id,
    this.title,
    this.icon,
    this.target,
    this.value, {
    this.minutes = false,
    this.claimed = false,
  });

  bool get done => value >= target;
  double get fraction => target == 0 ? 1 : (value / target).clamp(0.0, 1.0);

  String get progress => minutes
      ? '${formatCompact(Duration(minutes: value.clamp(0, target)))} / '
            '${formatCompact(Duration(minutes: target))}'
      : '${value.clamp(0, target)} / $target';
}

/// Die drei Aufgaben eines Tages.
class QuestDay {
  final int dayKey;
  final List<Quest> quests;
  final bool bonusClaimed;

  const QuestDay(this.dayKey, this.quests, {this.bonusClaimed = false});

  bool get allDone => quests.isNotEmpty && quests.every((q) => q.done);

  /// Was gerade abgeholt werden kann (Cookies)
  int get claimable =>
      quests.where((q) => q.done && !q.claimed).length * questReward +
      (allDone && !bonusClaimed ? questBonus : 0);
}

/// Alle möglichen Aufgaben; pro Tag werden drei davon fest ausgewählt.
/// Nur Aufgaben, die man den ganzen Tag über schaffen kann (keine
/// Uhrzeiten wie "vor 9 Uhr" oder "in der goldenen Stunde").
const _pool = [
  'time',
  'apps',
  'launches',
  'marathon',
  'categories',
  'notifications',
  'unlocks',
  'favorite',
  'sessions',
];

/// Welche drei Aufgaben es an [day] gibt (für jeden Tag fest, damit App
/// und Hintergrund-Job dasselbe sehen). "time" ist immer dabei.
List<String> questIdsOf(DateTime day) {
  var h = (dayKey(day) * 2246822519) & 0xffffffff;
  final rest = [..._pool.skip(1)];
  final out = ['time'];
  while (out.length < 3) {
    h = (h * 1103515245 + 12345) & 0x7fffffff;
    out.add(rest.removeAt(h % rest.length));
  }
  return out;
}

/// Tagesaufgaben für [day] mit aktuellem Stand.
Future<QuestDay> loadQuests(AppDatabase db, DateTime day) async {
  final start = dayStart(day);
  final key = dayKey(start);
  final launchers = await db.launcherPackages();
  final stat = await db.dailyStat(key);
  final apps = [
    for (final a in await db.dailyAppStatsOf(key))
      if (!launchers.contains(a.packageName)) a,
  ];
  final infos = await db.appInfos();
  final choices = await db.categoryChoicesMap();
  final spans = [
    for (final s in await db.sessionsOf(key))
      if (s.type == SessionType.active.index && !launchers.contains(s.packageName))
        TimeSpan(
          DateTime.fromMillisecondsSinceEpoch(s.start),
          DateTime.fromMillisecondsSinceEpoch(s.end),
        ),
  ];

  // Zeit-Ziel passt sich an: etwas mehr als der Schnitt der 7 Tage davor
  final before = (await db.dailyStatsBetween(
    dayKey(addDays(start, -7)),
    key,
  )).where((d) => d.appTimeMs > 0).toList();
  final avgMin = before.isEmpty
      ? 120
      : before.fold(0, (s, d) => s + d.appTimeMs) ~/ before.length ~/ 60000;
  final timeTarget = before.isEmpty ? 120 : ((avgMin * 1.1) / 30).ceil().clamp(2, 20) * 30;

  final claimed = await db.questRefs(key);
  final categories = {
    for (final a in apps)
      if (a.activeMs >= const Duration(minutes: 5).inMilliseconds)
        resolveCategory(a.packageName, infos[a.packageName], userChoice: choices[a.packageName]),
  }..removeAll({AppCategory.unknown, AppCategory.system});

  Quest build(String id) {
    final c = claimed.contains(id);
    return switch (id) {
      'time' => Quest(
        id,
        '${formatCompact(Duration(minutes: timeTarget))} App-Zeit',
        Icons.timer_rounded,
        timeTarget,
        (stat?.appTimeMs ?? 0) ~/ 60000,
        minutes: true,
        claimed: c,
      ),
      'apps' => Quest(
        id,
        '6 verschiedene Apps nutzen',
        Icons.apps_rounded,
        6,
        apps.where((a) => a.activeMs >= 60000).length,
        claimed: c,
      ),
      'launches' => Quest(
        id,
        '40 App-Öffnungen',
        Icons.touch_app_rounded,
        40,
        apps.fold(0, (s, a) => s + a.launches),
        claimed: c,
      ),
      'marathon' => Quest(
        id,
        'Eine App 45 min am Stück',
        Icons.directions_run_rounded,
        45,
        (stat?.longestSessionMs ?? 0) ~/ 60000,
        minutes: true,
        claimed: c,
      ),
      'unlocks' => Quest(
        id,
        '20× entsperren',
        Icons.lock_open_rounded,
        20,
        stat?.unlocks ?? 0,
        claimed: c,
      ),
      'favorite' => Quest(
        id,
        'Eine App insgesamt 1 h',
        Icons.favorite_rounded,
        60,
        apps.fold(0, (m, a) => a.activeMs > m ? a.activeMs : m) ~/ 60000,
        minutes: true,
        claimed: c,
      ),
      'sessions' => Quest(
        id,
        '15 App-Sitzungen (je mind. 1 min)',
        Icons.layers_rounded,
        15,
        spans.where((s) => s.duration >= const Duration(minutes: 1)).length,
        claimed: c,
      ),
      'categories' => Quest(
        id,
        'Apps aus 3 Kategorien (je 5 min)',
        Icons.category_rounded,
        3,
        categories.length,
        claimed: c,
      ),
      _ => Quest(
        id,
        '30 Benachrichtigungen bekommen',
        Icons.notifications_active_rounded,
        30,
        apps.fold(0, (s, a) => s + a.notifications),
        claimed: c,
      ),
    };
  }

  return QuestDay(key, [
    for (final id in questIdsOf(start)) build(id),
  ], bonusClaimed: claimed.contains('all'));
}

/// Eine geschaffte Aufgabe abholen ([id] = "all" für den Bonus). Gibt die
/// Cookies zurück (0 = nicht geschafft oder schon abgeholt).
Future<int> claimQuest(AppDatabase db, DateTime day, String id, DateTime now) async {
  final q = await loadQuests(db, day);
  final key = q.dayKey;
  if (id == 'all') {
    if (!q.allDone) return 0;
    return await db.addCookiesOnce('quest:$key:all', questBonus, 'Alle Tagesaufgaben', now)
        ? questBonus
        : 0;
  }
  final quest = q.quests.where((x) => x.id == id).firstOrNull;
  if (quest == null || !quest.done) return 0;
  return await db.addCookiesOnce('quest:$key:$id', questReward, 'Tagesaufgabe: ${quest.title}', now)
      ? questReward
      : 0;
}

/// Nach jeder Sammlung: Bescheid geben, wenn eine Aufgabe geschafft ist,
/// und geschaffte, aber nicht abgeholte Aufgaben von gestern gutschreiben
/// (damit nichts verfällt, nur weil die App nicht offen war).
Future<void> checkQuests(AppDatabase db, UsageCollector collector, DateTime now) async {
  final yesterday = addDays(dayStart(now), -1);
  for (final q in (await loadQuests(db, yesterday)).quests) {
    if (q.done) await claimQuest(db, yesterday, q.id, now);
  }
  await claimQuest(db, yesterday, 'all', now);

  final today = await loadQuests(db, now);
  final done = today.quests.where((q) => q.done).length;
  final metaKey = 'questsNotified:${today.dayKey}';
  final notified = int.tryParse(await db.getMeta(metaKey) ?? '') ?? 0;
  if (done <= notified) return;
  await db.setMeta(metaKey, '$done');
  final last = today.quests.lastWhere((q) => q.done);
  try {
    await collector.showNotification(
      0x51535431,
      done == 3 ? '✅ Alle Tagesaufgaben geschafft!' : '✅ Tagesaufgabe geschafft ($done von 3)',
      done == 3
          ? 'Hol dir ${today.claimable} 🍪 ab, inklusive Bonus.'
          : '${last.title} · +$questReward 🍪 zum Abholen',
      channel: 'rewards',
      color: 0xFF3FB3A4,
      badge: '✅',
      tab: 'achievements',
    );
  } catch (_) {
    // Benachrichtigungen sind optional
  }
}
