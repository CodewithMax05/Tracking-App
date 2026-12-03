import 'package:material_ui/material_ui.dart' show IconData, Icons;

/// Nutzungstyp für den Jahresrückblick, abgeleitet von der Tageszeit, zu der
/// man das Handy am meisten nutzt.
class UsageType {
  final String name;
  final String text;
  final IconData icon;

  const UsageType(this.name, this.text, this.icon);
}

/// Typ aus der Verteilung über die 24 Stunden.
UsageType usageTypeFor(List<Duration> hourly) {
  Duration sum(int from, int to) {
    var s = Duration.zero;
    for (var h = from; h < to; h++) {
      s += hourly[h % 24];
    }
    return s;
  }

  final buckets = <(UsageType, Duration)>[
    (
      const UsageType('Nachteule', 'Wenn andere schlafen, bist du online.', Icons.nightlight_round),
      sum(22, 28), // 22–4 Uhr
    ),
    (
      const UsageType(
        'Frühaufsteher',
        'Dein Tag startet mit dem Handy in der Hand.',
        Icons.wb_twilight_rounded,
      ),
      sum(4, 9),
    ),
    (
      const UsageType(
        'Tagaktiv',
        'Mittags und nachmittags läuft bei dir am meisten.',
        Icons.wb_sunny_rounded,
      ),
      sum(9, 17),
    ),
    (
      const UsageType(
        'Feierabend-Profi',
        'Abends gehört das Handy ganz dir.',
        Icons.weekend_rounded,
      ),
      sum(17, 22),
    ),
  ];
  // Nach Zeit pro Stunde vergleichen, damit lange Zeitfenster nicht gewinnen
  const lengths = [6, 5, 8, 5];
  var best = 0;
  for (var i = 1; i < buckets.length; i++) {
    if (buckets[i].$2.inSeconds / lengths[i] > buckets[best].$2.inSeconds / lengths[best]) best = i;
  }
  return buckets[best].$1;
}

/// Durchschnitt pro Wochentag (Index 0 = Montag) über Tage mit Daten.
List<Duration> weekdayAverages(Iterable<(DateTime, Duration)> days) {
  final sums = List.filled(7, Duration.zero);
  final counts = List.filled(7, 0);
  for (final (d, v) in days) {
    if (v == Duration.zero) continue;
    sums[d.weekday - 1] += v;
    counts[d.weekday - 1]++;
  }
  return [for (var i = 0; i < 7; i++) counts[i] == 0 ? Duration.zero : sums[i] ~/ counts[i]];
}

int indexOfMax(List<Duration> values) {
  var best = 0;
  for (var i = 1; i < values.length; i++) {
    if (values[i] > values[best]) best = i;
  }
  return best;
}

/// Alles für den Jahresrückblick.
class YearReview {
  final int year;
  final DateTime? firstDay;
  final DateTime? lastDay;
  final int daysWithData;
  final Duration total;
  final Duration screenOn;
  final int unlocks;
  final int launches;
  final int notifications;
  final Duration media;
  final int bytes;
  final int distinctApps;

  /// (Paket, aktive Zeit), größte zuerst
  final List<(String, Duration)> topApps;

  /// (Kategorie, Zeit), größte zuerst
  final List<(int, Duration)> categories;
  final (DateTime, Duration)? bestDay;
  final List<Duration> months;
  final List<Duration> weekdays;
  final List<Duration> hourly;
  final (String, Duration)? longestSession;
  final (String, int)? topNotifier;
  final (String, int)? mostOpened;
  final int achievementTiers;
  final int level;

  /// App-Namen zum Zeitpunkt des Speicherns (falls eine App später
  /// deinstalliert wird)
  final Map<String, String> labels;

  /// Wann der Rückblick dauerhaft gespeichert wurde (null = live berechnet)
  final DateTime? savedAt;

  const YearReview({
    required this.year,
    this.firstDay,
    this.lastDay,
    this.daysWithData = 0,
    this.total = Duration.zero,
    this.screenOn = Duration.zero,
    this.unlocks = 0,
    this.launches = 0,
    this.notifications = 0,
    this.media = Duration.zero,
    this.bytes = 0,
    this.distinctApps = 0,
    this.topApps = const [],
    this.categories = const [],
    this.bestDay,
    this.months = const [],
    this.weekdays = const [],
    this.hourly = const [],
    this.longestSession,
    this.topNotifier,
    this.mostOpened,
    this.achievementTiers = 0,
    this.level = 1,
    this.labels = const {},
    this.savedAt,
  });

  /// Als JSON zum dauerhaften Speichern (Meta `yearReview:<jahr>`).
  Map<String, Object?> toJson({required DateTime savedAt}) {
    String? day(DateTime? d) => d == null
        ? null
        : '${d.year}-${d.month.toString().padLeft(2, '0')}-${d.day.toString().padLeft(2, '0')}';
    List<int> ms(List<Duration> l) => [for (final d in l) d.inMilliseconds];
    return {
      'v': 1,
      'year': year,
      'firstDay': day(firstDay),
      'lastDay': day(lastDay),
      'daysWithData': daysWithData,
      'total': total.inMilliseconds,
      'screenOn': screenOn.inMilliseconds,
      'unlocks': unlocks,
      'launches': launches,
      'notifications': notifications,
      'media': media.inMilliseconds,
      'bytes': bytes,
      'distinctApps': distinctApps,
      'topApps': [for (final (p, d) in topApps) [p, d.inMilliseconds]],
      'categories': [for (final (c, d) in categories) [c, d.inMilliseconds]],
      'bestDay': bestDay == null ? null : [day(bestDay!.$1), bestDay!.$2.inMilliseconds],
      'months': ms(months),
      'weekdays': ms(weekdays),
      'hourly': ms(hourly),
      'longestSession': longestSession == null
          ? null
          : [longestSession!.$1, longestSession!.$2.inMilliseconds],
      'topNotifier': topNotifier == null ? null : [topNotifier!.$1, topNotifier!.$2],
      'mostOpened': mostOpened == null ? null : [mostOpened!.$1, mostOpened!.$2],
      'achievementTiers': achievementTiers,
      'level': level,
      'labels': labels,
      'savedAt': savedAt.millisecondsSinceEpoch,
    };
  }

  factory YearReview.fromJson(Map<String, Object?> j) {
    DateTime? day(Object? s) => s == null ? null : DateTime.parse(s as String);
    Duration ms(Object? v) => Duration(milliseconds: (v as num?)?.toInt() ?? 0);
    // Feste Länge (24 Stunden, 12 Monate, 7 Tage), auch bei unvollständig
    // gespeicherten Daten, sonst stürzt die Auswertung ab
    List<Duration> list(Object? l, int n) {
      final v = [for (final x in (l as List? ?? const [])) ms(x)];
      return [for (var i = 0; i < n; i++) i < v.length ? v[i] : Duration.zero];
    }
    List<Object?>? pair(Object? v) => v as List<Object?>?;
    final best = pair(j['bestDay']);
    final longest = pair(j['longestSession']);
    final notifier = pair(j['topNotifier']);
    final opened = pair(j['mostOpened']);
    return YearReview(
      year: j['year'] as int,
      firstDay: day(j['firstDay']),
      lastDay: day(j['lastDay']),
      daysWithData: j['daysWithData'] as int? ?? 0,
      total: ms(j['total']),
      screenOn: ms(j['screenOn']),
      unlocks: j['unlocks'] as int? ?? 0,
      launches: j['launches'] as int? ?? 0,
      notifications: j['notifications'] as int? ?? 0,
      media: ms(j['media']),
      bytes: j['bytes'] as int? ?? 0,
      distinctApps: j['distinctApps'] as int? ?? 0,
      topApps: [
        for (final e in (j['topApps'] as List? ?? const []).cast<List<Object?>>())
          (e[0] as String, ms(e[1])),
      ],
      categories: [
        for (final e in (j['categories'] as List? ?? const []).cast<List<Object?>>())
          (e[0] as int, ms(e[1])),
      ],
      bestDay: best == null ? null : (day(best[0])!, ms(best[1])),
      months: list(j['months'], 12),
      weekdays: list(j['weekdays'], 7),
      hourly: list(j['hourly'], 24),
      longestSession: longest == null ? null : (longest[0] as String, ms(longest[1])),
      topNotifier: notifier == null ? null : (notifier[0] as String, notifier[1] as int),
      mostOpened: opened == null ? null : (opened[0] as String, opened[1] as int),
      achievementTiers: j['achievementTiers'] as int? ?? 0,
      level: j['level'] as int? ?? 1,
      labels: (j['labels'] as Map? ?? const {}).cast<String, String>(),
      savedAt: j['savedAt'] == null
          ? null
          : DateTime.fromMillisecondsSinceEpoch((j['savedAt'] as num).toInt()),
    );
  }

  bool get isEmpty => total == Duration.zero;
  Duration get avgPerDay => daysWithData == 0 ? Duration.zero : total ~/ daysWithData;
  int get peakHour => indexOfMax(hourly);
  int get bestMonth => indexOfMax(months);
  int get bestWeekday => indexOfMax(weekdays);
  UsageType get type => usageTypeFor(hourly);

  /// Die Gesamtzeit als anschaulicher Vergleich.
  String get comparison {
    final h = total.inMinutes / 60;
    if (h >= 48) {
      return 'Das sind ${(h / 24).toStringAsFixed(1).replaceAll('.', ',')} Tage am Stück.';
    }
    final films = (h / 2).floor();
    if (films >= 2) return 'Damit hättest du $films Filme schauen können.';
    if (films == 1) return 'Das ist mehr als ein ganzer Spielfilm.';
    return 'Ein guter Anfang. Da geht noch mehr!';
  }
}
