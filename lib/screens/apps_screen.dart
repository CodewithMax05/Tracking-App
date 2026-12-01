import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/glass.dart';
import '../ui/period_header.dart';
import '../ui/period_strip.dart';
import '../ui/responsive.dart';
import '../usage/period_stats.dart';
import '../util/format.dart';
import 'dashboard_screen.dart';

enum _Sort { active, background, launches }

/// Alle Apps im gewählten Zeitraum, sortierbar.
class AppsScreen extends StatefulWidget {
  final AppState state;

  const AppsScreen({super.key, required this.state});

  @override
  State<AppsScreen> createState() => _AppsScreenState();
}

class _AppsScreenState extends State<AppsScreen> {
  _Sort _sort = _Sort.active;

  @override
  Widget build(BuildContext context) {
    final state = widget.state;
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final apps = _sorted(state.data?.apps ?? const []);
        int key(AppTotal a) => switch (_sort) {
          _Sort.active => a.active.inSeconds,
          _Sort.background => a.service.inSeconds,
          _Sort.launches => a.launches,
        };
        final maxKey = apps.isEmpty ? 0 : key(apps.first);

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
                    child: PeriodHeader(state: state, eyebrow: 'Apps'),
                  ),
                ),
                SliverToBoxAdapter(
                  child: Padding(
                    padding: const EdgeInsets.fromLTRB(16, 16, 16, 4),
                    child: Wrap(
                      spacing: 8,
                      crossAxisAlignment: WrapCrossAlignment.center,
                      children: [
                        Text('Sortieren nach', style: theme.textTheme.labelLarge),
                        for (final (s, label, icon) in const [
                          (_Sort.active, 'Nutzungszeit', Icons.touch_app_rounded),
                          (_Sort.background, 'Hintergrund', Icons.headphones_rounded),
                          (_Sort.launches, 'Öffnungen', Icons.open_in_new_rounded),
                        ])
                          ChoiceChip(
                            avatar: Icon(icon, size: 18),
                            label: Text(label),
                            selected: _sort == s,
                            shape: const StadiumBorder(),
                            onSelected: (_) => setState(() => _sort = s),
                          ),
                      ],
                    ),
                  ),
                ),
                SliverPadding(
                  padding: EdgeInsets.fromLTRB(16, 8, 16, bottomSpace(context)),
                  sliver: SliverToBoxAdapter(
                    child: apps.isEmpty
                        ? Padding(
                            padding: const EdgeInsets.all(32),
                            child: Text(
                              'Keine Apps in diesem Zeitraum.',
                              textAlign: TextAlign.center,
                              style: theme.textTheme.bodyLarge!.copyWith(color: c.onSurfaceVariant),
                            ),
                          )
                        : GlassPanel(
                            padding: const EdgeInsets.fromLTRB(12, 8, 8, 8),
                            child: Column(
                              children: [
                                for (final a in apps)
                                  AppUsageRow(
                                    state: state,
                                    app: a,
                                    fraction: maxKey == 0 ? 0 : key(a) / maxKey,
                                    subtitle: _subtitle(state, a),
                                    value: _sort == _Sort.background ? a.service : null,
                                  ),
                              ],
                            ),
                          ),
                  ),
                ),
              ],
            ),
          ),
        );
      },
    );
  }

  List<AppTotal> _sorted(List<AppTotal> apps) {
    final list = switch (_sort) {
      _Sort.active =>
        apps.where((a) => a.active > Duration.zero).toList()
          ..sort((a, b) => b.active.compareTo(a.active)),
      _Sort.background =>
        apps.where((a) => a.service > Duration.zero).toList()
          ..sort((a, b) => b.service.compareTo(a.service)),
      _Sort.launches =>
        apps.where((a) => a.launches > 0).toList()
          ..sort((a, b) => b.launches.compareTo(a.launches)),
    };
    return list;
  }

  String _subtitle(AppState state, AppTotal a) {
    final parts = <String>[
      if (state.isLauncher(a.package)) 'Startbildschirm',
      '${a.launches}× geöffnet',
      if (a.service > Duration.zero && _sort != _Sort.background)
        'Hintergrund ${formatCompact(a.service)}',
      if (_sort == _Sort.background) 'aktiv ${formatCompact(a.active)}',
    ];
    return parts.join(' · ');
  }
}
