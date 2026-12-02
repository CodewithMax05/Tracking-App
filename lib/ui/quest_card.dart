import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/quests.dart';
import 'cookie_chip.dart';
import 'glass.dart';
import 'shapes.dart';

const _teal = Color(0xFF3FB3A4);

/// Die drei Tagesaufgaben mit Fortschritt und Abholen-Knöpfen.
class QuestCard extends StatelessWidget {
  final AppState state;
  final QuestDay day;

  const QuestCard({super.key, required this.state, required this.day});

  Future<void> _claim(BuildContext context, String id) async {
    final messenger = ScaffoldMessenger.of(context);
    final got = await state.claimQuestReward(id);
    if (got <= 0) return;
    HapticFeedback.mediumImpact();
    messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(
        SnackBar(behavior: SnackBarBehavior.floating, content: Text('+$got 🍪 abgeholt')),
      );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final done = day.quests.where((q) => q.done).length;
    return GlassPanel(
      tint: day.claimable > 0 ? _teal : null,
      padding: const EdgeInsets.fromLTRB(20, 16, 16, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Expanded(
                child: Text(
                  'Tagesaufgaben',
                  style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w800),
                ),
              ),
              Text(
                '$done von 3',
                style: theme.textTheme.labelLarge!.copyWith(color: c.onSurfaceVariant),
              ),
            ],
          ),
          Text(
            'Je +$questReward 🍪, alle drei +$questBonus 🍪 extra. Neue gibt es um Mitternacht.',
            style: theme.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant),
          ),
          const SizedBox(height: 8),
          for (final q in day.quests)
            Padding(
              padding: const EdgeInsets.symmetric(vertical: 6),
              child: Row(
                children: [
                  CookieBadge(
                    color: q.done ? _teal : c.surfaceContainerHighest,
                    size: 40,
                    child: Icon(
                      q.done ? Icons.check_rounded : q.icon,
                      size: 20,
                      color: q.done ? Colors.white : c.onSurfaceVariant,
                    ),
                  ),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          q.title,
                          style: theme.textTheme.bodyMedium!.copyWith(
                            fontWeight: FontWeight.w700,
                            decoration: q.claimed ? TextDecoration.lineThrough : null,
                          ),
                        ),
                        const SizedBox(height: 4),
                        ClipRRect(
                          borderRadius: BorderRadius.circular(4),
                          child: LinearProgressIndicator(
                            value: q.fraction,
                            minHeight: 5,
                            color: q.done ? _teal : c.primary,
                            backgroundColor: c.surfaceContainerHighest.withValues(alpha: 0.6),
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(q.progress, style: theme.textTheme.labelSmall),
                      ],
                    ),
                  ),
                  const SizedBox(width: 10),
                  if (q.done && !q.claimed)
                    ClaimButton(
                      label: '',
                      cookies: questReward,
                      onPressed: () => _claim(context, q.id),
                    )
                  else if (q.claimed)
                    Icon(Icons.check_circle_rounded, color: _teal)
                  else
                    Text(
                      '$questReward 🍪',
                      style: theme.textTheme.labelMedium!.copyWith(color: c.onSurfaceVariant),
                    ),
                ],
              ),
            ),
          if (day.allDone && !day.bonusClaimed) ...[
            const SizedBox(height: 6),
            SizedBox(
              width: double.infinity,
              child: ClaimButton(
                label: 'Bonus für alle drei',
                cookies: questBonus,
                onPressed: () => _claim(context, 'all'),
              ),
            ),
          ],
        ],
      ),
    );
  }
}
