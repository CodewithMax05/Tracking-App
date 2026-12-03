import 'package:flutter/physics.dart';
import 'package:material_ui/material_ui.dart';

import 'glass.dart';

/// Verbundene Knopfgruppe (Expressive "connected button group"): Die
/// Markierung springt mit einer Material-Feder zur Auswahl und federt leicht
/// nach.
class SpringSelector extends StatefulWidget {
  final List<String> labels;
  final int selected;
  final ValueChanged<int> onChanged;

  /// Einträge mit Hinweis-Punkt (z. B. "Jahr", wenn ein Rückblick wartet)
  final Set<int> badges;

  const SpringSelector({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
    this.badges = const {},
  });

  @override
  State<SpringSelector> createState() => _SpringSelectorState();
}

class _SpringSelectorState extends State<SpringSelector> with SingleTickerProviderStateMixin {
  late final _pos = AnimationController.unbounded(vsync: this, value: widget.selected.toDouble());

  @override
  void didUpdateWidget(SpringSelector old) {
    super.didUpdateWidget(old);
    if (old.selected != widget.selected) {
      _pos.animateWith(
        SpringSimulation(
          Springs.expressiveFastSpatial,
          _pos.value,
          widget.selected.toDouble(),
          _pos.velocity,
        ),
      );
    }
  }

  @override
  void dispose() {
    _pos.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final n = widget.labels.length;
    return GlassPanel(
      padding: const EdgeInsets.all(4),
      borderRadius: BorderRadius.circular(100),
      child: SizedBox(
        height: 48,
        child: LayoutBuilder(
          builder: (context, box) {
            final w = box.maxWidth / n;
            return Stack(
              children: [
                AnimatedBuilder(
                  animation: _pos,
                  builder: (context, _) => Positioned(
                    left: _pos.value * w,
                    top: 0,
                    bottom: 0,
                    width: w,
                    child: DecoratedBox(
                      decoration: ShapeDecoration(color: c.primary, shape: const StadiumBorder()),
                    ),
                  ),
                ),
                Row(
                  children: [
                    for (var i = 0; i < n; i++)
                      Expanded(
                        child: Semantics(
                          button: true,
                          selected: i == widget.selected,
                          child: InkWell(
                            customBorder: const StadiumBorder(),
                            onTap: () => widget.onChanged(i),
                            child: Center(
                              child: AnimatedDefaultTextStyle(
                                duration: const Duration(milliseconds: 200),
                                style: theme.textTheme.labelLarge!.copyWith(
                                  color: i == widget.selected ? c.onPrimary : c.onSurface,
                                  fontWeight: i == widget.selected
                                      ? FontWeight.w800
                                      : FontWeight.w600,
                                ),
                                child: Badge(
                                  isLabelVisible: widget.badges.contains(i),
                                  smallSize: 8,
                                  offset: const Offset(6, -4),
                                  backgroundColor: const Color(0xFFF2C14E),
                                  child: Text(widget.labels[i]),
                                ),
                              ),
                            ),
                          ),
                        ),
                      ),
                  ],
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Navigationsleiste als farbige Leiste über die ganze Breite. Das aktive
/// Ziel wird zur hellen Pille mit Beschriftung (wie die Expressive-
/// Navigationsleiste auf Android 16).
///
/// [vertical]: als Leiste am linken Rand (Quermodus, Tablets).
class GlassNavBar extends StatelessWidget {
  final List<(IconData, IconData, String)> items;
  final int selected;
  final ValueChanged<int> onSelected;
  final bool vertical;

  /// Ziele mit Hinweis-Punkt (z. B. Erfolge zum Abholen)
  final Set<int> badges;

  /// Regenbogen-Thema: Leiste schillert langsam in allen Farben
  final bool rainbow;

  const GlassNavBar({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
    this.vertical = false,
    this.badges = const {},
    this.rainbow = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final children = [
      for (var i = 0; i < items.length; i++)
        Padding(
          padding: vertical
              ? const EdgeInsets.symmetric(vertical: 3)
              : const EdgeInsets.symmetric(horizontal: 2),
          child: _NavItem(
            icon: i == selected ? items[i].$2 : items[i].$1,
            label: items[i].$3,
            selected: i == selected,
            vertical: vertical,
            badge: badges.contains(i),
            shadow: rainbow,
            onTap: () => onSelected(i),
            colors: c,
            style: vertical ? theme.textTheme.labelSmall! : theme.textTheme.labelLarge!,
          ),
        ),
    ];
    final row = vertical
        ? Column(mainAxisSize: MainAxisSize.min, children: children)
        : Row(mainAxisSize: MainAxisSize.min, children: children);
    // Durchgehende farbige Leiste (Verlauf in den App-Farben), damit die
    // Navigation klar vom Inhalt abgesetzt ist
    final decoration = BoxDecoration(
      gradient: LinearGradient(
        begin: vertical ? Alignment.topCenter : Alignment.centerLeft,
        end: vertical ? Alignment.bottomCenter : Alignment.centerRight,
        colors: [c.primary, Color.lerp(c.primary, c.tertiary, 0.6)!],
      ),
      borderRadius: vertical
          ? const BorderRadius.horizontal(right: Radius.circular(28))
          : const BorderRadius.vertical(top: Radius.circular(28)),
      boxShadow: [
        BoxShadow(
          color: c.shadow.withValues(alpha: 0.18),
          blurRadius: 16,
          offset: const Offset(0, -2),
        ),
      ],
    );
    final content = vertical
        ? SafeArea(
            right: false,
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 8),
              // Auf sehr niedrigen Bildschirmen verkleinern statt abschneiden
              child: Center(
                widthFactor: 1,
                child: FittedBox(fit: BoxFit.scaleDown, child: row),
              ),
            ),
          )
        : SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(8, 10, 8, 10),
              // Fünf Ziele passen nicht auf jedes schmale Handy: dann verkleinern
              child: Center(
                heightFactor: 1,
                child: FittedBox(fit: BoxFit.scaleDown, child: row),
              ),
            ),
          );
    if (rainbow) {
      return _RainbowBar(
        vertical: vertical,
        builder: (g) => DecoratedBox(
          decoration: decoration.copyWith(gradient: g),
          child: content,
        ),
      );
    }
    return DecoratedBox(decoration: decoration, child: content);
  }
}

/// Verschiebt einen Verlauf um einen Anteil der Breite/Höhe.
class _Slide extends GradientTransform {
  final double t;
  final bool vertical;

  const _Slide(this.t, this.vertical);

  @override
  Matrix4 transform(Rect bounds, {TextDirection? textDirection}) => vertical
      ? Matrix4.translationValues(0, bounds.height * t, 0)
      : Matrix4.translationValues(bounds.width * t, 0, 0);
}

/// Navigationsleiste im Regenbogen-Thema: Farben wandern langsam durch.
class _RainbowBar extends StatefulWidget {
  final bool vertical;
  final Widget Function(Gradient) builder;

  const _RainbowBar({required this.vertical, required this.builder});

  @override
  State<_RainbowBar> createState() => _RainbowBarState();
}

class _RainbowBarState extends State<_RainbowBar> with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(vsync: this, duration: const Duration(seconds: 12))
    ..repeat();

  // Kräftig genug für weiße Symbole (mit Schatten auch auf Gelb lesbar)
  static const _colors = [
    Color(0xFFE53935),
    Color(0xFFF4511E),
    Color(0xFFF29E0C),
    Color(0xFF2EA052),
    Color(0xFF1E88E5),
    Color(0xFF5E4BD8),
    Color(0xFFD81B60),
    Color(0xFFE53935),
  ];

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => RepaintBoundary(
    child: AnimatedBuilder(
      animation: _anim,
      builder: (context, _) => widget.builder(
        LinearGradient(
          begin: widget.vertical ? Alignment.topCenter : Alignment.centerLeft,
          end: widget.vertical ? Alignment.bottomCenter : Alignment.centerRight,
          colors: _colors,
          tileMode: TileMode.repeated,
          transform: _Slide(_anim.value, widget.vertical),
        ),
      ),
    ),
  );
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool vertical;
  final bool badge;

  /// Leichter Schatten unter den Symbolen (bunte Regenbogen-Leiste)
  final bool shadow;
  final VoidCallback onTap;
  final ColorScheme colors;
  final TextStyle style;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.vertical,
    this.badge = false,
    this.shadow = false,
    required this.onTap,
    required this.colors,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    // Auf der farbigen Leiste: gewählt = helle Pille mit farbiger Schrift
    final fg = selected
        ? colors.primary
        : shadow
        ? Colors.white
        : colors.onPrimary.withValues(alpha: 0.85);
    final shadows = shadow && !selected
        ? const [Shadow(color: Color(0x66000000), blurRadius: 6, offset: Offset(0, 1))]
        : null;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? colors.onPrimary : Colors.transparent,
        shape: const StadiumBorder(),
        clipBehavior: Clip.antiAlias,
        child: InkWell(
          onTap: onTap,
          child: AnimatedSize(
            duration: const Duration(milliseconds: 350),
            // Kein Überschwingen: sonst wird die Leiste beim Wechsel kurz
            // breiter als der Bildschirm (vier Ziele auf schmalen Handys)
            curve: Curves.easeOutCubic,
            child: Padding(
              padding: vertical
                  ? EdgeInsets.symmetric(horizontal: 16, vertical: selected ? 10 : 14)
                  : EdgeInsets.symmetric(horizontal: selected ? 16 : 12, vertical: 14),
              child: Flex(
                direction: vertical ? Axis.vertical : Axis.horizontal,
                mainAxisSize: MainAxisSize.min,
                children: [
                  Badge(
                    isLabelVisible: badge,
                    smallSize: 9,
                    backgroundColor: const Color(0xFFF2C14E),
                    child: Icon(icon, color: fg, shadows: shadows),
                  ),
                  if (selected) ...[
                    SizedBox(width: vertical ? 0 : 8, height: vertical ? 2 : 0),
                    Text(
                      label,
                      style: style.copyWith(color: fg, fontWeight: FontWeight.w800),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
