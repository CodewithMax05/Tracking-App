import 'package:material_ui/material_ui.dart' show IconData, Icons;

import '../util/categories.dart';
import '../util/days.dart';
import '../util/format.dart';

/// So viel App-Zeit braucht ein Tag, damit er für die Serie zählt.
const streakMinimum = Duration(hours: 1);

/// Kennzahlen, aus denen die Erfolge berechnet werden. Wird von
/// `AchievementRepository` aus der Datenbank befüllt.
class AchievementInput {
  final Duration totalAppTime;
  final Duration bestDay;

  /// Längste Serie von Tagen hintereinander mit mindestens 1 h App-Zeit.
  final int bestStreak;
  final Duration longestSession;
  final int maxAppsPerDay;
  final int totalApps;

  /// Meiste App-Zeit an einem Tag in den Tageszeiten von "Rund um die Uhr"
  /// (gleiche Reihenfolge wie [dayCycleWindows])
  final List<Duration> bestWindows;
  final int maxNotificationsPerDay;
  final Duration totalMedia;

  /// Datenvolumen insgesamt (WLAN + mobil)
  final int totalBytes;

  /// Laufende Serie (Tage bis heute bzw. gestern, siehe [bestStreak]).
  final int currentStreak;

  /// App-Zeit heute (für "Serie heute geschafft?")
  final Duration todayAppTime;

  /// Heute per Serien-Schutz gesichert
  final bool todayFrozen;

  /// Längste Serie von Tagen hintereinander mit derselben App.
  final int bestAppStreak;
  final int maxLaunchesPerDay;

  /// Gesamtzeit pro Kategorie (aktiv + Medien), siehe AppCategory.
  final Map<int, Duration> categoryTime;

  /// Tage mit Nutzung insgesamt
  final int daysUsed;

  /// Tage, an denen die goldene Stunde mindestens 15 min genutzt wurde
  final int goldenHoursUsed;

  /// Scroll-Marathons insgesamt (Social Media ab 20 min am Stück)
  final int scrollMarathons;

  /// Meiste App-Zeit an einem Wochenende (Sa + So)
  final Duration bestWeekend;

  /// Meiste Kategorien an einem Tag (je mindestens 5 min)
  final int maxCategoriesPerDay;

  /// Teile aus dem Shop (gekauft oder freigeschaltet, ohne Booster)
  final int shopItemsOwned;

  const AchievementInput({
    this.totalAppTime = Duration.zero,
    this.bestDay = Duration.zero,
    this.bestStreak = 0,
    this.longestSession = Duration.zero,
    this.maxAppsPerDay = 0,
    this.totalApps = 0,
    this.bestWindows = const [],
    this.scrollMarathons = 0,
    this.maxNotificationsPerDay = 0,
    this.totalMedia = Duration.zero,
    this.totalBytes = 0,
    this.currentStreak = 0,
    this.todayAppTime = Duration.zero,
    this.todayFrozen = false,
    this.bestAppStreak = 0,
    this.maxLaunchesPerDay = 0,
    this.categoryTime = const {},
    this.daysUsed = 0,
    this.goldenHoursUsed = 0,
    this.bestWeekend = Duration.zero,
    this.maxCategoriesPerDay = 0,
    this.shopItemsOwned = 0,
  });
}

enum AchievementUnit { duration, count, days, bytes }

/// Ein Erfolg mit fünf Stufen (Bronze bis Diamant), manche mit einer
/// sechsten Stufe "Legende" für echte Langzeit-Ziele.
class AchievementDef {
  final String id;
  final String title;

  /// Beschreibung, `{}` wird durch das Ziel der nächsten Stufe ersetzt.
  final String description;
  final IconData icon;
  final AchievementUnit unit;

  /// Ziele der Stufen (Minuten, Anzahl, Tage oder Bytes, je nach [unit]).
  final List<int> tiers;
  final num Function(AchievementInput) value;

  /// Abschnitt auf der Erfolge-Seite.
  final String group;

  /// Optional: eigener Wert je Stufe (z. B. "Rund um die Uhr": Zeit in der
  /// Tageszeit der Stufe). Die Stufen werden dann der Reihe nach geschafft.
  final num Function(AchievementInput input, int tierIndex)? tierValue;

  /// Optional: eigene Beschreibung je Stufe (`{}` = Ziel der Stufe).
  final List<String>? tierDescriptions;

  const AchievementDef({
    required this.id,
    required this.title,
    required this.description,
    required this.icon,
    required this.unit,
    required this.tiers,
    required this.value,
    this.group = 'Allgemein',
    this.tierValue,
    this.tierDescriptions,
  });

  String format(num v) => switch (unit) {
    AchievementUnit.duration => formatCompact(Duration(minutes: v.floor())),
    AchievementUnit.count => '${v.floor()}',
    AchievementUnit.days => '${v.floor()} ${v.floor() == 1 ? 'Tag' : 'Tage'}',
    AchievementUnit.bytes => formatBytes(v.floor()),
  };

  String describe(int tierIndex) {
    final i = tierIndex.clamp(0, tiers.length - 1);
    return (tierDescriptions?[i] ?? description).replaceAll('{}', format(tiers[i]));
  }
}

/// Tageszeiten für "Rund um die Uhr", eine pro Stufe: (Name, von, bis Uhr,
/// Ziel in Minuten an einem Tag). Erst nachts, dann immer früher am Tag,
/// zuletzt mitten in der Nacht.
const dayCycleWindows = [
  ('Nachts', 22, 24, 60),
  ('Abends', 18, 22, 120),
  ('Nachmittags', 14, 18, 120),
  ('Mittags', 12, 14, 60),
  ('Früh', 8, 9, 45),
  ('Ganz früh', 1, 3, 60),
];

const tierNames = ['Bronze', 'Silber', 'Gold', 'Platin', 'Diamant', 'Legende'];

int _min(Duration d) => d.inMinutes;

Duration _window(AchievementInput i, int index) =>
    index < i.bestWindows.length ? i.bestWindows[index] : Duration.zero;

/// Alle Erfolge. Die App belohnt Nutzung: je mehr Zeit, desto mehr Erfolge.
final achievementDefs = <AchievementDef>[
  AchievementDef(
    id: 'screen_total',
    title: 'Bildschirm-Veteran',
    description: 'Insgesamt {} App-Zeit',
    icon: Icons.hourglass_full_rounded,
    unit: AchievementUnit.duration,
    tiers: const [60, 600, 3000, 12000, 60000, 120000],
    value: (i) => _min(i.totalAppTime),
  ),
  AchievementDef(
    id: 'best_day',
    title: 'Power-Tag',
    description: '{} App-Zeit an einem Tag',
    icon: Icons.bolt_rounded,
    unit: AchievementUnit.duration,
    tiers: const [180, 360, 540, 720, 900],
    value: (i) => _min(i.bestDay),
  ),
  AchievementDef(
    id: 'streak',
    title: 'Dranbleiber',
    description: '{} in Folge mindestens 1 h',
    icon: Icons.local_fire_department_rounded,
    unit: AchievementUnit.days,
    tiers: const [3, 7, 14, 30, 100, 365],
    value: (i) => i.bestStreak,
  ),
  AchievementDef(
    id: 'marathon',
    title: 'Marathon',
    description: 'Eine App {} am Stück',
    icon: Icons.directions_run_rounded,
    unit: AchievementUnit.duration,
    tiers: const [30, 60, 120, 240, 360],
    value: (i) => _min(i.longestSession),
  ),
  AchievementDef(
    id: 'explorer',
    title: 'Entdecker',
    description: '{} verschiedene Apps an einem Tag',
    icon: Icons.explore_rounded,
    unit: AchievementUnit.count,
    tiers: const [5, 10, 20, 30, 50],
    value: (i) => i.maxAppsPerDay,
  ),
  AchievementDef(
    id: 'collector',
    title: 'Sammler',
    description: '{} verschiedene Apps genutzt',
    icon: Icons.apps_rounded,
    unit: AchievementUnit.count,
    tiers: const [10, 25, 50, 100, 200, 300],
    value: (i) => i.totalApps,
  ),
  AchievementDef(
    id: 'day_cycle',
    title: 'Rund um die Uhr',
    description: '{}',
    icon: Icons.schedule_rounded,
    unit: AchievementUnit.duration,
    tiers: [for (final w in dayCycleWindows) w.$4],
    value: (i) => _min(_window(i, 0)),
    tierValue: (i, t) => _min(_window(i, t)),
    tierDescriptions: [
      for (final (name, from, to, _) in dayCycleWindows) '$name: {} zwischen $from und $to Uhr',
    ],
  ),
  AchievementDef(
    id: 'social',
    title: 'Gesellig',
    description: '{} Benachrichtigungen an einem Tag',
    icon: Icons.forum_rounded,
    unit: AchievementUnit.count,
    tiers: const [100, 250, 500, 1000, 2000],
    value: (i) => i.maxNotificationsPerDay,
  ),
  AchievementDef(
    id: 'media',
    title: 'Dauerbeschallung',
    description: 'Insgesamt {} Medien abgespielt',
    icon: Icons.headphones_rounded,
    unit: AchievementUnit.duration,
    tiers: const [60, 600, 3000, 12000, 30000, 60000],
    value: (i) => _min(i.totalMedia),
  ),
  AchievementDef(
    id: 'data_total',
    title: 'Datenhunger',
    description: 'Insgesamt {} Datenvolumen',
    icon: Icons.cloud_download_rounded,
    unit: AchievementUnit.bytes,
    tiers: const [1000000000, 10000000000, 50000000000, 100000000000, 500000000000, 1000000000000],
    value: (i) => i.totalBytes,
  ),
  AchievementDef(
    id: 'loyal',
    title: 'Stammgast',
    description: 'Dieselbe App {} in Folge',
    icon: Icons.favorite_rounded,
    unit: AchievementUnit.days,
    tiers: const [3, 7, 14, 30, 100, 365],
    value: (i) => i.bestAppStreak,
  ),
  AchievementDef(
    id: 'tapper',
    title: 'Dauertipper',
    description: '{} App-Öffnungen an einem Tag',
    icon: Icons.touch_app_rounded,
    unit: AchievementUnit.count,
    tiers: const [50, 100, 200, 400, 800],
    value: (i) => i.maxLaunchesPerDay,
  ),
  AchievementDef(
    id: 'days_used',
    title: 'Stammkunde',
    description: '{} mit Nutzung',
    icon: Icons.event_available_rounded,
    unit: AchievementUnit.days,
    tiers: const [7, 30, 100, 250, 365, 730],
    value: (i) => i.daysUsed,
  ),
  AchievementDef(
    id: 'golden',
    title: 'Goldgräber',
    description: '{}× in der goldenen Stunde aktiv (je 15 min)',
    icon: Icons.wb_sunny_rounded,
    unit: AchievementUnit.count,
    tiers: const [1, 5, 20, 50, 100],
    value: (i) => i.goldenHoursUsed,
  ),
  AchievementDef(
    id: 'scroll',
    title: 'Scroll-Marathon',
    description: '{}× 20 min am Stück in Social Media',
    icon: Icons.swipe_up_rounded,
    unit: AchievementUnit.count,
    tiers: const [1, 10, 25, 50, 100, 250],
    value: (i) => i.scrollMarathons,
  ),
  AchievementDef(
    id: 'weekend',
    title: 'Wochenend-Held',
    description: '{} App-Zeit an einem Wochenende',
    icon: Icons.weekend_rounded,
    unit: AchievementUnit.duration,
    tiers: const [240, 480, 720, 960, 1440],
    value: (i) => _min(i.bestWeekend),
  ),
  AchievementDef(
    id: 'allrounder',
    title: 'Allrounder',
    description: '{} Kategorien an einem Tag',
    icon: Icons.category_rounded,
    unit: AchievementUnit.count,
    tiers: const [3, 5, 7, 9, 11],
    value: (i) => i.maxCategoriesPerDay,
  ),
  AchievementDef(
    id: 'shopper',
    title: 'Sammlerstück',
    description: '{} Teile aus dem Shop',
    icon: Icons.inventory_2_rounded,
    unit: AchievementUnit.count,
    tiers: const [1, 3, 6, 10, 15],
    value: (i) => i.shopItemsOwned,
  ),
];

/// Erfolge pro Kategorie: Gesamtzeit in Apps dieser Kategorie.
const _categoryTiers = [60, 300, 1200, 3000, 12000, 30000]; // 1 h bis 200 h, Legende 500 h

AchievementDef _categoryDef(String id, String title, int category, IconData icon) => AchievementDef(
  id: id,
  title: title,
  description: '{} ${categoryName(category)}',
  icon: icon,
  unit: AchievementUnit.duration,
  tiers: _categoryTiers,
  value: (i) => _min(i.categoryTime[category] ?? Duration.zero),
  group: 'Kategorien',
);

final categoryAchievementDefs = <AchievementDef>[
  _categoryDef('cat_game', 'Gamer', AppCategory.game, Icons.sports_esports_rounded),
  _categoryDef('cat_video', 'Serienjunkie', AppCategory.video, Icons.movie_rounded),
  _categoryDef('cat_social', 'Influencer', AppCategory.social, Icons.groups_rounded),
  _categoryDef('cat_comm', 'Plaudertasche', AppCategory.communication, Icons.forum_rounded),
  _categoryDef('cat_audio', 'DJ', AppCategory.audio, Icons.headphones_rounded),
  _categoryDef('cat_browser', 'Surfer', AppCategory.browser, Icons.public_rounded),
  _categoryDef('cat_shopping', 'Shopaholic', AppCategory.shopping, Icons.shopping_bag_rounded),
  _categoryDef('cat_news', 'Nachrichten-Fuchs', AppCategory.news, Icons.newspaper_rounded),
  _categoryDef('cat_maps', 'Weltenbummler', AppCategory.maps, Icons.map_rounded),
  _categoryDef('cat_image', 'Fotograf', AppCategory.image, Icons.photo_camera_rounded),
  _categoryDef('cat_learn', 'Streber', AppCategory.education, Icons.school_rounded),
  _categoryDef('cat_health', 'Sportskanone', AppCategory.health, Icons.fitness_center_rounded),
];

/// Alle Erfolge (allgemeine und Kategorien).
List<AchievementDef> get allAchievementDefs => [...achievementDefs, ...categoryAchievementDefs];

/// Stand eines Erfolgs.
class AchievementProgress {
  final AchievementDef def;
  final num value;

  /// Erreichte Stufen (0 = noch keine, 5 bzw. 6 = alle).
  final int tier;

  /// Wert je Stufe, falls der Erfolg pro Stufe etwas anderes misst
  /// ([AchievementDef.tierValue]); sonst null = überall [value].
  final List<num>? tierValues;

  const AchievementProgress(this.def, this.value, this.tier, [this.tierValues]);

  bool get complete => tier >= def.tiers.length;

  /// Wert, der für die Stufe [index] (0-basiert) zählt.
  num valueAt(int index) =>
      tierValues == null ? value : tierValues![index.clamp(0, tierValues!.length - 1)];

  /// Fortschritt zur nächsten Stufe (0..1) als Wert / Ziel – passt zur
  /// Anzeige "1,2 GB / 5 GB". Bei "komplett" 1.
  double get fraction {
    if (complete) return 1;
    return (valueAt(tier) / def.tiers[tier]).clamp(0.0, 1.0).toDouble();
  }

  /// Was die Karte zeigt. Ist eine Stufe erreicht, aber noch nicht
  /// abgeholt ([highestOpenTier], 1-basiert, 0 = keine), bleibt sie stehen
  /// ("5 / 5"), bis man abholt; erst dann geht es mit der nächsten weiter
  /// ("6 / 10"). Gezählt wird trotzdem weiter ([value] bleibt echt).
  /// index = Stufe (0-basiert), goal = null bei "alles geschafft".
  ({int index, num value, num? goal, double fraction, bool ready}) shown(int highestOpenTier) {
    if (highestOpenTier > 0) {
      final goal = def.tiers[highestOpenTier - 1];
      final v = valueAt(highestOpenTier - 1);
      return (
        index: highestOpenTier - 1,
        value: v > goal ? goal : v,
        goal: goal,
        fraction: 1,
        ready: true,
      );
    }
    if (complete) return (index: tier, value: value, goal: null, fraction: 1, ready: false);
    return (
      index: tier,
      value: valueAt(tier),
      goal: def.tiers[tier],
      fraction: fraction,
      ready: false,
    );
  }
}

List<AchievementProgress> evaluateAchievements(AchievementInput input) => [
  for (final d in allAchievementDefs)
    () {
      final perTier = d.tierValue;
      if (perTier != null) {
        // Stufen der Reihe nach: jede misst ihren eigenen Wert
        final values = [for (var t = 0; t < d.tiers.length; t++) perTier(input, t)];
        var tier = 0;
        while (tier < d.tiers.length && values[tier] >= d.tiers[tier]) {
          tier++;
        }
        final shownValue = values[tier.clamp(0, d.tiers.length - 1)];
        return AchievementProgress(d, shownValue, tier, values);
      }
      final v = d.value(input);
      return AchievementProgress(d, v, d.tiers.where((t) => v >= t).length);
    }(),
];

/// Erfahrungspunkte: 1 pro Minute App-Zeit, 50 pro abgeholter Erfolgsstufe,
/// dazu [boostMinutes] (App-Zeit während eines XP-Boosters zählt doppelt).
int experience(AchievementInput input, int claimedTiers, {int boostMinutes = 0}) =>
    input.totalAppTime.inMinutes + 50 * claimedTiers + boostMinutes;

/// XP, ab denen [level] erreicht ist: Level 2 ab 100, 3 ab 300, 4 ab 600, ...
int xpForLevel(int level) => 50 * level * (level - 1);

/// Höchstes Level (495.000 XP). XP zählen danach weiter, das Level bleibt
/// und wird als "MAX" angezeigt.
const maxLevel = 100;

/// (Level, XP im Level, XP bis zum nächsten Level)
(int, int, int) levelFor(int xp) {
  var level = 1;
  while (level < maxLevel && xp >= xpForLevel(level + 1)) {
    level++;
  }
  // Ganz oben: kein nächstes Level mehr (needed = 0)
  if (level >= maxLevel) return (maxLevel, xp - xpForLevel(maxLevel), 0);
  return (level, xp - xpForLevel(level), xpForLevel(level + 1) - xpForLevel(level));
}

/// Längste Folge aufeinanderfolgender Kalendertage.
int longestRun(Iterable<int> dayKeys) {
  final days = dayKeys.toSet().toList()..sort();
  var best = 0, run = 0;
  DateTime? prev;
  for (final k in days) {
    final d = fromDayKey(k);
    run = (prev != null && addDays(prev, 1) == d) ? run + 1 : 1;
    if (run > best) best = run;
    prev = d;
  }
  return best;
}
