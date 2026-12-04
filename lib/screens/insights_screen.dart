import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/database.dart' show totalLimitKey;
import '../data/insights_repository.dart';
import '../ui/block_pin.dart';
import '../ui/coach_tour.dart';
import '../ui/app_icon.dart';
import '../ui/charts.dart';
import '../ui/glass.dart';
import '../ui/limit_picker.dart';
import '../ui/responsive.dart';
import '../ui/shapes.dart';
import '../usage/insights.dart';
import '../usage/period.dart';
import '../util/format.dart';
import 'app_detail_screen.dart';

/// Auswertungen (M4): Vorwochenvergleich, Trend, Entsperrungen,
/// Nachtnutzung und Tageslimits.
class InsightsScreen extends StatelessWidget {
  final AppState state;

  const InsightsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final data = state.insights;
        return RefreshIndicator(
          onRefresh: state.refresh,
          edgeOffset: MediaQuery.paddingOf(context).top,
          child: ListView(
            padding: EdgeInsets.fromLTRB(
              16,
              MediaQuery.paddingOf(context).top + 8,
              16,
              bottomSpace(context),
            ),
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    Text('Deine Muster', style: theme.textTheme.headlineLarge),
                    Text(
                      'Die letzten Wochen im Überblick',
                      style: theme.textTheme.bodyMedium!.copyWith(color: c.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (data == null)
                const Padding(
                  padding: EdgeInsets.all(48),
                  child: Center(child: CircularProgressIndicator()),
                )
              else ...[
                TwoColumns(
                  left: [
                    KeyedSubtree(
                      key: TourTargets.insights,
                      child: _WeekCompareCard(state: state, data: data),
                    ),
                    _TrendCard(data: data),
                    _LimitsCard(state: state, data: data),
                  ],
                  right: [
                    _UnlocksCard(data: data),
                    _NightCard(state: state, data: data),
                    _ScrollCard(state: state, data: data),
                  ],
                ),
              ],
            ],
          ),
        );
      },
    );
  }
}

Widget _title(BuildContext context, String text, {String? subtitle}) {
  final theme = Theme.of(context);
  return Padding(
    padding: const EdgeInsets.only(bottom: 12),
    child: Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(text, style: theme.textTheme.titleLarge),
        if (subtitle != null)
          Text(
            subtitle,
            style: theme.textTheme.bodySmall!.copyWith(color: theme.colorScheme.onSurfaceVariant),
          ),
      ],
    ),
  );
}

String _dayLabel(DateTime d) => weekdayShort(d).substring(0, 1);

class _WeekCompareCard extends StatelessWidget {
  final AppState state;
  final InsightsData data;

  const _WeekCompareCard({required this.state, required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final change = data.weekChange;
    final days = data.comparedDays;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title(
            context,
            'Vorwochenvergleich',
            subtitle: days == 7
                ? 'Diese Woche gegen letzte Woche'
                : 'Mo bis heute gegen dieselben $days Tage der Vorwoche',
          ),
          Row(
            children: [
              Expanded(
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.start,
                  children: [
                    BigDuration(
                      data.thisWeek,
                      style: theme.textTheme.displaySmall,
                      color: c.onSurface,
                    ),
                    const SizedBox(height: 4),
                    Text(
                      'Vorwoche: ${formatCompact(data.lastWeek)}',
                      style: theme.textTheme.bodyMedium!.copyWith(color: c.onSurfaceVariant),
                    ),
                  ],
                ),
              ),
              if (change != null)
                CookieBadge(
                  color: change >= 0 ? c.tertiaryContainer : c.surfaceContainerHighest,
                  size: 76,
                  child: Text(
                    formatChange(change),
                    style: theme.textTheme.labelLarge!.copyWith(
                      fontWeight: FontWeight.w800,
                      color: change >= 0 ? c.onTertiaryContainer : c.onSurfaceVariant,
                    ),
                  ),
                ),
            ],
          ),
          // Ohne Vorwoche wäre jede App eine "Veränderung"
          if (change != null && data.changes.isNotEmpty) ...[
            const SizedBox(height: 16),
            Text('Größte Veränderungen', style: theme.textTheme.labelLarge),
            const SizedBox(height: 4),
            for (final ch in data.changes.take(4))
              _AppLine(
                state: state,
                package: ch.package,
                trailing: Text(
                  '${ch.delta.isNegative ? '−' : '+'}${formatCompact(ch.delta.abs())}',
                  style: theme.textTheme.titleSmall!.copyWith(
                    fontWeight: FontWeight.w800,
                    color: ch.delta.isNegative ? c.onSurfaceVariant : c.tertiary,
                  ),
                ),
                subtitle: '${formatCompact(ch.before)} → ${formatCompact(ch.now)}',
              ),
          ] else if (change == null)
            Padding(
              padding: const EdgeInsets.only(top: 12),
              child: Text(
                'Für die Vorwoche gibt es noch (fast) keine Daten, ein Vergleich folgt.',
                style: theme.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }
}

class _TrendCard extends StatelessWidget {
  final InsightsData data;

  const _TrendCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final (icon, text, color) = switch (data.trend) {
      Trend.up => (Icons.trending_up_rounded, 'Tendenz steigend, weiter so!', c.tertiary),
      Trend.down => (Icons.trending_down_rounded, 'Tendenz fallend', c.onSurfaceVariant),
      Trend.flat => (Icons.trending_flat_rounded, 'Tendenz gleichbleibend', c.primary),
      Trend.unknown => (
        Icons.hourglass_top_rounded,
        'Für einen Trend fehlen noch Daten (mind. 3 Wochen)',
        c.outline,
      ),
    };
    final weeks = data.weeks;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title(context, 'Trend', subtitle: 'Ø App-Zeit pro Tag, letzte 8 Wochen'),
          UsageBarChart(
            values: [for (final w in weeks) w.$2 ?? Duration.zero],
            missing: {
              for (var i = 0; i < weeks.length; i++)
                if (weeks[i].$2 == null) i,
            },
            highlight: weeks.length - 1,
            height: 150,
            labelOf: (i) =>
                i.isEven || i == weeks.length - 1 ? 'KW${isoWeek(weeks[i].$1.start)}' : null,
          ),
          const SizedBox(height: 10),
          Row(
            children: [
              Icon(icon, color: color),
              const SizedBox(width: 8),
              Expanded(
                child: Text(text, style: theme.textTheme.titleSmall!.copyWith(color: color)),
              ),
            ],
          ),
          Text(
            'Die laufende Woche zählt für den Trend noch nicht.',
            style: theme.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}

class _UnlocksCard extends StatelessWidget {
  final InsightsData data;

  const _UnlocksCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final per = data.screenPerUnlock;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title(context, 'Entsperrungen', subtitle: 'Letzte 14 Tage'),
          UsageBarChart.counts(
            counts: [for (final d in data.days) d.unlocks],
            missing: {
              for (var i = 0; i < data.days.length; i++)
                if (!data.days[i].hasData) i,
            },
            highlight: data.days.length - 1,
            height: 150,
            labelOf: (i) => _dayLabel(data.days[i].day),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Stat(
                label: 'Ø pro Tag',
                value: data.avgUnlocks
                    .toStringAsFixed(data.avgUnlocks < 10 ? 1 : 0)
                    .replaceAll('.', ','),
              ),
              const SizedBox(width: 8),
              _Stat(label: 'Zeit je Entsperrung', value: per == null ? '–' : formatCompact(per)),
            ],
          ),
        ],
      ),
    );
  }
}

class _NightCard extends StatelessWidget {
  final AppState state;
  final InsightsData data;

  const _NightCard({required this.state, required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final nights = [
      for (var i = 0; i < data.days.length; i++)
        if (data.days[i].hasData) data.night[i],
    ];
    final avg = nights.isEmpty
        ? Duration.zero
        : nights.fold(Duration.zero, (s, n) => s + n) ~/ nights.length;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title(
            context,
            'Nachtnutzung',
            subtitle: '$nightStartHour–$nightEndHour Uhr, letzte 14 Tage',
          ),
          UsageBarChart(
            values: data.night,
            missing: {
              for (var i = 0; i < data.days.length; i++)
                if (!data.days[i].hasData) i,
            },
            highlight: data.days.length - 1,
            height: 150,
            labelOf: (i) => _dayLabel(data.days[i].day),
          ),
          const SizedBox(height: 12),
          Row(
            children: [
              _Stat(label: 'Ø pro Tag', value: formatCompact(avg)),
              const SizedBox(width: 8),
              _Stat(
                label: 'Nächte mit Nutzung',
                value:
                    '${nights.where((n) => n >= const Duration(minutes: 1)).length} von ${nights.length}',
              ),
            ],
          ),
          if (data.nightApps.isNotEmpty) ...[
            const SizedBox(height: 12),
            Text('Nachts vor allem (7 Tage)', style: theme.textTheme.labelLarge),
            for (final (pkg, d) in data.nightApps.take(3))
              _AppLine(
                state: state,
                package: pkg,
                trailing: Text(
                  formatCompact(d),
                  style: theme.textTheme.titleSmall!.copyWith(
                    fontWeight: FontWeight.w800,
                    color: c.onSurface,
                  ),
                ),
              ),
          ],
        ],
      ),
    );
  }
}

class _LimitsCard extends StatelessWidget {
  final AppState state;
  final InsightsData data;

  const _LimitsCard({required this.state, required this.data});

  List<LimitStatus> get appLimits => data.limits.where((l) => l.package != totalLimitKey).toList();

  /// Schalter "Apps sperren, wenn das Limit erreicht ist".
  Widget _blockRow(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final b = state.block;
    final missing = b.enabled && !b.overlay;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CookieBadge(
              color: b.enabled ? c.errorContainer : c.surfaceContainerHighest,
              size: 40,
              waves: 8,
              child: Icon(
                Icons.block_rounded,
                size: 20,
                color: b.enabled ? c.onErrorContainer : c.onSurfaceVariant,
              ),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'Apps sperren, wenn das Limit erreicht ist',
                    style: theme.textTheme.titleSmall,
                  ),
                  Text(
                    !b.enabled
                        ? 'Sonst gibt es nur eine Benachrichtigung'
                        : missing
                        ? 'Freigabe „Über anderen Apps einblenden“ fehlt'
                        : 'An · entsperren nur mit PIN',
                    style: theme.textTheme.bodySmall!.copyWith(
                      color: missing ? c.error : c.onSurfaceVariant,
                    ),
                  ),
                ],
              ),
            ),
            Switch(
              value: b.enabled,
              onChanged: (on) async {
                if (on) {
                  await setupBlocking(context, state);
                } else if (await confirmBlockPin(
                  context,
                  state,
                  reason: 'Um die Sperre auszuschalten',
                )) {
                  await state.setBlockEnabled(false);
                }
              },
            ),
          ],
        ),
        if (b.enabled)
          Wrap(
            spacing: 4,
            children: [
              if (missing)
                TextButton.icon(
                  onPressed: () => state.system.openGuided(
                    'overlay',
                    hint: 'Bei GetAddicted „Über anderen Apps einblenden“ erlauben',
                  ),
                  icon: const Icon(Icons.layers_rounded, size: 18),
                  label: const Text('Freigabe erteilen'),
                ),
              TextButton(
                onPressed: () => changeBlockPin(context, state),
                child: const Text('PIN ändern'),
              ),
              TextButton(
                onPressed: () => resetBlockPin(context, state),
                child: const Text('PIN vergessen?'),
              ),
            ],
          ),
      ],
    );
  }

  /// Gesamtlimit für alle Apps zusammen.
  Widget _totalRow(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final total = data.limits.where((l) => l.package == totalLimitKey).firstOrNull;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Row(
          children: [
            CookieBadge(
              color: c.primaryContainer,
              size: 40,
              waves: 8,
              child: Icon(Icons.all_inclusive_rounded, size: 20, color: c.onPrimaryContainer),
            ),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text('Alle Apps zusammen', style: theme.textTheme.titleSmall),
                  Text(
                    total == null
                        ? 'Kein Gesamtlimit'
                        : total.exceeded
                        ? '${formatCompact(total.used)} von ${formatCompact(total.limit)}: erreicht'
                        : '${formatCompact(total.used)} von ${formatCompact(total.limit)}',
                    style: theme.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant),
                  ),
                ],
              ),
            ),
            FilledButton.tonal(
              onPressed: () async {
                final picked = await pickLimit(
                  context,
                  title: 'Gesamtlimit für alle Apps',
                  current: state.limits[totalLimitKey],
                );
                if (picked == null) return;
                await state.setLimit(totalLimitKey, picked == 0 ? null : picked);
              },
              child: Text(total == null ? 'Festlegen' : 'Ändern'),
            ),
          ],
        ),
        if (total != null) ...[
          const SizedBox(height: 8),
          ClipRRect(
            borderRadius: BorderRadius.circular(6),
            child: LinearProgressIndicator(
              value: total.fraction.clamp(0.0, 1.0),
              minHeight: 8,
              color: total.exceeded ? c.error : c.primary,
              backgroundColor: c.surfaceContainerHighest.withValues(alpha: 0.6),
            ),
          ),
        ],
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title(context, 'Tageslimits', subtitle: 'Heute'),
          _blockRow(context),
          const Divider(height: 24),
          _totalRow(context),
          const Divider(height: 24),
          if (appLimits.isEmpty)
            Text(
              'Noch keine Limits für einzelne Apps. Tippe in der App-Liste auf eine App und wähle "Tageslimit".',
              style: theme.textTheme.bodyMedium!.copyWith(color: c.onSurfaceVariant),
            ),
          for (final l in appLimits)
            _AppLine(
              state: state,
              package: l.package,
              subtitle: !l.exceeded
                  ? 'Noch ${formatCompact(l.remaining)} von ${formatCompact(l.limit)}'
                  : !state.block.enabled
                  ? 'Limit überschritten'
                  : state.block.unlockedToday.contains(l.package)
                  ? 'Limit erreicht · heute per PIN entsperrt'
                  : 'Limit erreicht · gesperrt',
              progress: l.fraction,
              progressColor: l.exceeded ? c.error : (l.fraction > 0.8 ? c.tertiary : c.primary),
              trailing: Text(
                formatCompact(l.used),
                style: theme.textTheme.titleSmall!.copyWith(
                  fontWeight: FontWeight.w800,
                  color: l.exceeded ? c.error : c.onSurface,
                ),
              ),
            ),
          if (data.limits.isNotEmpty && !state.notificationsEnabled) ...[
            const SizedBox(height: 8),
            Container(
              padding: const EdgeInsets.all(12),
              decoration: BoxDecoration(
                color: c.errorContainer.withValues(alpha: 0.7),
                borderRadius: BorderRadius.circular(18),
              ),
              child: Row(
                children: [
                  Icon(Icons.notifications_off_rounded, color: c.onErrorContainer),
                  const SizedBox(width: 10),
                  Expanded(
                    child: Text(
                      'Benachrichtigungen sind aus. Du erfährst nicht, wenn ein Limit erreicht ist.',
                      style: theme.textTheme.bodySmall!.copyWith(color: c.onErrorContainer),
                    ),
                  ),
                  TextButton(onPressed: state.requestNotifications, child: const Text('Erlauben')),
                ],
              ),
            ),
          ],
          if (data.limits.isNotEmpty)
            Padding(
              padding: const EdgeInsets.only(top: 8),
              child: Text(
                state.block.enabled
                    ? 'Gesperrt wird sofort beim Öffnen der App. Das Gesamtlimit erinnert nur per Benachrichtigung.'
                    : 'Geprüft wird bei jeder Sammlung (beim Öffnen und etwa stündlich im Hintergrund).',
                style: theme.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant),
              ),
            ),
        ],
      ),
    );
  }
}

class _Stat extends StatelessWidget {
  final String label;
  final String value;

  const _Stat({required this.label, required this.value});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return Expanded(
      child: Container(
        padding: const EdgeInsets.all(12),
        decoration: BoxDecoration(
          color: c.secondaryContainer.withValues(alpha: 0.7),
          borderRadius: BorderRadius.circular(20),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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
}

/// Kompakte App-Zeile (Icon, Name, optional Fortschritt), öffnet Details.
/// Scroll-Marathons: ab 20 min am Stück in Social Media (und TikTok).
class _ScrollCard extends StatelessWidget {
  final AppState state;
  final InsightsData data;

  const _ScrollCard({required this.state, required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final week = data.scroll.length > 7 ? data.scroll.sublist(data.scroll.length - 7) : data.scroll;
    final count7 = week.fold(0, (s, n) => s + n);
    final count14 = data.scroll.fold(0, (s, n) => s + n);
    final (longest, pkg, day) = data.longestScroll;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          _title(
            context,
            'Scroll-Marathons',
            subtitle: 'Ab ${scrollMarathonMin.inMinutes} min am Stück in Social Media',
          ),
          Row(
            children: [
              _Stat(label: 'Letzte 7 Tage', value: '$count7'),
              const SizedBox(width: 8),
              _Stat(label: 'Letzte 14 Tage', value: '$count14'),
            ],
          ),
          const SizedBox(height: 12),
          if (pkg != null && day != null) ...[
            Text('Längster Marathon (7 Tage)', style: theme.textTheme.labelLarge),
            _AppLine(
              state: state,
              package: pkg,
              subtitle: formatDay(day),
              trailing: Text(
                formatCompact(longest),
                style: theme.textTheme.titleSmall!.copyWith(
                  fontWeight: FontWeight.w800,
                  color: c.onSurface,
                ),
              ),
            ),
          ] else
            Text(
              'Noch kein Scroll-Marathon. Ab ${scrollMarathonMin.inMinutes} min am Stück in '
              'Instagram, TikTok, Snapchat & Co. zählt einer.',
              style: theme.textTheme.bodyMedium!.copyWith(color: c.onSurfaceVariant),
            ),
        ],
      ),
    );
  }
}

class _AppLine extends StatelessWidget {
  final AppState state;
  final String package;
  final Widget trailing;
  final String? subtitle;
  final double? progress;
  final Color? progressColor;

  const _AppLine({
    required this.state,
    required this.package,
    required this.trailing,
    this.subtitle,
    this.progress,
    this.progressColor,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final label = state.label(package);
    return InkWell(
      borderRadius: BorderRadius.circular(16),
      onTap: () => Navigator.of(context).push(
        MaterialPageRoute(
          builder: (_) => AppDetailScreen(state: state, package: package),
        ),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            AppIcon(cache: state.icons, package: package, label: label, size: 36),
            const SizedBox(width: 12),
            Expanded(
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    label,
                    maxLines: 1,
                    overflow: TextOverflow.ellipsis,
                    style: theme.textTheme.titleSmall,
                  ),
                  if (subtitle != null)
                    Text(
                      subtitle!,
                      style: theme.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant),
                    ),
                  if (progress != null) ...[
                    const SizedBox(height: 4),
                    ClipRRect(
                      borderRadius: BorderRadius.circular(4),
                      child: LinearProgressIndicator(
                        value: progress!.clamp(0.0, 1.0),
                        minHeight: 6,
                        color: progressColor,
                        backgroundColor: c.surfaceContainerHighest.withValues(alpha: 0.6),
                      ),
                    ),
                  ],
                ],
              ),
            ),
            const SizedBox(width: 12),
            trailing,
          ],
        ),
      ),
    );
  }
}
