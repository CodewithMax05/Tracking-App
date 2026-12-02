import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../usage/shop.dart';
import 'shapes.dart';

/// Feier zum Level-Aufstieg: Konfetti, federndes Abzeichen, Klang und
/// Vibration. Schließt mit "Weiter".
Future<void> showLevelUp(
  BuildContext context,
  AppState state,
  int level,
  int cookies, {
  int? from,
}) async {
  HapticFeedback.heavyImpact();
  state.sound('levelup');
  await showGeneralDialog<void>(
    context: context,
    barrierDismissible: false,
    barrierColor: Colors.black.withValues(alpha: 0.55),
    transitionDuration: const Duration(milliseconds: 250),
    pageBuilder: (context, _, _) =>
        _LevelUpView(state: state, level: level, cookies: cookies, from: from ?? level - 1),
  );
  await state.dismissLevelUp();
}

class _LevelUpView extends StatefulWidget {
  final AppState state;
  final int level;
  final int cookies;
  final int from;

  const _LevelUpView({
    required this.state,
    required this.level,
    required this.cookies,
    required this.from,
  });

  @override
  State<_LevelUpView> createState() => _LevelUpViewState();
}

class _LevelUpViewState extends State<_LevelUpView> with TickerProviderStateMixin {
  late final _confetti = AnimationController(vsync: this, duration: const Duration(seconds: 3))
    ..forward();
  late final _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..forward();
  late final _spin = AnimationController(vsync: this, duration: const Duration(seconds: 20))
    ..repeat();
  late final _pieces = _makePieces();

  List<_Piece> _makePieces() {
    final r = math.Random(widget.level);
    return [
      for (var i = 0; i < 90; i++)
        _Piece(
          x: r.nextDouble(),
          delay: r.nextDouble() * 0.35,
          speed: 0.6 + r.nextDouble() * 0.7,
          drift: (r.nextDouble() - 0.5) * 0.4,
          size: 6 + r.nextDouble() * 8,
          spin: (r.nextDouble() - 0.5) * 12,
          color: _colors[r.nextInt(_colors.length)],
          circle: r.nextBool(),
        ),
    ];
  }

  static const _colors = [
    Color(0xFFF2C14E),
    Color(0xFF6FD3C6),
    Color(0xFF8FB4FF),
    Color(0xFFE76F8A),
    Color(0xFFB98CFF),
    Color(0xFFFFFFFF),
  ];

  @override
  void dispose() {
    _confetti.dispose();
    _pop.dispose();
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    // Shop-Hinweis auch, wenn mehrere Level auf einmal dazukamen
    final shopNew = widget.from < shopUnlockLevel && widget.level >= shopUnlockLevel;
    final jump = widget.level - widget.from;
    final pop = CurvedAnimation(parent: _pop, curve: Curves.elasticOut);
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(
              child: AnimatedBuilder(
                animation: _confetti,
                builder: (context, _) =>
                    CustomPaint(painter: _ConfettiPainter(_pieces, _confetti.value)),
              ),
            ),
          ),
          Center(
            child: Padding(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    'LEVEL UP!',
                    style: theme.textTheme.titleLarge!.copyWith(
                      color: Colors.white,
                      letterSpacing: 4,
                      fontWeight: FontWeight.w900,
                    ),
                  ),
                  const SizedBox(height: 20),
                  ScaleTransition(
                    scale: pop,
                    child: AnimatedBuilder(
                      animation: _spin,
                      builder: (context, child) =>
                          Transform.rotate(angle: _spin.value * 2 * math.pi, child: child),
                      child: CookieBadge(
                        color: c.primary,
                        size: 180,
                        shape: badgeShape(widget.state.rewards.shape),
                        child: AnimatedBuilder(
                          animation: _spin,
                          // Zahl bleibt gerade, nur die Form dreht sich
                          builder: (context, child) =>
                              Transform.rotate(angle: -_spin.value * 2 * math.pi, child: child),
                          child: Text(
                            '${widget.level}',
                            style: theme.textTheme.displayLarge!.copyWith(
                              color: c.onPrimary,
                              fontSize: 76,
                              height: 1,
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 24),
                  Text(
                    'Level ${widget.level} erreicht!',
                    style: theme.textTheme.headlineMedium!.copyWith(color: Colors.white),
                  ),
                  if (jump > 1)
                    Text(
                      '$jump Level auf einmal!',
                      style: theme.textTheme.titleMedium!.copyWith(color: Colors.white70),
                    ),
                  const SizedBox(height: 12),
                  TweenAnimationBuilder<double>(
                    tween: Tween(begin: 0, end: widget.cookies.toDouble()),
                    duration: const Duration(milliseconds: 1400),
                    curve: Curves.easeOutCubic,
                    builder: (context, v, _) => Container(
                      padding: const EdgeInsets.symmetric(horizontal: 18, vertical: 8),
                      decoration: BoxDecoration(
                        color: const Color(0xFFF2C14E),
                        borderRadius: BorderRadius.circular(100),
                      ),
                      child: Text(
                        '+${v.round()} 🍪',
                        style: theme.textTheme.titleLarge!.copyWith(
                          color: Colors.black87,
                          fontWeight: FontWeight.w900,
                        ),
                      ),
                    ),
                  ),
                  if (shopNew) ...[
                    const SizedBox(height: 14),
                    Text(
                      '🛍️ Der Shop ist jetzt offen!',
                      style: theme.textTheme.titleMedium!.copyWith(color: Colors.white),
                    ),
                  ],
                  const SizedBox(height: 28),
                  FilledButton(
                    style: FilledButton.styleFrom(
                      backgroundColor: Colors.white,
                      foregroundColor: c.primary,
                      minimumSize: const Size(200, 52),
                    ),
                    onPressed: () => Navigator.of(context).pop(),
                    child: const Text('Weiter'),
                  ),
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

class _Piece {
  final double x, delay, speed, drift, size, spin;
  final Color color;
  final bool circle;

  const _Piece({
    required this.x,
    required this.delay,
    required this.speed,
    required this.drift,
    required this.size,
    required this.spin,
    required this.color,
    required this.circle,
  });
}

class _ConfettiPainter extends CustomPainter {
  final List<_Piece> pieces;
  final double t;

  _ConfettiPainter(this.pieces, this.t);

  @override
  void paint(Canvas canvas, Size size) {
    for (final p in pieces) {
      final local = ((t - p.delay) / (1 - p.delay)).clamp(0.0, 1.0);
      if (local <= 0) continue;
      final y = -20 + local * p.speed * (size.height + 60);
      final x = (p.x + p.drift * local + math.sin(local * 8 + p.x * 10) * 0.02) * size.width;
      final paint = Paint()..color = p.color.withValues(alpha: (1 - local * 0.6).clamp(0.0, 1.0));
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(local * p.spin);
      if (p.circle) {
        canvas.drawCircle(Offset.zero, p.size / 2, paint);
      } else {
        canvas.drawRRect(
          RRect.fromRectAndRadius(
            Rect.fromCenter(center: Offset.zero, width: p.size, height: p.size * 0.5),
            const Radius.circular(2),
          ),
          paint,
        );
      }
      canvas.restore();
    }
  }

  @override
  bool shouldRepaint(_ConfettiPainter old) => old.t != t;
}
