import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/app_icon.dart';
import '../ui/charts.dart';
import '../ui/glass.dart';
import '../ui/shapes.dart';
import '../usage/period.dart';
import '../usage/period_stats.dart';
import '../usage/session_builder.dart';
import '../util/categories.dart';
import '../util/format.dart';

/// Details zu einer App im gewählten Zeitraum.
class AppDetailScreen extends StatefulWidget {
  final AppState state;
  final String package;

  const AppDetailScreen({super.key, required this.state, required this.package});

  @override
  State<AppDetailScreen> createState() => _AppDetailScreenState();
}

class _AppDetailScreenState extends State<AppDetailScreen> {
  List<AppTotal>? _perDay;
  List<Session>? _sessions;
  late final Period _period = widget.state.period;

  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    _load();
  }

  Future<void> _load() async {
    final p = _period;
    final perDay = await state.stats.appPerDay(widget.package, p);
    final sessions = p.kind == PeriodKind.day
        ? await state.stats.appSessions(widget.package, p.start)
        : null;
    if (!mounted) return;
    setState(() {
      _perDay = perDay;
      _sessions = sessions;
    });
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final label = state.label(widget.package);
    final cat = state.category(widget.package);

    return Scaffold(
      extendBodyBehindAppBar: true,
      appBar: AppBar(
        backgroundColor: Colors.transparent,
        surfaceTintColor: Colors.transparent,
        title: Text(_period.title(DateTime.now())),
      ),
      body: GlassBackground(
        child: ListView(
          padding: EdgeInsets.fromLTRB(
            16,
            MediaQuery.paddingOf(context).top + kToolbarHeight + 8,
            16,
            32,
          ),
          children: [
            Center(
              child: CookieBadge(
                color: c.primaryContainer,
                size: 132,
                waves: 12,
                child: Hero(
                  tag: 'icon-${widget.package}',
                  child: AppIcon(
                    cache: state.icons,
                    package: widget.package,
                    label: label,
                    size: 76,
                  ),
                ),
              ),
            ),
            const SizedBox(height: 16),
            Text(label, textAlign: TextAlign.center, style: theme.textTheme.headlineMedium),
            const SizedBox(height: 8),
            Center(
              child: Wrap(
                spacing: 8,
                children: [
                  Chip(
                    avatar: Icon(categoryIcon(cat), size: 18),
                    label: Text(categoryName(cat)),
                    shape: const StadiumBorder(),
                  ),
                  if (state.isLauncher(widget.package))
                    const Chip(label: Text('Startbildschirm'), shape: StadiumBorder()),
                ],
              ),
            ),
            const SizedBox(height: 20),
            if (_perDay == null)
              const Center(child: CircularProgressIndicator())
            else
              ..._content(context),
          ],
        ),
      ),
    );
  }

  List<Widget> _content(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final perDay = _perDay!;
    final active = perDay.fold(Duration.zero, (s, d) => s + d.active);
    final service = perDay.fold(Duration.zero, (s, d) => s + d.service);
    final launches = perDay.fold(0, (s, d) => s + d.launches);
    final isDay = _period.kind == PeriodKind.day;
    final activeSessions =
        _sessions?.where((s) => s.type == SessionType.active).toList() ?? const <Session>[];
    final avgSession = launches == 0 ? null : active ~/ launches;
    final longest = activeSessions.isEmpty
        ? null
        : activeSessions.map((s) => s.duration).reduce((a, b) => a > b ? a : b);

    final chartValues = isDay
        ? hourlyTotals(activeSessions.map((s) => TimeSpan(s.start, s.end)), _period.start)
        : [for (final d in perDay) d.active];
    final days = _period.days;

    Widget tile(String label, String value, IconData icon) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.secondaryContainer.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Icon(icon, size: 20, color: c.onSecondaryContainer),
            const SizedBox(height: 8),
            Text(
              value,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.titleLarge!.copyWith(
                color: c.onSecondaryContainer,
                fontWeight: FontWeight.w800,
              ),
            ),
            Text(
              label,
              style: theme.textTheme.labelMedium!.copyWith(color: c.onSecondaryContainer),
            ),
          ],
        ),
      ),
    );

    return [
      GlassPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              'Aktiv genutzt',
              style: theme.textTheme.labelLarge!.copyWith(color: c.onSurfaceVariant),
            ),
            const SizedBox(height: 6),
            BigDuration(active, color: c.onSurface),
            const SizedBox(height: 18),
            Row(
              children: [
                tile('Geöffnet', '$launches×', Icons.touch_app_rounded),
                const SizedBox(width: 8),
                tile('Hintergrund', formatCompact(service), Icons.headphones_rounded),
              ],
            ),
            const SizedBox(height: 8),
            Row(
              children: [
                tile(
                  'Ø pro Öffnung',
                  avgSession == null ? '–' : formatCompact(avgSession),
                  Icons.timelapse_rounded,
                ),
                const SizedBox(width: 8),
                if (isDay)
                  tile(
                    'Längste Sitzung',
                    longest == null ? '–' : formatCompact(longest),
                    Icons.trending_up_rounded,
                  )
                else
                  tile(
                    'Tage genutzt',
                    '${perDay.where((d) => d.active > Duration.zero).length}',
                    Icons.calendar_month_rounded,
                  ),
              ],
            ),
          ],
        ),
      ),
      const SizedBox(height: 12),
      GlassPanel(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(isDay ? 'Über den Tag' : 'Verlauf', style: theme.textTheme.titleLarge),
            const SizedBox(height: 12),
            UsageBarChart(
              values: chartValues,
              height: 160,
              labelOf: isDay
                  ? (i) => i % 6 == 0 ? '$i' : null
                  : _period.kind == PeriodKind.week
                  ? (i) => weekdayShort(days[i])
                  : (i) => i % 7 == 0 ? '${i + 1}.' : null,
            ),
          ],
        ),
      ),
      if (isDay && (_sessions?.isNotEmpty ?? false)) ...[
        const SizedBox(height: 12),
        GlassPanel(
          padding: const EdgeInsets.fromLTRB(20, 20, 20, 8),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text('Sitzungen', style: theme.textTheme.titleLarge),
              const SizedBox(height: 4),
              for (final s in _sessions!.reversed)
                ListTile(
                  contentPadding: EdgeInsets.zero,
                  leading: Icon(
                    s.type == SessionType.active
                        ? Icons.touch_app_rounded
                        : Icons.headphones_rounded,
                    color: s.type == SessionType.active ? c.primary : c.tertiary,
                  ),
                  title: Text('${_hm(s.start)} – ${_hm(s.end)}'),
                  subtitle: Text(s.type == SessionType.active ? 'aktiv' : 'Hintergrund-Dienst'),
                  trailing: Text(
                    formatCompact(s.duration),
                    style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
            ],
          ),
        ),
      ],
    ];
  }

  String _hm(DateTime t) => formatTime(t).substring(0, 5);
}
