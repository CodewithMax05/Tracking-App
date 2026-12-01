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
  });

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
