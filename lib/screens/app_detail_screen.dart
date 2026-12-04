import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/block_pin.dart';
import '../ui/app_icon.dart';
import '../ui/charts.dart';
import '../ui/glass.dart';
import '../ui/limit_picker.dart';
import '../ui/responsive.dart';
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
        // Glas statt durchsichtig: gescrollter Inhalt verschwimmt darunter
        flexibleSpace: const GlassPanel(
          padding: EdgeInsets.zero,
          borderRadius: BorderRadius.zero,
          opacity: 0.5,
          border: false,
          child: SizedBox.expand(),
        ),
        title: Text(_period.title(DateTime.now())),
      ),
      body: GlassBackground(
        child: ListenableBuilder(
          listenable: state,
          builder: (context, _) => LayoutBuilder(
            builder: (context, box) {
              final pad = MediaQuery.paddingOf(context);
              final wide = box.maxWidth >= twoColumnBreakpoint;
              final icon = CookieBadge(
                color: c.primaryContainer,
                size: wide ? 96 : 132,
                waves: 12,
                child: Hero(
                  tag: 'icon-${widget.package}',
                  child: AppIcon(
                    cache: state.icons,
                    package: widget.package,
                    label: label,
                    size: wide ? 56 : 76,
                  ),
                ),
              );
              final chips = Wrap(
                spacing: 8,
                children: [
                  ActionChip(
                    avatar: Icon(categoryIcon(cat), size: 18),
                    label: Text(categoryName(cat)),
                    shape: const StadiumBorder(),
                    tooltip: 'Kategorie ändern',
                    onPressed: () => _pickCategory(context),
                  ),
                  if (state.isLauncher(widget.package))
                    const Chip(label: Text('Startbildschirm'), shape: StadiumBorder()),
                ],
              );
              final header = wide
                  ? Row(
                      children: [
                        icon,
                        const SizedBox(width: 16),
                        Expanded(
                          child: Column(
                            crossAxisAlignment: CrossAxisAlignment.start,
                            children: [
                              Text(label, style: theme.textTheme.headlineMedium),
                              const SizedBox(height: 6),
                              chips,
                            ],
                          ),
                        ),
                      ],
                    )
                  : Column(
                      children: [
                        icon,
                        const SizedBox(height: 16),
                        Text(
                          label,
                          textAlign: TextAlign.center,
                          style: theme.textTheme.headlineMedium,
                        ),
                        const SizedBox(height: 8),
                        chips,
                        const SizedBox(height: 8),
                      ],
                    );
              final (left, right) = _perDay == null
                  ? (<Widget>[const Center(child: CircularProgressIndicator())], <Widget>[])
                  : _content(context);
              return ListView(
                padding: EdgeInsets.fromLTRB(
                  16 + pad.left,
                  pad.top + kToolbarHeight + 8,
                  16 + pad.right,
                  32 + pad.bottom,
                ),
                children: [
                  TwoColumns(left: [header, ...left], right: right),
                ],
              );
            },
          ),
        ),
      ),
    );
  }

  /// Karten für linke und rechte Spalte (hochkant untereinander).
  (List<Widget>, List<Widget>) _content(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final perDay = _perDay!;
    final active = perDay.fold(Duration.zero, (s, d) => s + d.active);
    final service = perDay.fold(Duration.zero, (s, d) => s + d.service);
    final launches = perDay.fold(0, (s, d) => s + d.launches);
    final notifications = perDay.fold(0, (s, d) => s + d.notifications);
    final media = perDay.fold(Duration.zero, (s, d) => s + d.media);
    final isDay = _period.kind == PeriodKind.day;
    final messenger = state.category(widget.package) == AppCategory.communication;
    final activeSessions =
        _sessions?.where((s) => s.type == SessionType.active).toList() ?? const <Session>[];
    final avgSession = launches == 0 ? null : active ~/ launches;
    final longest = activeSessions.isEmpty
        ? null
        : activeSessions.map((s) => s.duration).reduce((a, b) => a > b ? a : b);

    final days = _period.days;
    final chartValues = isDay
        ? hourlyTotals(activeSessions.map((s) => TimeSpan(s.start, s.end)), _period.start)
        : _period.kind == PeriodKind.year
        ? monthlySums([for (var i = 0; i < perDay.length; i++) (days[i], perDay[i].active)])
        : [for (final d in perDay) d.active];

    Widget tile(String label, String value) => Expanded(
      child: Container(
        padding: const EdgeInsets.all(14),
        decoration: BoxDecoration(
          color: c.secondaryContainer.withValues(alpha: 0.75),
          borderRadius: BorderRadius.circular(22),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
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

    final mediaPlays = perDay.fold(0, (s, d) => s + d.mediaPlays);
    final reactions = perDay.fold(0, (s, d) => s + d.reactions);
    final reactionTime = perDay.fold(Duration.zero, (s, d) => s + d.reactionTime);
    final scroll = perDay.fold(0, (s, d) => s + d.scrollMarathons);
    final scrollApp = isScrollApp(widget.package, state.category(widget.package));
    final counted = state.mediaAccess || notifications > 0;
    final extra = <Widget>[
      if (notifications > 0 || messenger)
        tile(
          // Bei Messengern ist jede Benachrichtigung meist eine Nachricht
          messenger ? 'Nachrichten (ca.)' : 'Benachrichtigungen',
          counted ? '$notifications' : '–',
        ),
      // Wie schnell du nach einer Nachricht reinschaust (Median wäre
      // genauer, Durchschnitt reicht für ein Gefühl)
      if (messenger || reactions > 0)
        tile('Reaktionszeit Ø', reactions == 0 ? '–' : formatCompact(reactionTime ~/ reactions)),
      if (media > Duration.zero) tile('Medien abgespielt', formatCompact(media)),
      if (mediaPlays > 0) tile('Wiedergaben', '$mediaPlays×'),
      if (scrollApp) tile('Scroll-Marathons', '$scroll'),
    ];

    final statsCard = GlassPanel(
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
              tile('Öffnungen', '$launches×'),
              const SizedBox(width: 8),
              tile('Hintergrund', formatCompact(service)),
            ],
          ),
          const SizedBox(height: 8),
          Row(
            children: [
              tile('Ø pro Öffnung', avgSession == null ? '–' : formatCompact(avgSession)),
              const SizedBox(width: 8),
              if (isDay)
                tile('Längste Sitzung', longest == null ? '–' : formatCompact(longest))
              else
                tile('Tage genutzt', '${perDay.where((d) => d.active > Duration.zero).length}'),
            ],
          ),
          // Weitere Kennzahlen, je nach App (Messenger, Medien, Social Media)
          for (var i = 0; i < extra.length; i += 2) ...[
            const SizedBox(height: 8),
            Row(
              children: [
                extra[i],
                if (i + 1 < extra.length) ...[const SizedBox(width: 8), extra[i + 1]],
              ],
            ),
          ],
          // Ohne Benachrichtigungszugriff wird nichts gezählt
          if (messenger && !state.mediaAccess)
            Padding(
              padding: const EdgeInsets.only(top: 4),
              child: TextButton.icon(
                onPressed: () => state.system.openGuided(
                  'media',
                  hint: 'Bei GetAddicted den Benachrichtigungszugriff erlauben',
                ),
                icon: const Icon(Icons.notifications_active_outlined, size: 18),
                label: const Text('Zugriff erlauben, um Nachrichten zu zählen'),
              ),
            ),
        ],
      ),
    );
    final chartCard = GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(isDay ? 'Über den Tag' : 'Verlauf', style: theme.textTheme.titleLarge),
          const SizedBox(height: 12),
          if (isDay)
            CumulativeDayChart(
              hourly: chartValues,
              height: 170,
              until: _period.contains(DateTime.now())
                  ? DateTime.now().hour + DateTime.now().minute / 60
                  : null,
            )
          else
            UsageBarChart(
              values: chartValues,
              height: 160,
              labelOf: isDay
                  ? (i) => i % 6 == 0 ? '$i' : null
                  : _period.kind == PeriodKind.year
                  ? (i) => monthLetter(i + 1)
                  : _period.kind == PeriodKind.week
                  ? (i) => weekdayShort(days[i])
                  : (i) => i % 7 == 0 ? '${i + 1}.' : null,
            ),
        ],
      ),
    );
    final sessionsCard = !(isDay && (_sessions?.isNotEmpty ?? false))
        ? null
        : GlassPanel(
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
          );
    return ([statsCard, _limitCard(context), ?_networkCard(context)], [chartCard, ?sessionsCard]);
  }

  /// Tageslimit dieser App (M4).
  Widget _limitCard(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final minutes = state.limits[widget.package];
    final status = state.insights?.limits.where((l) => l.package == widget.package).firstOrNull;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.timer_outlined, color: c.primary),
              const SizedBox(width: 10),
              Expanded(child: Text('Tageslimit', style: theme.textTheme.titleLarge)),
              FilledButton.tonal(
                onPressed: () => _pickLimit(context, minutes),
                child: Text(minutes == null ? 'Festlegen' : 'Ändern'),
              ),
            ],
          ),
          const SizedBox(height: 8),
          if (minutes == null)
            Text(
              state.block.enabled
                  ? 'Kein Limit. Mit Limit wird die App gesperrt, sobald es erreicht ist.'
                  : 'Kein Limit. Mit Limit bekommst du eine Benachrichtigung, sobald es erreicht ist.',
              style: theme.textTheme.bodyMedium!.copyWith(color: c.onSurfaceVariant),
            )
          else ...[
            Text(
              status == null
                  ? '${formatCompact(Duration(minutes: minutes))} pro Tag'
                  : '${formatCompact(status.used)} von ${formatCompact(status.limit)} heute',
              style: theme.textTheme.titleMedium,
            ),
            if (status != null) ...[
              const SizedBox(height: 8),
              ClipRRect(
                borderRadius: BorderRadius.circular(6),
                child: LinearProgressIndicator(
                  value: status.fraction.clamp(0.0, 1.0),
                  minHeight: 10,
                  color: status.exceeded ? c.error : c.primary,
                  backgroundColor: c.surfaceContainerHighest.withValues(alpha: 0.6),
                ),
              ),
            ],
          ],
        ],
      ),
    );
  }

  Future<void> _pickCategory(BuildContext context) async {
    final current = state.category(widget.package);
    final custom = state.hasCategoryChoice(widget.package);
    // -2 = zurück auf automatisch
    final picked = await showModalBottomSheet<int>(
      context: context,
      showDragHandle: true,
      isScrollControlled: true,
      builder: (context) {
        final theme = Theme.of(context);
        return SafeArea(
          child: SingleChildScrollView(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  'Kategorie für ${state.label(widget.package)}',
                  style: theme.textTheme.titleLarge,
                ),
                const SizedBox(height: 4),
                Text(
                  custom ? 'Selbst gewählt' : 'Automatisch erkannt',
                  style: theme.textTheme.bodyMedium!.copyWith(
                    color: theme.colorScheme.onSurfaceVariant,
                  ),
                ),
                const SizedBox(height: 16),
                Wrap(
                  spacing: 8,
                  runSpacing: 8,
                  children: [
                    for (final c in selectableCategories)
                      ChoiceChip(
                        avatar: Icon(categoryIcon(c), size: 18),
                        label: Text(categoryName(c)),
                        selected: current == c,
                        shape: const StadiumBorder(),
                        onSelected: (_) => Navigator.pop(context, c),
                      ),
                  ],
                ),
                if (custom) ...[
                  const SizedBox(height: 16),
                  TextButton.icon(
                    onPressed: () => Navigator.pop(context, -2),
                    icon: const Icon(Icons.auto_fix_high_rounded),
                    label: const Text('Wieder automatisch erkennen'),
                  ),
                ],
              ],
            ),
          ),
        );
      },
    );
    if (picked == null) return;
    await state.setCategory(widget.package, picked == -2 ? null : picked);
  }

  Future<void> _pickLimit(BuildContext context, int? current) async {
    final picked = await pickLimit(
      context,
      title: 'Tageslimit für ${state.label(widget.package)}',
      current: current,
    );
    if (picked == null) return;
    final minutes = picked == 0 ? null : picked;
    // Bei aktiver Sperre: Lockern oder Entfernen nur mit Sperr-PIN
    if (state.limitChangeNeedsPin(widget.package, minutes)) {
      if (!context.mounted) return;
      final ok = await confirmBlockPin(
        context,
        state,
        reason: minutes == null ? 'Um das Limit zu entfernen' : 'Um das Limit zu erhöhen',
      );
      if (!ok) return;
    }
    await state.setLimit(widget.package, minutes);
  }

  /// Datenvolumen dieser App im Zeitraum (null = keins).
  Widget? _networkCard(BuildContext context) {
    final n = state.data?.period == _period
        ? state.data!.network.where((x) => x.package == widget.package).firstOrNull
        : null;
    if (n == null || n.total == 0) return null;
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    Widget cell(String label, int v) => Expanded(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            formatBytes(v),
            style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w800),
          ),
          Text(label, style: theme.textTheme.labelSmall!.copyWith(color: c.onSurfaceVariant)),
        ],
      ),
    );
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.swap_vert_rounded, color: c.primary),
              const SizedBox(width: 10),
              Expanded(child: Text('Datenvolumen', style: theme.textTheme.titleLarge)),
              Text(formatBytes(n.total), style: theme.textTheme.titleLarge),
            ],
          ),
          const SizedBox(height: 12),
          Row(children: [cell('WLAN', n.wifi), cell('Mobil', n.mobile)]),
          const SizedBox(height: 8),
          Row(
            children: [cell('im Vordergrund', n.foreground), cell('im Hintergrund', n.background)],
          ),
        ],
      ),
    );
  }

  String _hm(DateTime t) => formatTime(t).substring(0, 5);
}
