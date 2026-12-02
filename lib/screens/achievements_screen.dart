import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/achievement_repository.dart';
import '../ui/glass.dart';
import '../ui/responsive.dart';
import '../ui/shapes.dart';
import '../usage/achievements.dart';
import '../util/format.dart';

/// Farben der Stufen (Bronze bis Diamant), leicht an das Farbschema angepasst.
Color tierColor(ColorScheme c, int tier) {
  const base = [
    Color(0xFFCD7F32), // Bronze
    Color(0xFFB8C2CC), // Silber
    Color(0xFFF2C14E), // Gold
    Color(0xFF6FD3C6), // Platin
    Color(0xFF8FB4FF), // Diamant
  ];
  if (tier <= 0) return c.surfaceContainerHighest;
  return Color.lerp(base[(tier - 1).clamp(0, 4)], c.primary, 0.12)!;
}

/// Seite "Erfolge": Level, Erfahrungspunkte und alle Abzeichen.
class AchievementsScreen extends StatelessWidget {
  final AppState state;

  const AchievementsScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final data = state.achievements;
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
                    Text(
                      'ERFOLGE',
                      style: theme.textTheme.labelMedium!.copyWith(
                        color: c.primary,
                        letterSpacing: 1.5,
                        fontWeight: FontWeight.w800,
                      ),
                    ),
                    Text(
                      data == null ? 'Erfolge' : 'Level ${data.level.$1}',
                      style: theme.textTheme.headlineLarge,
                    ),
                    if (data != null)
                      Text(
                        '${data.unlockedTiers} von ${data.totalTiers} Stufen freigeschaltet',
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
                _LevelCard(data: data),
                if (data.recent.isNotEmpty) ...[
                  const SizedBox(height: 12),
                  _RecentCard(data: data),
                ],
                const SizedBox(height: 12),
                for (final group in ['Allgemein', 'Kategorien']) ...[
                  Padding(
                    padding: const EdgeInsets.fromLTRB(4, 12, 4, 10),
                    child: Text(
                      group == 'Kategorien' ? 'Kategorie-Erfolge' : 'Allgemeine Erfolge',
                      style: theme.textTheme.titleLarge,
                    ),
                  ),
                  LayoutBuilder(
                    builder: (context, box) {
                      final cols = (box.maxWidth / 200).floor().clamp(2, 5);
                      final w = (box.maxWidth - (cols - 1) * 12) / cols;
                      return Wrap(
                        spacing: 12,
                        runSpacing: 12,
                        children: [
                          for (final p in data.progress.where((p) => p.def.group == group))
                            SizedBox(
                              width: w,
                              child: _AchievementCard(progress: p, data: data),
                            ),
                        ],
                      );
                    },
                  ),
                ],
              ],
            ],
          ),
        );
      },
    );
  }
}

class _LevelCard extends StatelessWidget {
  final AchievementsData data;

  const _LevelCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final (level, inLevel, needed) = data.level;
    final missing = needed - inLevel;
    return GlassPanel(
      child: Row(
        children: [
          CookieBadge(
            color: c.primary,
            size: 112,
            waves: 12,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  'LEVEL',
                  style: theme.textTheme.labelSmall!.copyWith(
                    color: c.onPrimary,
                    letterSpacing: 1.5,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  '$level',
                  style: theme.textTheme.displaySmall!.copyWith(color: c.onPrimary, height: 1),
                ),
              ],
            ),
          ),
          const SizedBox(width: 20),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text('${data.xp} XP', style: theme.textTheme.headlineSmall),
                const SizedBox(height: 8),
                ClipRRect(
                  borderRadius: BorderRadius.circular(8),
                  child: LinearProgressIndicator(
                    value: needed == 0 ? 0 : inLevel / needed,
                    minHeight: 12,
                    color: c.primary,
                    backgroundColor: c.surfaceContainerHighest.withValues(alpha: 0.6),
                  ),
                ),
                const SizedBox(height: 8),
                Text('Noch $missing XP bis Level ${level + 1}', style: theme.textTheme.bodyMedium),
                Text(
                  '1 XP pro Minute App-Zeit, 50 XP pro Erfolgsstufe',
                  style: theme.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _RecentCard extends StatelessWidget {
  final AchievementsData data;

  const _RecentCard({required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return GlassPanel(
      padding: const EdgeInsets.fromLTRB(20, 16, 0, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text('Zuletzt freigeschaltet', style: theme.textTheme.titleMedium),
          const SizedBox(height: 12),
          SizedBox(
            height: 92,
            child: ListView(
              scrollDirection: Axis.horizontal,
              children: [
                for (final (def, tier, at) in data.recent.take(10))
                  Padding(
                    padding: const EdgeInsets.only(right: 14),
                    child: SizedBox(
                      width: 76,
                      child: Column(
                        children: [
                          CookieBadge(
                            color: tierColor(c, tier),
                            size: 52,
                            child: Icon(def.icon, size: 24, color: Colors.black87),
                          ),
                          const SizedBox(height: 4),
                          Text(
                            def.title,
                            maxLines: 1,
                            overflow: TextOverflow.ellipsis,
                            textAlign: TextAlign.center,
                            style: theme.textTheme.labelSmall!.copyWith(
                              fontWeight: FontWeight.w700,
                            ),
                          ),
                          Text(
                            formatDay(at),
                            style: theme.textTheme.labelSmall!.copyWith(color: c.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                  ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

class _AchievementCard extends StatelessWidget {
  final AchievementProgress progress;
  final AchievementsData data;

  const _AchievementCard({required this.progress, required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final p = progress;
    final def = p.def;
    final locked = p.tier == 0;
    return GlassPanel(
      padding: const EdgeInsets.all(16),
      onTap: () => _showTiers(context),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              CookieBadge(
                color: tierColor(c, p.tier),
                size: 52,
                waves: p.complete ? 12 : 9,
                child: Icon(
                  def.icon,
                  size: 24,
                  color: locked ? c.onSurfaceVariant : Colors.black87,
                ),
              ),
              const Spacer(),
              // Stufen als Punkte
              for (var i = 1; i <= def.tiers.length; i++)
                Padding(
                  padding: const EdgeInsets.only(left: 3),
                  child: Icon(
                    i <= p.tier ? Icons.star_rounded : Icons.star_outline_rounded,
                    size: 14,
                    color: i <= p.tier ? tierColor(c, i) : c.outlineVariant,
                  ),
                ),
            ],
          ),
          const SizedBox(height: 10),
          Text(
            def.title,
            style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w800),
          ),
          Text(
            p.complete ? 'Alle Stufen geschafft!' : def.describe(p.tier),
            maxLines: 2,
            style: theme.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant),
          ),
          const SizedBox(height: 10),
          ClipRRect(
            borderRadius: BorderRadius.circular(4),
            child: LinearProgressIndicator(
              value: p.fraction,
              minHeight: 6,
              color: p.complete ? tierColor(c, 5) : c.primary,
              backgroundColor: c.surfaceContainerHighest.withValues(alpha: 0.6),
            ),
          ),
          const SizedBox(height: 4),
          Text(
            p.complete
                ? def.format(p.value)
                : '${def.format(p.value)} / ${def.format(def.tiers[p.tier])}',
            style: theme.textTheme.labelSmall,
          ),
        ],
      ),
    );
  }

  String _tierStatus(int i) {
    if (i >= progress.tier) return 'Noch nicht erreicht';
    final at = data.unlockedAt['${progress.def.id}#${i + 1}'];
    return at == null ? 'Geschafft' : 'Freigeschaltet ${formatDay(at)}';
  }

  void _showTiers(BuildContext context) {
    final def = progress.def;
    showModalBottomSheet<void>(
      context: context,
      showDragHandle: true,
      builder: (context) {
        final theme = Theme.of(context);
        final c = theme.colorScheme;
        return SafeArea(
          child: Padding(
            padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(def.title, style: theme.textTheme.headlineSmall),
                Text(
                  'Aktuell: ${def.format(progress.value)}',
                  style: theme.textTheme.bodyMedium!.copyWith(color: c.onSurfaceVariant),
                ),
                const SizedBox(height: 12),
                for (var i = 0; i < def.tiers.length; i++)
                  ListTile(
                    contentPadding: EdgeInsets.zero,
                    leading: CookieBadge(
                      color: tierColor(c, i < progress.tier ? i + 1 : 0),
                      size: 40,
                      child: Icon(
                        def.icon,
                        size: 18,
                        color: i < progress.tier ? Colors.black87 : c.onSurfaceVariant,
                      ),
                    ),
                    title: Text('${tierNames[i]}: ${def.describe(i)}'),
                    subtitle: Text(_tierStatus(i)),
                  ),
              ],
            ),
          ),
        );
      },
    );
  }
}
