import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/database.dart' show totalLimitKey;
import '../ui/app_icon.dart';
import '../ui/charts.dart';
import '../ui/cookie_chip.dart';
import '../ui/glass.dart';
import '../ui/period_header.dart';
import '../ui/period_strip.dart';
import '../ui/responsive.dart';
import '../ui/shapes.dart';
import '../ui/theme.dart';
import '../usage/period.dart';
import '../usage/period_stats.dart';
import '../util/categories.dart';
import '../util/format.dart';
import 'app_detail_screen.dart';
import '../ui/coach_tour.dart';
import 'year_review_screen.dart';

/// Übersicht (M3): Gesamtzeit, Verlauf, Zeitstrahl, Top-Apps, Kategorien.
class DashboardScreen extends StatefulWidget {
  final AppState state;
  final VoidCallback onShowAllApps;

  const DashboardScreen({super.key, required this.state, required this.onShowAllApps});

  @override
  State<DashboardScreen> createState() => _DashboardScreenState();
}

class _DashboardScreenState extends State<DashboardScreen> {
  /// Angetippter Balken im Verlauf (Stunde oder Tag).
  int? _selected;
  Period? _selectedFor;

  AppState get state => widget.state;

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final data = state.data;
        if (_selectedFor != state.period) _selected = null;
        return PeriodSwipe(
          state: state,
          child: RefreshIndicator(
            onRefresh: state.refresh,
            edgeOffset: MediaQuery.paddingOf(context).top,
            child: CustomScrollView(
              physics: const AlwaysScrollableScrollPhysics(),
              slivers: [
                SliverSafeArea(
                  bottom: false,
                  sliver: SliverToBoxAdapter(
                    child: KeyedSubtree(
                      key: TourTargets.period,
                      child: PeriodHeader(state: state, reviewMarks: true),
                    ),
                  ),
                ),
                if (data == null)
                  const SliverFillRemaining(child: Center(child: CircularProgressIndicator()))
                else
                  SliverPadding(
                    padding: EdgeInsets.fromLTRB(16, 16, 16, bottomSpace(context)),
                    sliver: SliverToBoxAdapter(child: _cards(context, data)),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }

  /// Hochkant untereinander, quer / auf Tablets in zwei Spalten.
  Widget _cards(BuildContext context, PeriodData data) {
    // Im Dezember steht der Jahresrückblick ganz oben, egal welcher
    // Zeitraum gewählt ist
    final featured = featuredReviewYear(reviewClock(), state.dayTotals);
    final featuredCard = featured == null
        ? null
        : YearReviewTeaser(state: state, year: featured, featured: true);
    if (data.isEmpty) {
      // Fertiger Rückblick eines alten Jahres bleibt erreichbar
      final savedReview =
          data.period.kind == PeriodKind.year && data.period.start.year == state.newReviewYear;
      return Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          if (featuredCard != null) ...[featuredCard, const SizedBox(height: 12)],
          if (savedReview) ...[
            YearReviewTeaser(state: state, year: data.period.start.year),
            const SizedBox(height: 12),
          ],
          _emptyCard(context),
        ],
      );
    }
    final visibleApps = data.apps.where((a) => !state.isLauncher(a.package)).toList();
    return TwoColumns(
      left: [
        ?featuredCard,
        if (state.goldenNow) _goldenCard(context),
        KeyedSubtree(key: TourTargets.hero, child: _heroCard(context, data, visibleApps)),
        if (data.period.kind == PeriodKind.year && data.period.start.year != featured)
          YearReviewTeaser(state: state, year: data.period.start.year),
        _chartCard(context, data),
        if (data.period.kind == PeriodKind.day && (data.sessions?.isNotEmpty ?? false))
          _timelineCard(context, data),
        if (data.period.kind == PeriodKind.day && (data.sessions?.isNotEmpty ?? false))
          _dayFactsCard(context, data),
      ],
      right: [
        if (visibleApps.any((a) => a.active > Duration.zero)) _topAppsCard(context, visibleApps),
        _activeVsBackgroundCard(context, data, visibleApps),
        if (data.notifications > 0) _notificationsCard(context, data),
        if (data.networkTotal > 0) _networkCard(context, data),
        if (visibleApps.any((a) => a.active > Duration.zero)) _categoriesCard(context, visibleApps),
      ],
    );
  }

  Widget _title(BuildContext context, String text, {Widget? trailing}) {
    final theme = Theme.of(context);
    return Padding(
      padding: const EdgeInsets.only(bottom: 12),
      child: Row(
        children: [
          Expanded(child: Text(text, style: theme.textTheme.titleLarge)),
          ?trailing,
        ],
      ),
    );
  }

  /// Hinweis, solange die goldene Stunde läuft (doppelte Cookies)
  Widget _goldenCard(BuildContext context) {
    final theme = Theme.of(context);
    final until = state.goldenUntil ?? DateTime.now();
    final left = until.difference(DateTime.now()).inMinutes + 1;
    return GlassPanel(
      tint: cookieGold,
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      child: Row(
        children: [
          const Text('✨', style: TextStyle(fontSize: 30)),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Goldene Stunde!',
                  style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w800),
                ),
                Text(
                  'Noch $left min doppelte Cookies für jede Minute App-Zeit.',
                  style: theme.textTheme.bodySmall,
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }

  Widget _emptyCard(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return GlassPanel(
      padding: const EdgeInsets.all(28),
      child: Column(
        children: [
          CookieBadge(
            color: c.secondaryContainer,
            size: 88,
            child: Icon(Icons.hourglass_empty_rounded, size: 36, color: c.onSecondaryContainer),
          ),
          const SizedBox(height: 16),
          Text('Noch keine Daten', style: theme.textTheme.titleLarge),
          const SizedBox(height: 4),
          Text(
            'Für diesen Zeitraum ist nichts gespeichert. Android hält Nutzungsdaten '
            'nur wenige Tage vor – ältere Tage gibt es erst, wenn die App länger läuft.',
            textAlign: TextAlign.center,
            style: theme.textTheme.bodyMedium!.copyWith(color: c.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _heroCard(BuildContext context, PeriodData data, List<AppTotal> apps) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final isDay = data.period.kind == PeriodKind.day;
    final change = data.change;
    final launches = apps.fold(0, (s, a) => s + a.launches);

    return GlassPanel(
      padding: const EdgeInsets.fromLTRB(24, 22, 20, 20),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text(
                      isDay ? 'App-Zeit' : 'App-Zeit gesamt',
                      style: theme.textTheme.labelLarge!.copyWith(color: c.onSurfaceVariant),
                    ),
                    const SizedBox(height: 8),
                    BigDuration(data.appTime, color: c.onSurface),
                    if (_isRecord(data)) ...[
                      const SizedBox(height: 10),
                      Chip(
                        avatar: Icon(
                          Icons.emoji_events_rounded,
                          size: 18,
                          color: c.onTertiaryContainer,
                        ),
                        label: const Text('Neuer Tagesrekord!'),
                        backgroundColor: c.tertiaryContainer,
                        labelStyle: TextStyle(
                          color: c.onTertiaryContainer,
                          fontWeight: FontWeight.w800,
                        ),
                        side: BorderSide.none,
                        shape: const StadiumBorder(),
                      ),
                    ],
                    if (!isDay) ...[
                      const SizedBox(height: 8),
                      Text(
                        'Ø ${formatCompact(data.avgPerDay)} pro Tag'
                        '${data.avgExcludesToday ? ' (ohne heute)' : ''}',
                        style: theme.textTheme.titleMedium!.copyWith(color: c.primary),
                      ),
                    ],
                  ],
                ),
              ),
              if (change != null) _changeBadge(context, change, isDay),
            ],
          ),
          const SizedBox(height: 20),
          Row(
            children: [
              _miniStat(
                context,
                Icons.smartphone_rounded,
                formatCompact(data.screenOn),
                'Bildschirm an',
              ),
              _miniStat(context, Icons.lock_open_rounded, '${data.unlocks}', 'Entsperrt'),
              _miniStat(context, Icons.touch_app_rounded, '$launches', 'App-Öffnungen'),
            ],
          ),
          ..._screenWithoutApp(context, data),
          ..._totalLimit(context, data),
        ],
      ),
    );
  }

  /// Erklärt den Unterschied zwischen "Bildschirm an" und App-Zeit.
  List<Widget> _screenWithoutApp(BuildContext context, PeriodData data) {
    final rest = data.screenOn - data.appTime;
    if (rest < const Duration(minutes: 5)) return const [];
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final launcher = data.apps
        .where((a) => state.isLauncher(a.package))
        .fold(Duration.zero, (s, a) => s + a.active);
    final other = rest - launcher;
    return [
      const SizedBox(height: 12),
      InkWell(
        borderRadius: BorderRadius.circular(12),
        onTap: () => showModalBottomSheet<void>(
          context: context,
          showDragHandle: true,
          isScrollControlled: true,
          constraints: BoxConstraints(maxHeight: MediaQuery.sizeOf(context).height * 0.85),
          builder: (context) => SafeArea(
            child: SingleChildScrollView(
              padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Bildschirm an, aber keine App', style: theme.textTheme.titleLarge),
                  const SizedBox(height: 8),
                  Text(
                    '"Bildschirm an" zählt jede Sekunde, in der das Display leuchtet. '
                    '"App-Zeit" zählt nur, wenn eine App im Vordergrund ist. Der Rest ist:',
                    style: theme.textTheme.bodyMedium,
                  ),
                  const SizedBox(height: 12),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.home_rounded),
                    title: const Text('Startbildschirm'),
                    trailing: Text(formatCompact(launcher), style: theme.textTheme.titleSmall),
                  ),
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: const Icon(Icons.lock_clock_rounded),
                    title: const Text(
                      'Sperrbildschirm, Benachrichtigungsleiste, App-Wechsel, Leerlauf',
                    ),
                    trailing: Text(
                      formatCompact(other.isNegative ? Duration.zero : other),
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  Text(
                    'Im Emulator ist der Anteil meist hoch, weil sich das Display dort nie von selbst ausschaltet.',
                    style: theme.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant),
                  ),
                ],
              ),
            ),
          ),
        ),
        child: Padding(
          padding: const EdgeInsets.symmetric(vertical: 4),
          child: Row(
            children: [
              Icon(Icons.info_outline_rounded, size: 18, color: c.onSurfaceVariant),
              const SizedBox(width: 6),
              Expanded(
                child: Text(
                  '${formatCompact(rest)} Bildschirm an ohne App',
                  style: theme.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant),
                ),
              ),
              Icon(Icons.chevron_right_rounded, size: 18, color: c.onSurfaceVariant),
            ],
          ),
        ),
      ),
    ];
  }

  /// Fortschritt zum Gesamtlimit (nur in der Tagesansicht von heute).
  List<Widget> _totalLimit(BuildContext context, PeriodData data) {
    final minutes = state.limits[totalLimitKey];
    if (minutes == null ||
        data.period.kind != PeriodKind.day ||
        !data.period.contains(DateTime.now())) {
      return const [];
    }
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final limit = Duration(minutes: minutes);
    final f = data.appTime.inSeconds / limit.inSeconds;
    final over = data.appTime >= limit;
    return [
      const SizedBox(height: 16),
      Row(
        children: [
          Icon(Icons.timer_outlined, size: 18, color: over ? c.error : c.primary),
          const SizedBox(width: 6),
          Expanded(
            child: Text(
              over
                  ? 'Gesamtlimit von ${formatCompact(limit)} erreicht'
                  : 'Gesamtlimit: noch ${formatCompact(limit - data.appTime)} von ${formatCompact(limit)}',
              style: theme.textTheme.labelLarge,
            ),
          ),
        ],
      ),
      const SizedBox(height: 6),
      ClipRRect(
        borderRadius: BorderRadius.circular(6),
        child: LinearProgressIndicator(
          value: f.clamp(0.0, 1.0),
          minHeight: 8,
          color: over ? c.error : c.primary,
          backgroundColor: c.surfaceContainerHighest.withValues(alpha: 0.6),
        ),
      ),
    ];
  }

  /// Veränderung als Keks-Form: weniger als sonst = Tertiärfarbe, mehr =
  /// Fehlerfarbe.
  Widget _changeBadge(BuildContext context, double change, bool isDay) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final less = change <= 0;
    // Mehr Nutzung wird belohnt: mehr = kräftige Farbe, weniger = neutral
    final bg = less ? c.surfaceContainerHighest : c.tertiaryContainer;
    final fg = less ? c.onSurfaceVariant : c.onTertiaryContainer;
    return Tooltip(
      message: isDay
          ? 'Verglichen mit dem Ø der 7 Tage davor'
          : 'Ø pro Tag verglichen mit dem Zeitraum davor',
      child: Column(
        children: [
          CookieBadge(
            color: bg,
            size: 84,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(
                  less ? Icons.south_east_rounded : Icons.north_east_rounded,
                  size: 18,
                  color: fg,
                ),
                Text(
                  formatChange(change),
                  style: theme.textTheme.labelLarge!.copyWith(
                    color: fg,
                    fontWeight: FontWeight.w800,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(height: 4),
          Text(
            isDay ? 'Ø 7 Tage' : 'Zeitraum davor',
            style: theme.textTheme.labelSmall!.copyWith(color: c.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _miniStat(BuildContext context, IconData icon, String value, String label) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return Expanded(
      child: Container(
        margin: const EdgeInsets.only(right: 8),
        padding: const EdgeInsets.symmetric(horizontal: 12, vertical: 10),
        decoration: BoxDecoration(
          color: c.secondaryContainer.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 18, color: c.onSecondaryContainer),
            const SizedBox(height: 6),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleMedium!.copyWith(
                color: c.onSecondaryContainer,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(label, style: theme.textTheme.labelSmall!.copyWith(color: c.onSecondaryContainer)),
          ],
        ),
      ),
    );
  }

  /// Tagesansicht: kumulierter Verlauf mit Ø-Linie der 7 Tage davor.
  Widget _dayChartCard(BuildContext context, PeriodData data) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final now = DateTime.now();
    final p = data.period;
    final isToday = p.contains(now);
    final until = isToday ? now.hour + now.minute / 60 : null;
    final hourly = data.hourly ?? List.filled(24, Duration.zero);
    final cmp = data.compareHourly;

    // Vergleich bis zur gleichen Uhrzeit (laufende Stunde anteilig)
    String? status;
    if (cmp != null) {
      final end = until ?? 24;
      var ref = Duration.zero;
      for (var h = 0; h < 24 && h < end; h++) {
        final part = (end - h).clamp(0.0, 1.0);
        ref += cmp[h] * part;
      }
      final diff = data.appTime - ref;
      if (ref >= const Duration(minutes: 5)) {
        status = diff >= Duration.zero
            ? '${formatCompact(diff)} mehr als sonst ${isToday ? 'um diese Zeit' : 'an einem Tag'}'
            : '${formatCompact(-diff)} weniger als sonst ${isToday ? 'um diese Zeit' : 'an einem Tag'}';
      }
    }

    Widget legend(Color color, String label, {bool dashed = false}) => Row(
      mainAxisSize: MainAxisSize.min,
      children: [
        Container(
          width: 18,
          height: dashed ? 2 : 4,
          decoration: BoxDecoration(color: color, borderRadius: BorderRadius.circular(2)),
        ),
        const SizedBox(width: 6),
        Text(label, style: theme.textTheme.labelMedium),
      ],
    );

    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title(context, 'Über den Tag'),
          Text(
            'App-Zeit, über den Tag aufsummiert',
            style: theme.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          CumulativeDayChart(hourly: hourly, compare: cmp, until: until),
          const SizedBox(height: 10),
          Wrap(
            spacing: 16,
            runSpacing: 4,
            children: [
              legend(c.primary, isToday ? 'Heute' : 'Dieser Tag'),
              if (cmp != null) legend(c.tertiary, 'Ø 7 Tage davor', dashed: true),
            ],
          ),
          if (status != null) ...[
            const SizedBox(height: 6),
            Text(status, style: theme.textTheme.bodyMedium!.copyWith(fontWeight: FontWeight.w700)),
          ],
        ],
      ),
    );
  }

  Widget _chartCard(BuildContext context, PeriodData data) {
    if (data.period.kind == PeriodKind.day) return _dayChartCard(context, data);
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final p = data.period;
    final isDay = p.kind == PeriodKind.day;
    final isYear = p.kind == PeriodKind.year;
    final now = DateTime.now();

    final List<Duration> values;
    final String? Function(int) labelOf;
    int? highlight;
    var missing = <int>{};
    if (isDay) {
      values = data.hourly ?? List.filled(24, Duration.zero);
      labelOf = (i) => i % 6 == 0 ? '$i' : null;
      if (p.contains(now)) highlight = now.hour;
    } else if (isYear) {
      values = monthlySums([for (final d in data.days) (d.day, d.appTime)]);
      final withData = {
        for (final d in data.days)
          if (d.hasData) d.day.month - 1,
      };
      missing = {
        for (var i = 0; i < 12; i++)
          if (!withData.contains(i)) i,
      };
      labelOf = (i) => monthLetter(i + 1);
      if (p.contains(now)) highlight = now.month - 1;
    } else {
      values = [for (final d in data.days) d.appTime];
      missing = {
        for (var i = 0; i < data.days.length; i++)
          if (!data.days[i].hasData) i,
      };
      labelOf = p.kind == PeriodKind.week
          ? (i) => weekdayShort(data.days[i].day)
          : (i) => (i % 7 == 0) ? '${i + 1}.' : null;
      final today = data.days.indexWhere((d) => d.day == DateTime(now.year, now.month, now.day));
      if (today >= 0) highlight = today;
    }
    final sel = _selected;
    if (sel != null) highlight = sel;

    // Info-Zeile zum angetippten Balken
    String info;
    Widget? action;
    if (sel == null) {
      info = isDay
          ? 'Tippe auf eine Stunde für Details'
          : isYear
          ? 'Tippe auf einen Monat für Details'
          : 'Tippe auf einen Tag für Details';
    } else if (isDay) {
      info = '$sel–${sel + 1} Uhr: ${formatCompact(values[sel])}';
    } else if (isYear) {
      final month = DateTime(p.start.year, sel + 1);
      info = '${monthName(month)}: ${formatCompact(values[sel])}';
      if (values[sel] > Duration.zero) {
        action = TextButton.icon(
          onPressed: () => state.openMonth(month),
          icon: const Icon(Icons.arrow_forward_rounded, size: 18),
          label: const Text('Monat ansehen'),
        );
      }
    } else {
      final d = data.days[sel];
      info = d.hasData
          ? '${weekdayShort(d.day)}, ${d.day.day}.${d.day.month}.: ${formatCompact(d.appTime)}'
          : '${weekdayShort(d.day)}, ${d.day.day}.${d.day.month}.: keine Daten';
      if (d.hasData) {
        action = TextButton.icon(
          onPressed: () => state.openDay(d.day),
          icon: const Icon(Icons.arrow_forward_rounded, size: 18),
          label: const Text('Tag ansehen'),
        );
      }
    }

    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title(context, isDay ? 'Über den Tag' : 'Verlauf'),
          UsageBarChart(
            values: values,
            labelOf: labelOf,
            highlight: highlight,
            missing: missing,
            average: isDay || isYear ? null : data.avgPerDay,
            onSelect: (i) => setState(() {
              _selected = _selected == i ? null : i;
              _selectedFor = state.period;
            }),
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              Expanded(
                child: Text(
                  info,
                  style: theme.textTheme.bodyMedium!.copyWith(
                    color: sel == null ? c.onSurfaceVariant : c.onSurface,
                    fontWeight: sel == null ? FontWeight.w400 : FontWeight.w700,
                  ),
                ),
              ),
              ?action,
            ],
          ),
        ],
      ),
    );
  }

  /// Heute ist der Tag mit der meisten App-Zeit seit Beginn der Aufzeichnung.
  bool _isRecord(PeriodData data) {
    final best = state.achievements?.input.bestDay;
    return data.period.kind == PeriodKind.day &&
        best != null &&
        data.appTime >= const Duration(minutes: 30) &&
        data.appTime >= best &&
        (state.oldest?.isBefore(data.period.start) ?? false);
  }

  /// Wellbeing-artige Fakten zum Tag.
  Widget _dayFactsCard(BuildContext context, PeriodData data) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final sessions = data.sessions!;
    final first = sessions.map((s) => s.start).reduce((a, b) => a.isBefore(b) ? a : b);
    final last = sessions.map((s) => s.end).reduce((a, b) => a.isAfter(b) ? a : b);
    final longest = sessions.reduce((a, b) => a.duration >= b.duration ? a : b);
    final hourly = data.hourly ?? const <Duration>[];
    var peak = 0;
    for (var h = 1; h < hourly.length; h++) {
      if (hourly[h] > hourly[peak]) peak = h;
    }
    final avg = sessions.fold(Duration.zero, (s, x) => s + x.duration) ~/ sessions.length;
    String hm(DateTime t) => formatTime(t).substring(0, 5);

    Widget fact(IconData icon, String value, String label) => Container(
      padding: const EdgeInsets.all(12),
      decoration: BoxDecoration(
        color: c.secondaryContainer.withValues(alpha: 0.7),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Row(
        children: [
          Icon(icon, size: 20, color: c.onSecondaryContainer),
          const SizedBox(width: 10),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.titleSmall!.copyWith(
                    color: c.onSecondaryContainer,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  label,
                  maxLines: 2,
                  overflow: TextOverflow.ellipsis,
                  style: theme.textTheme.labelSmall!.copyWith(color: c.onSecondaryContainer),
                ),
              ],
            ),
          ),
        ],
      ),
    );

    final facts = [
      fact(Icons.wb_sunny_outlined, hm(first), 'Erste Nutzung'),
      fact(Icons.bedtime_outlined, hm(last), 'Zuletzt genutzt'),
      fact(
        Icons.timer_outlined,
        formatCompact(longest.duration),
        'Längste Sitzung (${state.label(longest.package)})',
      ),
      fact(Icons.bar_chart_rounded, '$peak–${peak + 1} Uhr', 'Aktivste Stunde'),
      fact(Icons.timelapse_rounded, formatCompact(avg), 'Ø Sitzung'),
      fact(Icons.layers_outlined, '${sessions.length}', 'Sitzungen'),
    ];
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title(context, 'Tagesfakten'),
          LayoutBuilder(
            builder: (context, box) {
              final w = (box.maxWidth - 8) / 2;
              return Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [for (final f in facts) SizedBox(width: w, child: f)],
              );
            },
          ),
        ],
      ),
    );
  }

  /// Benachrichtigungen pro App (bei Messengern ungefähr die Nachrichten).
  Widget _notificationsCard(BuildContext context, PeriodData data) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final apps = data.apps.where((a) => a.notifications > 0).toList()
      ..sort((a, b) => b.notifications.compareTo(a.notifications));
    final max = apps.first.notifications;
    final isDay = data.period.kind == PeriodKind.day;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title(context, 'Benachrichtigungen'),
          Row(
            crossAxisAlignment: CrossAxisAlignment.end,
            children: [
              Text(
                '${data.notifications}',
                style: theme.textTheme.displaySmall!.copyWith(color: c.onSurface),
              ),
              const SizedBox(width: 8),
              Padding(
                padding: const EdgeInsets.only(bottom: 6),
                child: Text(
                  isDay
                      ? 'heute'
                      : 'Ø ${(data.notifications / (data.usedDays == 0 ? 1 : data.usedDays)).round()} pro Tag',
                  style: theme.textTheme.titleMedium!.copyWith(color: c.primary),
                ),
              ),
            ],
          ),
          const SizedBox(height: 8),
          for (final a in apps.take(5))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 5),
              child: Row(
                children: [
                  AppIcon(
                    cache: state.icons,
                    package: a.package,
                    label: state.label(a.package),
                    size: 32,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          state.label(a.package),
                          maxLines: 1,
                          overflow: TextOverflow.ellipsis,
                          style: theme.textTheme.titleSmall,
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: a.notifications / max,
                            minHeight: 6,
                            color: c.tertiary,
                            backgroundColor: c.surfaceContainerHighest.withValues(alpha: 0.6),
                          ),
                        ),
                      ],
                    ),
                  ),
                  const SizedBox(width: 12),
                  Text(
                    '${a.notifications}',
                    style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
        ],
      ),
    );
  }

  Widget _timelineCard(BuildContext context, PeriodData data) {
    // Die 5 meistgenutzten Apps des Tages
    final byApp = <String, Duration>{};
    for (final s in data.sessions!) {
      byApp[s.package] = (byApp[s.package] ?? Duration.zero) + s.duration;
    }
    final top = (byApp.entries.toList()..sort((a, b) => b.value.compareTo(a.value)))
        .take(5)
        .map((e) => e.key)
        .toList();
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title(context, 'Zeitstrahl'),
          SessionTimeline(
            day: data.period.start,
            sessions: data.sessions!,
            packages: top,
            labelOf: state.label,
            icons: state.icons,
          ),
        ],
      ),
    );
  }

  Widget _topAppsCard(BuildContext context, List<AppTotal> apps) {
    final top = apps.where((a) => a.active > Duration.zero).take(5).toList();
    if (top.isEmpty) return const SizedBox.shrink();
    final maxActive = top.first.active;
    return GlassPanel(
      padding: const EdgeInsets.fromLTRB(20, 20, 12, 12),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title(
            context,
            'Meistgenutzt',
            trailing: TextButton(onPressed: widget.onShowAllApps, child: const Text('Alle Apps')),
          ),
          for (final a in top)
            AppUsageRow(
              state: state,
              app: a,
              fraction: maxActive == Duration.zero ? 0 : a.active.inSeconds / maxActive.inSeconds,
            ),
        ],
      ),
    );
  }

  Widget _activeVsBackgroundCard(BuildContext context, PeriodData data, List<AppTotal> apps) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    // Wie die große Zahl oben: Split-Screen zählt einmal
    final active = data.appTime;
    // Gleichzeitig laufende Apps zählen einmal (sonst > 24 h am Tag)
    final service = data.backgroundTotal;
    final total = active + service;
    final f = total == Duration.zero ? 0.5 : active.inSeconds / total.inSeconds;
    final media = apps.fold(Duration.zero, (s, a) => s + a.media);
    final topMedia = [...apps.where((a) => a.media > Duration.zero)]
      ..sort((a, b) => b.media.compareTo(a.media));
    final topService = [...apps.where((a) => a.service > Duration.zero)]
      ..sort((a, b) => b.service.compareTo(a.service));

    Widget half(
      String label,
      Duration v,
      Color bg,
      Color fg,
      IconData icon, {
      required bool cookie,
    }) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(color: bg, borderRadius: BorderRadius.circular(24)),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            cookie
                ? CookieBadge(
                    color: fg,
                    size: 36,
                    waves: 7,
                    child: Icon(icon, size: 18, color: bg),
                  )
                : Container(
                    width: 36,
                    height: 36,
                    decoration: BoxDecoration(color: fg, borderRadius: BorderRadius.circular(12)),
                    child: Icon(icon, size: 18, color: bg),
                  ),
            const SizedBox(height: 12),
            Text(
              formatCompact(v),
              style: theme.textTheme.headlineSmall!.copyWith(
                color: fg,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(label, style: theme.textTheme.labelMedium!.copyWith(color: fg)),
          ],
        ),
      ),
    );

    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title(context, 'Aktiv oder Hintergrund'),
          Row(
            children: [
              half(
                'aktiv genutzt',
                active,
                c.primaryContainer,
                c.onPrimaryContainer,
                Icons.touch_app_rounded,
                cookie: false,
              ),
              const SizedBox(width: 10),
              half(
                'im Hintergrund',
                service,
                c.tertiaryContainer,
                c.onTertiaryContainer,
                Icons.headphones_rounded,
                cookie: true,
              ),
            ],
          ),
          const SizedBox(height: 14),
          // Verhältnis als geteilter Balken
          ClipRRect(
            borderRadius: BorderRadius.circular(8),
            child: SizedBox(
              height: 12,
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Expanded(
                    flex: (f * 1000).round().clamp(1, 1000),
                    child: ColoredBox(color: c.primary),
                  ),
                  const SizedBox(width: 3),
                  Expanded(
                    flex: ((1 - f) * 1000).round().clamp(1, 1000),
                    child: ColoredBox(color: c.tertiary),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 10),
          Text(
            topService.isEmpty
                ? 'Keine App lief mit Hintergrund-Dienst (z. B. Musik, Navigation).'
                : 'Hintergrund vor allem: ${topService.take(3).map((a) => '${state.label(a.package)} ${formatCompact(a.service)}').join(', ')}. '
                      'Laufen mehrere Apps gleichzeitig, zählt die Zeit oben nur einmal.',
            style: theme.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          if (!state.mediaAccess)
            OutlinedButton.icon(
              onPressed: state.collector.openMediaAccessSettings,
              icon: const Icon(Icons.music_note_rounded, size: 18),
              label: const Text('Medien & Benachrichtigungen erkennen'),
            )
          else
            Row(
              children: [
                Icon(Icons.music_note_rounded, size: 18, color: c.tertiary),
                const SizedBox(width: 6),
                Expanded(
                  child: Text(
                    media == Duration.zero
                        ? 'Keine Medien abgespielt.'
                        : 'Medien abgespielt: ${formatCompact(media)}'
                              ' (${topMedia.take(2).map((a) => state.label(a.package)).join(', ')})',
                    style: theme.textTheme.bodySmall,
                  ),
                ),
              ],
            ),
        ],
      ),
    );
  }

  Widget _networkCard(BuildContext context, PeriodData data) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final wifi = data.network.fold(0, (s, n) => s + n.wifi);
    final mobile = data.network.fold(0, (s, n) => s + n.mobile);
    final fg = data.network.fold(0, (s, n) => s + n.foreground);
    final bg = data.network.fold(0, (s, n) => s + n.background);
    final total = data.networkTotal;

    Widget split(String a, int va, Color ca, String b, int vb, Color cb) {
      final f = (va + vb) == 0 ? 0.5 : va / (va + vb);
      return Padding(
        padding: const EdgeInsets.only(top: 12),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Icon(Icons.circle, size: 10, color: ca),
                const SizedBox(width: 6),
                Expanded(child: Text('$a ${formatBytes(va)}', style: theme.textTheme.labelMedium)),
                Icon(Icons.circle, size: 10, color: cb),
                const SizedBox(width: 6),
                Text('$b ${formatBytes(vb)}', style: theme.textTheme.labelMedium),
              ],
            ),
            const SizedBox(height: 6),
            ClipRRect(
              borderRadius: BorderRadius.circular(8),
              child: SizedBox(
                height: 10,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Expanded(
                      flex: (f * 1000).round().clamp(1, 1000),
                      child: ColoredBox(color: ca),
                    ),
                    const SizedBox(width: 3),
                    Expanded(
                      flex: ((1 - f) * 1000).round().clamp(1, 1000),
                      child: ColoredBox(color: cb),
                    ),
                  ],
                ),
              ),
            ),
          ],
        ),
      );
    }

    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title(context, 'Datenvolumen'),
          Text(
            formatBytes(total),
            style: theme.textTheme.displaySmall!.copyWith(color: c.onSurface),
          ),
          split('WLAN', wifi, c.primary, 'Mobil', mobile, c.tertiary),
          split('Vordergrund', fg, c.secondary, 'Hintergrund', bg, c.outline),
          const SizedBox(height: 12),
          for (final n in data.network.take(3))
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 4),
              child: Row(
                children: [
                  AppIcon(
                    cache: state.icons,
                    package: n.package,
                    label: state.label(n.package),
                    size: 32,
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      state.label(n.package),
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.titleSmall,
                    ),
                  ),
                  Text(
                    formatBytes(n.total),
                    style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w800),
                  ),
                ],
              ),
            ),
          Text(
            'Android zählt Daten in ca. 2-Stunden-Blöcken, die Werte sind daher ungenau.',
            style: theme.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant),
          ),
        ],
      ),
    );
  }

  Widget _categoriesCard(BuildContext context, List<AppTotal> apps) {
    final c = Theme.of(context).colorScheme;
    final byCat = <int, Duration>{};
    for (final a in apps) {
      final cat = state.category(a.package);
      byCat[cat] = (byCat[cat] ?? Duration.zero) + a.active;
    }
    final sorted = byCat.entries.where((e) => e.value > Duration.zero).toList()
      ..sort((a, b) => b.value.compareTo(a.value));
    if (sorted.isEmpty) return const SizedBox.shrink();
    final palette = chartPalette(c);
    final (shown, rest) = groupSmallCategories(sorted);
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title(context, 'Kategorien'),
          DonutWithLegend(
            entries: [
              for (final (i, e) in shown.indexed)
                (categoryName(e.key), categoryIcon(e.key), e.value, palette[i % palette.length]),
              // Kleine Kategorien zusammengefasst, damit die Liste kurz bleibt
              if (rest.isNotEmpty)
                (
                  'Weitere (${rest.length})',
                  Icons.more_horiz_rounded,
                  rest.fold(Duration.zero, (s, e) => s + e.value),
                  c.outline,
                ),
            ],
          ),
        ],
      ),
    );
  }
}

/// Eine Zeile "App-Icon, Name, Balken, Zeit". Antippen öffnet die Details.
class AppUsageRow extends StatelessWidget {
  final AppState state;
  final AppTotal app;
  final double fraction;
  final String? subtitle;
  final Duration? value;

  const AppUsageRow({
    super.key,
    required this.state,
    required this.app,
    required this.fraction,
    this.subtitle,
    this.value,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final label = state.label(app.package);
    return InkWell(
      borderRadius: BorderRadius.circular(20),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AppDetailScreen(state: state, package: app.package),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 8, horizontal: 4),
        child: Row(
          children: [
            Hero(
              tag: 'icon-${app.package}',
              child: AppIcon(cache: state.icons, package: app.package, label: label),
            ),
            const SizedBox(width: 14),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleMedium,
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      maxLines: 1,
                      overflow: TextOverflow.ellipsis,
                      style: theme.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant),
                    ),
                  const SizedBox(height: 6),
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: fraction.clamp(0.0, 1.0),
                      minHeight: 6,
                      color: c.primary,
                      backgroundColor: c.surfaceContainerHighest.withValues(alpha: 0.6),
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(width: 14),
            SizedBox(
              width: 76,
              child: Text(
                formatCompact(value ?? app.active),
                textAlign: TextAlign.end,
                style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w800),
              ),
            ),
          ],
        ),
      ),
    );
  }
}

/// Kategorien für das Kreisdiagramm aufteilen: einzeln, was mindestens 1 %
/// ausmacht (höchstens 5), der Rest wird zu "Weitere" zusammengefasst. Eine
/// einzelne kleine Kategorie bleibt einzeln (zusammenfassen lohnt erst ab
/// zwei). [sorted] = größte zuerst.
(List<MapEntry<int, Duration>>, List<MapEntry<int, Duration>>) groupSmallCategories(
  List<MapEntry<int, Duration>> sorted,
) {
  const maxShown = 5;
  final total = sorted.fold(Duration.zero, (s, e) => s + e.value);
  final shown = <MapEntry<int, Duration>>[];
  final rest = <MapEntry<int, Duration>>[];
  for (final e in sorted) {
    final big = total > Duration.zero && e.value.inMilliseconds * 100 >= total.inMilliseconds;
    (big && shown.length < maxShown ? shown : rest).add(e);
  }
  if (rest.length == 1) return ([...shown, ...rest], const []);
  return (shown, rest);
}
