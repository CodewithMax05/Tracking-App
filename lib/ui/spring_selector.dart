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
class GlassNavBar extends StatelessWidget {
  final List<(IconData, IconData, String)> items;
  final int selected;
  final ValueChanged<int> onSelected;

  const GlassNavBar({
    super.key,
    required this.items,
    required this.selected,
    required this.onSelected,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return SafeArea(
      minimum: const EdgeInsets.only(bottom: 12),
      child: Center(
        heightFactor: 1,
        child: GlassPanel(
          padding: const EdgeInsets.all(6),
          borderRadius: BorderRadius.circular(100),
          opacity: 0.6,
          child: Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              for (var i = 0; i < items.length; i++)
                Padding(
                  padding: const EdgeInsets.symmetric(horizontal: 2),
                  child: _NavItem(
                    icon: i == selected ? items[i].$2 : items[i].$1,
                    label: items[i].$3,
                    selected: i == selected,
                    onTap: () => onSelected(i),
                    colors: c,
                    style: theme.textTheme.labelLarge!,
                  ),
                ),
            ],
          ),
        ),
      ),
    );
  }
}

class _NavItem extends StatelessWidget {
  final IconData icon;
  final String label;
  final bool selected;
  final VoidCallback onTap;
  final ColorScheme colors;
  final TextStyle style;

  const _NavItem({
    required this.icon,
    required this.label,
    required this.selected,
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
            curve: Curves.easeOutBack,
            child: Padding(
              padding: EdgeInsets.symmetric(horizontal: selected ? 20 : 16, vertical: 14),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Icon(icon, color: fg),
                  if (selected) ...[
                    const SizedBox(width: 8),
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
