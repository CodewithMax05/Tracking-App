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

  const SpringSelector({
    super.key,
    required this.labels,
    required this.selected,
    required this.onChanged,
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
                                child: Text(widget.labels[i]),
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

/// Schwebende Navigationsleiste aus Glas. Das aktive Ziel wird zur Pille mit
/// Beschriftung (wie die Expressive-Navigationsleiste auf Android 16).
///
/// [vertical]: als Leiste am linken Rand (Quermodus, Tablets).
class GlassNavBar extends StatelessWidget {
  final List<(IconData, IconData, String)> items;
  final int selected;
  final ValueChanged<int> onSelected;
  final bool vertical;

  const GlassNavBar({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
    this.vertical = false,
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
            onTap: () => onSelected(i),
            colors: c,
            style: vertical ? theme.textTheme.labelSmall! : theme.textTheme.labelLarge!,
          ),
        ),
    ];
    final panel = GlassPanel(
      padding: const EdgeInsets.all(6),
      borderRadius: BorderRadius.circular(vertical ? 36 : 100),
      opacity: 0.6,
      child: vertical
          ? Column(mainAxisSize: MainAxisSize.min, children: children)
          : Row(mainAxisSize: MainAxisSize.min, children: children),
    );
    if (vertical) {
      return SafeArea(
        right: false,
        minimum: const EdgeInsets.only(left: 12),
        // Auf sehr niedrigen Bildschirmen verkleinern statt abschneiden
        child: Center(
          widthFactor: 1,
          child: FittedBox(fit: BoxFit.scaleDown, child: panel),
        ),
      );
    }
    return SafeArea(
      minimum: const EdgeInsets.fromLTRB(8, 0, 8, 12),
      // Fünf Ziele passen nicht auf jedes schmale Handy: dann verkleinern
      child: Center(
        heightFactor: 1,
        child: FittedBox(fit: BoxFit.scaleDown, child: panel),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final bool vertical;
  final VoidCallback onTap;
  final ColorScheme colors;
  final TextStyle style;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
    required this.vertical,
    required this.onTap,
    required this.colors,
    required this.style,
  });

  @override
  Widget build(BuildContext context) {
    final fg = selected ? colors.onPrimary : colors.onSurfaceVariant;
    return Semantics(
      button: true,
      selected: selected,
      label: label,
      child: Material(
        color: selected ? colors.primary : Colors.transparent,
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
                  Icon(icon, color: fg),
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
