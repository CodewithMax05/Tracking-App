import 'dart:math' as math;

import 'package:material_ui/material_ui.dart';

/// Leiser Schneefall im Hintergrund (Thema "Winterzauber"). Liegt hinter
/// den Glas-Karten und wird von ihnen weichgezeichnet.
class Snowfall extends StatefulWidget {
  const Snowfall({super.key});

  @override
  State<Snowfall> createState() => _SnowfallState();
}

class _SnowfallState extends State<Snowfall> with SingleTickerProviderStateMixin {
  // Eine Runde dauert lange, damit die Flocken ruhig fallen
  late final _anim = AnimationController(vsync: this, duration: const Duration(seconds: 40))
    ..repeat();
  late final _flakes = () {
    final r = math.Random(7);
    return [
      for (var i = 0; i < 70; i++)
        (
          x: r.nextDouble(),
          offset: r.nextDouble(),
          speed: 1 + r.nextInt(3), // ganze Runden pro Durchlauf, sonst springt es
          size: 1.5 + r.nextDouble() * 3.5,
          sway: 6 + r.nextDouble() * 18,
          phase: r.nextDouble() * 2 * math.pi,
        ),
    ];
  }();

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final dark = Theme.of(context).brightness == Brightness.dark;
    final c = Theme.of(context).colorScheme;
    // Auf hellem Grund weiße Flocken mit leichtem Blauton, sonst unsichtbar
    final color = dark
        ? Colors.white.withValues(alpha: 0.75)
        : Color.lerp(c.primary, Colors.white, 0.35)!.withValues(alpha: 0.55);
    return IgnorePointer(
      child: RepaintBoundary(
        child: CustomPaint(size: Size.infinite, painter: _SnowPainter(_anim, _flakes, color)),
      ),
    );
  }
}

class _SnowPainter extends CustomPainter {
  final Animation<double> anim;
  final List<({double x, double offset, int speed, double size, double sway, double phase})> flakes;
  final Color color;

  _SnowPainter(this.anim, this.flakes, this.color) : super(repaint: anim);

  @override
  void paint(Canvas canvas, Size size) {
    final paint = Paint()..color = color;
    final t = anim.value;
    for (final f in flakes) {
      final p = (f.offset + t * f.speed) % 1.0;
      final y = -10 + p * (size.height + 20);
      final x = f.x * size.width + math.sin(p * 2 * math.pi * 2 + f.phase) * f.sway;
      canvas.drawCircle(Offset(x, y), f.size, paint);
    }
  }

  @override
  bool shouldRepaint(_SnowPainter old) => old.color != color;
}
