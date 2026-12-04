import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

import 'shapes.dart';

/// Regenbogenfarben (Legenden-Stufe, Regenbogen-Thema, Holo-Rahmen).
const rainbowColors = [
  Color(0xFFFF5252),
  Color(0xFFFF9100),
  Color(0xFFFFD740),
  Color(0xFF69F0AE),
  Color(0xFF40C4FF),
  Color(0xFF7C4DFF),
  Color(0xFFE040FB),
  Color(0xFFFF5252),
];

/// Fortschrittsbalken mit Regenbogen-Verlauf (Regenbogen-Thema). Der
/// Verlauf geht über die volle Breite, der Balken zeigt beim Füllen also
/// nach und nach alle Farben.
class RainbowProgressBar extends StatelessWidget {
  final double value;
  final double height;
  final Color background;

  const RainbowProgressBar({
    super.key,
    required this.value,
    required this.background,
    this.height = 12,
  });

  static const _barColors = [
    Color(0xFFE53935),
    Color(0xFFF4511E),
    Color(0xFFF29E0C),
    Color(0xFF2EA052),
    Color(0xFF1E88E5),
    Color(0xFF5E4BD8),
  ];

  @override
  Widget build(BuildContext context) {
    final v = value.clamp(0.0, 1.0);
    return ClipRRect(
      borderRadius: BorderRadius.circular(height / 2),
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, box) => Stack(
            children: [
              Positioned.fill(child: ColoredBox(color: background)),
              Positioned(
                left: 0,
                top: 0,
                bottom: 0,
                width: box.maxWidth * v,
                child: ClipRRect(
                  borderRadius: BorderRadius.circular(height / 2),
                  child: OverflowBox(
                    alignment: Alignment.centerLeft,
                    minWidth: box.maxWidth,
                    maxWidth: box.maxWidth,
                    child: const DecoratedBox(
                      decoration: BoxDecoration(gradient: LinearGradient(colors: _barColors)),
                      child: SizedBox.expand(),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

/// Abzeichen mit optionalem Rahmen aus dem Shop. Der Rahmen folgt der
/// Form des Abzeichens. Holo und Flammen sind animiert.
class FramedBadge extends StatefulWidget {
  final Widget child;
  final Color color;
  final double size;
  final ShapeBorder shape;

  /// Shop-ID des Rahmens, z. B. "frame:gold" (null/"frame:none" = ohne)
  final String? frame;

  const FramedBadge({
    super.key,
    required this.child,
    required this.color,
    required this.size,
    required this.shape,
    this.frame,
  });

  @override
  State<FramedBadge> createState() => _FramedBadgeState();
}

class _FramedBadgeState extends State<FramedBadge> with SingleTickerProviderStateMixin {
  AnimationController? _anim;

  bool get _animated =>
      const {'frame:holo', 'frame:flames', 'frame:diamond', 'frame:max'}.contains(widget.frame);

  /// Rahmen mit wanderndem Glanz
  bool get _shiny => const {'frame:holo', 'frame:diamond', 'frame:max'}.contains(widget.frame);

  @override
  void initState() {
    super.initState();
    _sync();
  }

  @override
  void didUpdateWidget(FramedBadge old) {
    super.didUpdateWidget(old);
    _sync();
  }

  void _sync() {
    if (_animated && _anim == null) {
      _anim = AnimationController(vsync: this, duration: const Duration(seconds: 4))..repeat();
    } else if (!_animated && _anim != null) {
      _anim!.dispose();
      _anim = null;
    }
  }

  @override
  void dispose() {
    _anim?.dispose();
    super.dispose();
  }

  Gradient? _ring(double t) => switch (widget.frame) {
    'frame:silver' => const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFF4F6F8), Color(0xFF9AA5B1), Color(0xFFE3E7EB), Color(0xFF7D8894)],
    ),
    'frame:gold' => const LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: [Color(0xFFFFE8A3), Color(0xFFE0A800), Color(0xFFFFD45E), Color(0xFFB07A00)],
    ),
    'frame:holo' => SweepGradient(
      colors: rainbowColors,
      transform: GradientRotation(t * 2 * math.pi),
    ),
    'frame:flames' => SweepGradient(
      colors: const [
        Color(0xFFFFD740),
        Color(0xFFFF6D00),
        Color(0xFFD50000),
        Color(0xFFFF6D00),
        Color(0xFFFFD740),
      ],
      transform: GradientRotation(t * 2 * math.pi),
    ),
    'frame:diamond' => SweepGradient(
      colors: const [
        Colors.white,
        Color(0xFFB3E5FC),
        Color(0xFF4FC3F7),
        Colors.white,
        Color(0xFF80DEEA),
        Color(0xFFE1F5FE),
        Colors.white,
      ],
      transform: GradientRotation(t * 2 * math.pi),
    ),
    // Level 100: Gold, das in Regenbogen übergeht
    'frame:max' => SweepGradient(
      colors: const [
        Color(0xFFFFE8A3),
        Color(0xFFE0A800),
        Color(0xFFFF5252),
        Color(0xFF7C4DFF),
        Color(0xFF40C4FF),
        Color(0xFF69F0AE),
        Color(0xFFE0A800),
        Color(0xFFFFE8A3),
      ],
      transform: GradientRotation(-t * 2 * math.pi),
    ),
    _ => null,
  };

  @override
  Widget build(BuildContext context) {
    Widget build(double t) {
      final ring = _ring(t);
      final inner = CookieBadge(
        color: widget.color,
        size: ring == null ? widget.size : widget.size * 0.86,
        shape: widget.shape,
        child: widget.child,
      );
      if (ring == null) return inner;
      return SizedBox.square(
        dimension: widget.size,
        child: DecoratedBox(
          decoration: ShapeDecoration(gradient: ring, shape: widget.shape),
          child: Center(
            child: _shiny ? _Shimmer(t: t, shape: widget.shape, child: inner) : inner,
          ),
        ),
      );
    }

    final anim = _anim;
    if (anim == null) return build(0);
    return AnimatedBuilder(animation: anim, builder: (context, _) => build(anim.value));
  }
}

/// Heller Streifen, der über das Abzeichen wandert (Holo-Effekt).
class _Shimmer extends StatelessWidget {
  final double t;
  final ShapeBorder shape;
  final Widget child;

  const _Shimmer({required this.t, required this.shape, required this.child});

  @override
  Widget build(BuildContext context) {
    final p = (t * 2 - 0.5); // -0.5 .. 1.5, Streifen wandert einmal pro Runde
    return Stack(
      alignment: Alignment.center,
      children: [
        child,
        Positioned.fill(
          child: IgnorePointer(
            child: ClipPath(
              clipper: ShapeBorderClipper(shape: shape),
              child: DecoratedBox(
                decoration: BoxDecoration(
                  gradient: LinearGradient(
                    begin: Alignment(-1 + p * 2 - 0.4, -1),
                    end: Alignment(-1 + p * 2 + 0.4, 1),
                    colors: [
                      Colors.white.withValues(alpha: 0),
                      Colors.white.withValues(alpha: 0.45),
                      Colors.white.withValues(alpha: 0),
                    ],
                  ),
                ),
              ),
            ),
          ),
        ),
      ],
    );
  }
}

/// Abzeichen einer Erfolgsstufe; die Legenden-Stufe (6) schillert in
/// Regenbogenfarben.
class TierBadge extends StatelessWidget {
  final int tier;
  final Color color;
  final double size;
  final int waves;
  final Widget child;

  const TierBadge({
    super.key,
    required this.tier,
    required this.color,
    required this.size,
    required this.child,
    this.waves = 9,
  });

  @override
  Widget build(BuildContext context) {
    if (tier < 6) return CookieBadge(color: color, size: size, waves: waves, child: child);
    return SizedBox.square(
      dimension: size,
      child: DecoratedBox(
        decoration: ShapeDecoration(
          gradient: const SweepGradient(colors: rainbowColors),
          shape: CookieBorder(waves: waves),
        ),
        child: Center(child: child),
      ),
    );
  }
}
