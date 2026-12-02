import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// "Keks"-Form aus Material 3 Expressive: ein Kreis mit gewelltem Rand.
/// [waves] = Anzahl der Wellen, [depth] = Tiefe relativ zum Radius.
class CookieBorder extends OutlinedBorder {
  final int waves;
  final double depth;

  const CookieBorder({this.waves = 9, this.depth = 0.08, super.side});

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    final center = rect.center;
    final r = rect.shortestSide / 2;
    final base = r * (1 - depth);
    final path = Path();
    const steps = 180;
    for (var i = 0; i <= steps; i++) {
      final t = i / steps * 2 * math.pi;
      final rr = base + r * depth * math.cos(waves * t);
      final p = center + Offset(math.cos(t - math.pi / 2), math.sin(t - math.pi / 2)) * rr;
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect.deflate(side.strokeInset), textDirection: textDirection);

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {
    if (side.style == BorderStyle.none) return;
    canvas.drawPath(getOuterPath(rect), side.toPaint());
  }

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.all(side.strokeInset);

  @override
  ShapeBorder scale(double t) => CookieBorder(waves: waves, depth: depth, side: side.scale(t));

  @override
  CookieBorder copyWith({BorderSide? side}) =>
      CookieBorder(waves: waves, depth: depth, side: side ?? this.side);
}

/// Inhalt in Keks-Form, z. B. ein Icon oder eine kurze Zahl.
class CookieBadge extends StatelessWidget {
  final Widget child;
  final Color color;
  final double size;
  final int waves;

  /// Andere Form statt Keks (z. B. aus dem Shop, siehe [badgeShape]).
  final ShapeBorder? shape;

  const CookieBadge({
    super.key,
    required this.child,
    required this.color,
    this.size = 56,
    this.waves = 9,
    this.shape,
  });

  @override
  Widget build(BuildContext context) => SizedBox.square(
    dimension: size,
    child: DecoratedBox(
      decoration: ShapeDecoration(
        color: color,
        shape: shape ?? CookieBorder(waves: waves),
      ),
      child: Center(child: child),
    ),
  );
}

/// Form des Level-Abzeichens je nach Shop-Artikel.
ShapeBorder badgeShape(String id) => switch (id) {
  'shape:flower' => const CookieBorder(waves: 6, depth: 0.16),
  'shape:sun' => const CookieBorder(waves: 18, depth: 0.05),
  'shape:star' => const StarBorder(points: 5, innerRadiusRatio: 0.55, pointRounding: 0.35),
  _ => const CookieBorder(waves: 12),
};
