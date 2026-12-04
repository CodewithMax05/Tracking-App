import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Funkelnde Sterne im Hintergrund (Thema "Galaxie", Belohnung für Level 50).
/// Liegt hinter den Glas-Karten und wird von ihnen weichgezeichnet.
class Starfield extends StatefulWidget {
  const Starfield({super.key});

  @override
  State<Starfield> createState() => _StarfieldState();
}

class _StarfieldState extends State<Starfield> with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(vsync: this, duration: const Duration(seconds: 6))
    ..repeat();
  late final _stars = () {
    final r = math.Random(11);
    const tints = [Colors.white, Color(0xFFB3C7FF), Color(0xFFE1BEE7), Color(0xFFFFF59D)];
    return [
      for (var i = 0; i < 140; i++)
        (
          x: r.nextDouble(),
          y: r.nextDouble(),
          size: 0.8 + r.nextDouble() * r.nextDouble() * 2.8,
          speed: 1 + r.nextInt(3), // ganze Runden, sonst springt es
          phase: r.nextDouble() * 2 * math.pi,
          color: tints[r.nextInt(tints.length)],
        ),
    ];
  }();

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => IgnorePointer(
    child: RepaintBoundary(
      child: CustomPaint(size: Size.infinite, painter: _StarPainter(_anim, _stars)),
    ),
  );
}

class _StarPainter extends CustomPainter {
  final Animation<double> anim;
  final List<({double x, double y, double size, int speed, double phase, Color color})> stars;

  _StarPainter(this.anim, this.stars) : super(repaint: anim);

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value * 2 * math.pi;
    final paint = Paint();
    for (final s in stars) {
      // Funkeln: Helligkeit schwankt sanft
      final glow = 0.25 + 0.75 * (0.5 + 0.5 * math.sin(t * s.speed + s.phase));
      paint.color = s.color.withValues(alpha: glow);
      canvas.drawCircle(Offset(s.x * size.width, s.y * size.height), s.size, paint);
    }
  }

  @override
  bool shouldRepaint(_StarPainter old) => false;
}
