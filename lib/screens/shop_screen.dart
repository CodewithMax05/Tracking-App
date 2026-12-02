import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/cookie_chip.dart';
import '../ui/glass.dart';
import '../ui/level_badge.dart';
import '../ui/level_up.dart';
import '../ui/responsive.dart';
import '../ui/shapes.dart';
import '../usage/shop.dart';
import '../util/format.dart';

/// Abschnitte des Shops in dieser Reihenfolge.
const _sections = [
  (ShopKind.theme, 'Farbthemen', null),
  (ShopKind.appIcon, 'App-Icon', 'Das Symbol auf deinem Startbildschirm'),
  (ShopKind.widget, 'Homescreen-Widget', 'Design des Widgets „Heute“'),
  (ShopKind.shape, 'Abzeichen-Formen', null),
  (ShopKind.frame, 'Rahmen', 'Um dein Level-Abzeichen'),
  (ShopKind.effect, 'Level-Feier', 'Antippen zeigt eine Vorschau'),
  (ShopKind.sounds, 'Töne', null),
  (ShopKind.title, 'Titel', null),
  (ShopKind.booster, 'Booster', null),
];

/// Shop (ab Level 5): Designs, Effekte, Titel und Booster für Cookies.
/// Gekauftes wird gleich angelegt und kann jederzeit gewechselt werden.
/// Spezialbelohnungen (Regenbogen, Holo, …) gibt es nicht zu kaufen, sie
/// werden durch Level, Serie, Dezember oder den Jahresrückblick
/// freigeschaltet.
class ShopScreen extends StatelessWidget {
  final AppState state;

  const ShopScreen({super.key, required this.state});

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final theme = Theme.of(context);
        final c = theme.colorScheme;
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
                  for (final (kind, title, hint) in _sections) ...[
                    Padding(
                      padding: const EdgeInsets.fromLTRB(4, 20, 4, 10),
                      child: Column(
                        crossAxisAlignment: CrossAxisAlignment.start,
                        children: [
                          Text(title, style: theme.textTheme.titleLarge),
                          if (hint != null)
                            Text(
                              hint,
                              style: theme.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant),
                            ),
                        ],
                      ),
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
                ],
              ),
            ),
          ),
        );
      },
    );
  }
}

/// So verdient man Cookies + Stand der goldenen Stunde und Booster
class _EarnCard extends StatelessWidget {
  final AppState state;

  const _EarnCard({required this.state});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final now = DateTime.now();
    final golden = goldenHourOf(now);
    final until = state.goldenUntil;
    final String goldenText;
    if (until != null) {
      goldenText =
          '✨ Läuft gerade! Bis ${formatTime(until).substring(0, 5)} Uhr zählt jede Minute doppelt.';
    } else if (now.hour > golden) {
      goldenText = 'Heute war sie von $golden bis ${golden + 1} Uhr. Morgen gibt es eine neue.';
    } else {
      goldenText = 'Kommt heute noch – irgendwann zwischen 9 und 22 Uhr. Lass dich überraschen!';
    }
    final cookieBoost = state.rewards.cookieBoosterUntil;
    final line = theme.textTheme.bodyMedium;
    return GlassPanel(
      tint: until != null ? cookieGold : null,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Text(
            'So bekommst du Cookies',
            style: theme.textTheme.titleMedium!.copyWith(fontWeight: FontWeight.w800),
          ),
          const SizedBox(height: 8),
          Text('🍪 $cookiesPerHour pro volle Stunde App-Zeit', style: line),
          Text('✅ Tagesaufgaben: je 20, alle drei +30 extra', style: line),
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
          if (cookieBoost != null) ...[
            const SizedBox(height: 8),
            Text(
              '🍪 Cookie-Booster läuft bis ${formatTime(cookieBoost).substring(0, 5)} Uhr',
              style: line.copyWith(fontWeight: FontWeight.w700),
            ),
          ],
        ],
      ),
    );
  }
}

class _ItemTile extends StatelessWidget {
  final AppState state;
  final ShopItem item;

  const _ItemTile({required this.state, required this.item});

  bool get _equipped => !item.consumable && state.rewards.equipped(item.kind) == item.id;

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final r = state.rewards;
    final owned = !item.consumable && r.owns(item.id);
    final special = item.special != null;
    final lockedByLevel = !special && state.level < item.minLevel;
    final locked = !owned && (lockedByLevel || special);
    final affordable = r.balance >= item.price;
    final equipped = _equipped;

    final String status;
    if (equipped) {
      status = 'Aktiv';
    } else if (owned) {
      status = 'Anlegen';
    } else if (special) {
      status = item.unlockHint;
    } else if (lockedByLevel) {
      status = 'Ab Level ${item.minLevel}';
    } else {
      status = '${item.price} 🍪';
    }

    return Opacity(
      opacity: locked ? 0.6 : 1,
      child: GlassPanel(
        padding: const EdgeInsets.all(14),
        tint: equipped ? c.primary : null,
        onTap: () => _onTap(context),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                _preview(c),
                const Spacer(),
                if (equipped)
                  Icon(Icons.check_circle_rounded, color: c.primary)
                else if (locked)
                  Icon(Icons.lock_rounded, size: 18, color: c.onSurfaceVariant),
              ],
            ),
            const SizedBox(height: 10),
            Row(
              children: [
                Flexible(
                  child: Text(
                    item.name,
                    style: theme.textTheme.titleSmall!.copyWith(fontWeight: FontWeight.w800),
                  ),
                ),
                if (special) ...[const SizedBox(width: 6), const _SpecialChip()],
              ],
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
              maxLines: 2,
              style: theme.textTheme.labelLarge!.copyWith(
                fontWeight: FontWeight.w800,
                color: equipped
                    ? c.primary
                    : (!owned && (special || !affordable))
                    ? c.onSurfaceVariant
                    : c.onSurface,
              ),
            ),
          ],
        ),
      ),
    );
  }

  Widget _gradientCircle(List<Color> colors, {Widget? child, Border? border}) => Container(
    width: 52,
    height: 52,
    alignment: Alignment.center,
    decoration: BoxDecoration(
      shape: BoxShape.circle,
      gradient: colors.length > 2
          ? SweepGradient(colors: colors)
          : LinearGradient(colors: colors, begin: Alignment.topLeft, end: Alignment.bottomRight),
      border: border,
    ),
    child: child,
  );

  Widget _preview(ColorScheme c) {
    final rainbow = item.id.endsWith(':rainbow');
    switch (item.kind) {
      case ShopKind.theme:
        if (rainbow) return _gradientCircle(rainbowColors);
        final scheme = ColorScheme.fromSeed(
          seedColor: item.seed!,
          brightness: c.brightness,
          dynamicSchemeVariant: DynamicSchemeVariant.vibrant,
        );
        return _gradientCircle(
          [scheme.primary, scheme.tertiary],
          border: item.id == 'theme:midnight' ? Border.all(color: Colors.black, width: 6) : null,
          child: item.id == 'theme:winter'
              ? const Text('❄️', style: TextStyle(fontSize: 22))
              : null,
        );
      case ShopKind.appIcon:
        // Kleine Nachbildung des App-Icons
        return _gradientCircle(
          rainbow ? rainbowColors : [item.seed!, item.seed2!],
          child: CookieBadge(
            color: Colors.white,
            size: 34,
            waves: 12,
            child: Icon(
              Icons.phone_android_rounded,
              size: 20,
              color: Color.lerp(rainbow ? const Color(0xFF7C4DFF) : item.seed, Colors.black, 0.35),
            ),
          ),
        );
      case ShopKind.widget:
        // Mini-Widget: Kachel mit Zeit
        final light = item.id == 'widget:light';
        return Container(
          width: 52,
          height: 52,
          padding: const EdgeInsets.all(6),
          alignment: Alignment.bottomLeft,
          decoration: BoxDecoration(
            borderRadius: BorderRadius.circular(14),
            border: light ? Border.all(color: c.outlineVariant) : null,
            gradient: LinearGradient(
              colors: rainbow
                  ? const [Color(0xFFFF5252), Color(0xFFFFC400), Color(0xFF7C4DFF)]
                  : [item.seed!, item.seed2!],
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
            ),
          ),
          child: Text(
            '3 h',
            style: TextStyle(
              color: light ? const Color(0xFF1B1B23) : Colors.white,
              fontWeight: FontWeight.w900,
              fontSize: 15,
            ),
          ),
        );
      case ShopKind.shape:
        return CookieBadge(
          color: c.primary,
          size: 52,
          shape: badgeShape(item.id),
          child: Icon(Icons.emoji_events_rounded, size: 22, color: c.onPrimary),
        );
      case ShopKind.frame:
        return FramedBadge(
          color: c.primary,
          size: 52,
          shape: badgeShape(state.rewards.shape),
          frame: item.id,
          child: Text(
            '${state.level}',
            style: TextStyle(color: c.onPrimary, fontWeight: FontWeight.w900, fontSize: 16),
          ),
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
    final messenger = ScaffoldMessenger.of(context);
    void say(String text) => messenger
      ..hideCurrentSnackBar()
      ..showSnackBar(SnackBar(behavior: SnackBarBehavior.floating, content: Text(text)));

    // Vorschau für Effekte und Töne, auch vor dem Kauf
    if (item.kind == ShopKind.effect) {
      await showEffectPreview(context, state, item.id);
      if (!context.mounted) return;
    } else if (item.kind == ShopKind.sounds) {
      await state.system.playSound(item.id == 'sounds:retro' ? 'retro_levelup' : 'levelup');
    }

    if (_equipped) return;
    if (!item.consumable && r.owns(item.id)) {
      HapticFeedback.selectionClick();
      await state.equip(item);
      if (item.kind == ShopKind.appIcon) say('Das Icon wechselt, sobald du die App verlässt.');
      return;
    }
    if (item.special != null) {
      say('${item.name}: ${item.unlockHint}. Nicht zu kaufen.');
      return;
    }
    if (state.level < item.minLevel) {
      say('${item.name} gibt es ab Level ${item.minLevel}.');
      return;
    }
    if (r.balance < item.price) {
      say('Dir fehlen noch ${item.price - r.balance} Cookies.');
      return;
    }
    if (!context.mounted) return;
    final ok = await showDialog<bool>(
      context: context,
      builder: (context) => AlertDialog(
        icon: Icon(item.icon),
        title: Text('${item.name} kaufen?'),
        content: Text(
          '${item.description}\n\n'
          'Preis: ${item.price} 🍪 · danach hast du noch ${r.balance - item.price} 🍪.'
          '${switch (item.id) {
            'booster:xp2' || 'booster:cookies2' => '\n\nDer Booster läuft ab jetzt 24 Stunden.',
            'booster:golden' => '\n\nDie extra goldene Stunde läuft ab jetzt 60 Minuten.',
            'booster:streak' => '\n\nHeute zählt für deine Serie, auch ohne Nutzung.',
            _ when item.kind == ShopKind.appIcon => '\n\nDas Icon wechselt, sobald du die App verlässt. Falls es dabei '
                'vom Startbildschirm verschwindet, zieh es aus der App-Liste neu hin.',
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
      say(
        item.consumable
            ? '${item.name} ist aktiv!'
            : item.kind == ShopKind.appIcon
            ? '${item.name} gekauft – das Icon wechselt, sobald du die App verlässt.'
            : '${item.name} gekauft und angelegt.',
      );
    }
  }
}

/// Kleines Etikett "Spezial" in Regenbogenfarben
class _SpecialChip extends StatelessWidget {
  const _SpecialChip();

  @override
  Widget build(BuildContext context) => Container(
    padding: const EdgeInsets.symmetric(horizontal: 6, vertical: 1),
    decoration: BoxDecoration(
      borderRadius: BorderRadius.circular(100),
      gradient: const LinearGradient(colors: rainbowColors),
    ),
    child: const Text(
      'Spezial',
      style: TextStyle(color: Colors.white, fontSize: 10, fontWeight: FontWeight.w900),
    ),
  );
}
