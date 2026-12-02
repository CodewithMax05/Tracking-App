import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/cookie_chip.dart';
import '../ui/glass.dart';
import '../ui/responsive.dart';
import '../ui/shapes.dart';
import '../usage/shop.dart';
import '../util/format.dart';

/// Shop (ab Level 5): Farbthemen, Abzeichen-Formen, Titel und Booster für
/// Cookies. Gekauftes wird gleich angelegt und kann jederzeit gewechselt
/// werden.
class ShopScreen extends StatelessWidget {
  final AppState state;

  const ShopScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final theme = Theme.of(context);
        return Scaffold(
          appBar: AppBar(
            title: const Text('Shop'),
            actions: [
              Padding(
                padding: const EdgeInsets.only(right: 16),
                child: CookieChip(balance: state.rewards.balance),
              ),
            ],
          ),
          body: GlassBackground(
            child: MaxWidth(
              width: 900,
              child: ListView(
                padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
                children: [
                  _EarnCard(state: state),
                  for (final (kind, title) in const [
                    (ShopKind.theme, 'Farbthemen'),
                    (ShopKind.shape, 'Abzeichen-Formen'),
                    (ShopKind.title, 'Titel'),
                    (ShopKind.booster, 'Booster'),
                  ]) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
                      child: Text(title, style: theme.textTheme.titleLarge),
                    ),
                    LayoutBuilder(
                      builder: (context, box) {
                        final cols = (box.maxWidth / 180).floor().clamp(2, 5);
                        final w = (box.maxWidth - (cols - 1) * 12) / cols;
                        final items = shopItems.where(
                          (i) =>
                              i.kind == kind ||
                              (kind == ShopKind.booster && i.kind == ShopKind.streakFreeze),
                        );
                        return Wrap(
                          spacing: 12,
                          runSpacing: 12,
                          children: [
                            for (final item in items)
                              SizedBox(
                                width: w,
                                child: _ItemTile(state: state, item: item),
                              ),
                          ],
                        );
                      },
                    ),
                  ],
                  const SizedBox(height: 20),
                  _HistoryCard(state: state),
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// So verdient man Cookies + Stand der goldenen Stunde
class _EarnCard extends StatelessWidget {
  final AppState state;

  const _EarnCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final now = DateTime.now();
    final golden = goldenHourOf(now);
    final String goldenText;
    if (now.hour == golden) {
      goldenText = '✨ Läuft gerade! Bis $golden:59 Uhr zählt jede Minute doppelt.';
    } else if (now.hour > golden) {
      goldenText = 'Heute war sie von $golden bis ${golden + 1} Uhr. Morgen gibt es eine neue.';
    } else {
      goldenText = 'Kommt heute noch – irgendwann zwischen 9 und 22 Uhr. Lass dich überraschen!';
    }
    final line = theme.textTheme.bodyMedium;
    return GlassPanel(
      tint: now.hour == golden ? cookieGold : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'So bekommst du Cookies',
            style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text('🍪 $cookiesPerHour pro volle Stunde App-Zeit', style: line),
          Text(
            '🏆 ${tierCookies.first}–${tierCookies.last} pro abgeholter Erfolgsstufe',
            style: line,
          ),
          Text('🎉 50 × Level bei jedem Level-Aufstieg', style: line),
          Text('📈 $recordBonus für einen neuen Tagesrekord', style: line),
          const Divider(height: 24),
          Text(
            'Goldene Stunde',
            style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 2),
          Text(goldenText, style: line!.copyWith(color: c.onSurfaceVariant)),
        ],
      ),
    );
  }
}

class _ItemTile extends StatelessWidget {
  final AppState state;
  final ShopItem item;

  const _ItemTile({required this.state, required this.item});

  bool get _equipped => switch (item.kind) {
    ShopKind.theme => state.rewards.theme == item.id,
    ShopKind.shape => state.rewards.shape == item.id,
    ShopKind.title => state.rewards.title == item.id,
    _ => false,
  };

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final r = state.rewards;
    final owned = !item.consumable && r.owns(item.id);
    final lockedByLevel = state.level < item.minLevel;
    final affordable = r.balance >= item.price;
    final equipped = _equipped;

    final String status;
    if (equipped) {
      status = 'Aktiv';
    } else if (owned) {
      status = 'Anlegen';
    } else if (lockedByLevel) {
      status = 'Ab Level ${item.minLevel}';
    } else {
      status = '${item.price} 🍪';
    }

    return Opacity(
      opacity: lockedByLevel && !owned ? 0.55 : 1,
      child: GlassPanel(
        padding: const EdgeInsets.all(14),
        tint: equipped ? c.primary : null,
        onTap: () => _onTap(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                _preview(c),
                const Spacer(),
                if (equipped) Icon(Icons.check_circle_rounded, color: c.primary),
                if (lockedByLevel && !owned)
                  Icon(Icons.lock_rounded, size: 18, color: c.onSurfaceVariant),
              ],
            ),
            const SizedBox(height: 10),
            Text(
              item.name,
              style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w800),
            ),
            Text(
              item.description,
              maxLines: 2,
              overflow: TextOverflow.ellipsis,
              style: theme.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant),
            ),
            const SizedBox(height: 8),
            Text(
              status,
              style: theme.textTheme.labelLarge!.copyWith(
                fontWeight: FontWeight.w800,
                color: equipped
                    ? c.primary
                    : (!owned && !lockedByLevel && !affordable)
                    ? c.onSurfaceVariant
                    : c.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _preview(ColorScheme c) {
    switch (item.kind) {
      case ShopKind.theme:
        final scheme = ColorScheme.fromSeed(
          seedColor: item.seed!,
          brightness: c.brightness,
          dynamicSchemeVariant: DynamicSchemeVariant.vibrant,
        );
        return Container(
          width: 52,
          height: 52,
          decoration: BoxDecoration(
            shape: BoxShape.circle,
            gradient: LinearGradient(
              colors: [scheme.primary, scheme.tertiary],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
            border: item.id == 'theme:midnight' ? Border.all(color: Colors.black, width: 6) : null,
          ),
        );
      case ShopKind.shape:
        return CookieBadge(
          color: c.primary,
          size: 52,
          shape: badgeShape(item.id),
          child: Icon(Icons.emoji_events_rounded, size: 22, color: c.onPrimary),
        );
      default:
        return CookieBadge(
          color: item.consumable ? cookieGold : c.secondaryContainer,
          size: 52,
          child: Icon(
            item.icon,
            size: 24,
            color: item.consumable ? Colors.black87 : c.onSecondaryContainer,
          ),
        );
    }
  }

  Future<void> _onTap(BuildContext context) async {
    final r = state.rewards;
    if (_equipped) return;
    if (!item.consumable && r.owns(item.id)) {
      HapticFeedback.selectionClick();
      await state.equip(item);
      return;
    }
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(text)));
    if (state.level < item.minLevel) {
      say('${item.name} gibt es ab Level ${item.minLevel}.');
      return;
    }
    if (r.balance < item.price) {
      say('Dir fehlen noch ${item.price - r.balance} Cookies.');
      return;
    }
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(item.icon),
        title: Text('${item.name} kaufen?'),
        content: Text(
          '${item.description}\n\n'
          'Preis: ${item.price} 🍪 · danach hast du noch ${r.balance - item.price} 🍪.'
          '${switch (item.kind) {
            ShopKind.booster => '\n\nDer Booster läuft ab jetzt 24 Stunden.',
            ShopKind.streakFreeze => '\n\nHeute zählt für deine Serie, auch ohne Nutzung.',
            _ => '',
          }}',
        ),
        actions: [
          TextButton(
            onPressed: () => Navigator.pop(context, false),
            child: const Text('Abbrechen'),
          ),
          FilledButton(onPressed: () => Navigator.pop(context, true), child: const Text('Kaufen')),
        ],
      ),
    );
    if (ok != true) return;
    final error = await state.buy(item);
    if (error != null) {
      say(error);
    } else {
      HapticFeedback.mediumImpact();
      say(item.consumable ? '${item.name} ist aktiv!' : '${item.name} gekauft und angelegt.');
    }
  }
}

/// Letzte Buchungen
class _HistoryCard extends StatelessWidget {
  final AppState state;

  const _HistoryCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final recent = state.rewards.recent;
    return GlassPanel(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'Verlauf',
            style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          if (recent.isEmpty)
            Text('Noch keine Cookies.', style: theme.textTheme.bodyMedium)
          else
            for (final e in recent.take(15))
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 4),
                child: Row(
                  children: [
                    Expanded(
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(e.reason, maxLines: 1, overflow: TextOverflow.ellipsis),
                          Text(
                            '${formatDay(DateTime.fromMillisecondsSinceEpoch(e.at))}, '
                            '${formatTime(DateTime.fromMillisecondsSinceEpoch(e.at)).substring(0, 5)}',
                            style: theme.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant),
                          ),
                        ],
                      ),
                    ),
                    Text(
                      '${e.amount > 0 ? '+' : ''}${e.amount} 🍪',
                      style: theme.textTheme.titleSmall!.copyWith(
                        fontWeight: FontWeight.w800,
                        color: e.amount > 0 ? c.tertiary : c.onSurfaceVariant,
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
