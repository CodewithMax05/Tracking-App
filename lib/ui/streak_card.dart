import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/achievement_repository.dart';
import '../screens/shop_screen.dart';
import '../usage/achievements.dart';
import '../usage/shop.dart';
import '../util/days.dart';
import '../util/format.dart';
import 'glass.dart';
import 'shapes.dart';

const _flame = Color(0xFFFF8A3D);

/// Laufende und längste Serie; Antippen öffnet die Erklärung.
class StreakCard extends StatelessWidget {
  final AppState state;
  final AchievementsData data;

  const StreakCard({super.key, required this.state, required this.data});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final i = data.input;
    final done = i.todayAppTime >= streakMinimum;
    final String today;
    if (i.todayFrozen && !done) {
      today = '🛡️ Heute geschützt';
    } else if (done) {
      today = '✅ Heute geschafft';
    } else {
      today = 'Heute: ${formatDuration(i.todayAppTime)} von 1 h';
    }
    return GlassPanel(
      onTap: () => showStreakInfo(context, state, data),
      child: Row(
        children: [
          CookieBadge(
            color: i.currentStreak > 0 ? _flame : c.surfaceContainerHighest,
            size: 64,
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                const Text('🔥', style: TextStyle(fontSize: 18, height: 1.1)),
                Text(
                  '${i.currentStreak}',
                  style: theme.textTheme.titleLarge!.copyWith(
                    color: Colors.black87,
                    fontWeight: FontWeight.w900,
                    height: 1,
                  ),
                ),
              ],
            ),
          ),
          const SizedBox(width: 16),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  i.currentStreak == 1 ? '1 Tag Serie' : '${i.currentStreak} Tage Serie',
                  style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w800),
                ),
                Text(
                  'Rekord: ${i.bestStreak} ${i.bestStreak == 1 ? 'Tag' : 'Tage'}',
                  style: theme.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant),
                ),
                const SizedBox(height: 6),
                if (!done && !i.todayFrozen) ...[
                  ClipRRect(
                    borderRadius: BorderRadius.circular(4),
                    child: LinearProgressIndicator(
                      value: i.todayAppTime.inSeconds / streakMinimum.inSeconds,
                      minHeight: 6,
                      color: _flame,
                      backgroundColor: c.surfaceContainerHighest.withValues(alpha: 0.6),
                    ),
                  ),
                  const SizedBox(height: 4),
                ],
                Text(today, style: theme.textTheme.labelMedium),
              ],
            ),
          ),
          Icon(Icons.info_outline_rounded, color: c.onSurfaceVariant),
        ],
      ),
    );
  }
}

/// Erklärung zur Serie, kommt von unten.
void showStreakInfo(BuildContext context, AppState state, AchievementsData data) {
  showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) {
      final theme = Theme.of(context);
      final c = theme.colorScheme;
      final i = data.input;
      final done = i.todayAppTime >= streakMinimum;
      final dranbleiber = data.progress.firstWhere((p) => p.def.id == 'streak');
      final nextGoal = dranbleiber.complete ? null : dranbleiber.def.tiers[dranbleiber.tier];
      final freeze = shopItem('booster:streak')!;
      final now = DateTime.now();
      final week = [for (var d = 13; d >= 0; d--) addDays(dayStart(now), -d)];
      final frozen = state.rewards.frozenDays;
      Widget para(String title, String text) => Padding(
        padding: const EdgeInsets.only(top: 14),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(title, style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w800)),
            const SizedBox(height: 2),
            Text(text, style: theme.textTheme.bodyMedium),
          ],
        ),
      );
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  const Text('🔥', style: TextStyle(fontSize: 40)),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${i.currentStreak} ${i.currentStreak == 1 ? 'Tag' : 'Tage'} am Stück',
                          style: theme.textTheme.headlineSmall,
                        ),
                        Text(
                          'Dein Rekord: ${i.bestStreak} ${i.bestStreak == 1 ? 'Tag' : 'Tage'}',
                          style: theme.textTheme.bodyMedium!.copyWith(color: c.onSurfaceVariant),
                        ),
                      ],
                    ),
                  ),
                ],
              ),
              const SizedBox(height: 16),
              // Die letzten 14 Tage als Punkte
              Text('Letzte 14 Tage', style: theme.textTheme.labelLarge),
              const SizedBox(height: 8),
              Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final d in week)
                    Builder(
                      builder: (context) {
                        final k = dayKey(d);
                        final counted = (state.dayTotals[k] ?? Duration.zero) >= streakMinimum;
                        final isFrozen = frozen.contains(k) && !counted;
                        return Tooltip(
                          message: formatDay(d),
                          child: Container(
                            width: 18,
                            height: 18,
                            alignment: Alignment.center,
                            decoration: BoxDecoration(
                              shape: BoxShape.circle,
                              color: counted
                                  ? _flame
                                  : isFrozen
                                  ? c.primary
                                  : c.surfaceContainerHighest,
                              border: dayKey(d) == dayKey(now)
                                  ? Border.all(color: c.onSurface, width: 2)
                                  : null,
                            ),
                            child: isFrozen
                                ? Icon(Icons.shield_rounded, size: 11, color: c.onPrimary)
                                : null,
                          ),
                        );
                      },
                    ),
                ],
              ),
              para(
                'So funktioniert es',
                'Ein Tag zählt, wenn du an ihm mindestens 1 Stunde Apps nutzt '
                    '(der Startbildschirm zählt nicht). Verpasst du einen Tag, '
                    'beginnt die Serie wieder bei 0. Für heute hast du bis Mitternacht Zeit.',
              ),
              para(
                'Heute',
                i.todayFrozen && !done
                    ? 'Heute ist durch den Serien-Schutz gesichert.'
                    : done
                    ? 'Geschafft! Heute zählt schon für deine Serie.'
                    : 'Bisher ${formatDuration(i.todayAppTime)} – noch '
                          '${formatDuration(streakMinimum - i.todayAppTime)}, dann zählt der Tag.',
              ),
              para(
                'Erfolg „Dranbleiber“',
                nextGoal == null
                    ? 'Alle Stufen geschafft – 100 Tage am Stück!'
                    : 'Deine längste Serie zählt für den Erfolg. Nächste Stufe: '
                          '$nextGoal Tage am Stück.',
              ),
              para(
                'Serien-Schutz',
                'Schaffst du heute keine Stunde? Mit dem Serien-Schutz aus dem Shop '
                    '(${freeze.price} 🍪, ab Level ${freeze.minLevel}) zählt der Tag trotzdem.',
              ),
              if (state.shopOpen && !done && !i.todayFrozen) ...[
                const SizedBox(height: 12),
                FilledButton.tonalIcon(
                  onPressed: () {
                    final nav = Navigator.of(context)..pop();
                    nav.push(MaterialPageRoute<void>(builder: (_) => ShopScreen(state: state)));
                  },
                  icon: const Icon(Icons.shield_rounded),
                  label: const Text('Zum Shop'),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
