import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../usage/achievements.dart' show maxLevel;
import '../app_state.dart';
import '../usage/shop.dart';
import 'level_badge.dart';
import 'shapes.dart';

/// Feier zum Level-Aufstieg: Effekt aus dem Shop (Konfetti, Keks-Regen,
/// Sterne, Feuerwerk, Gold), federndes Abzeichen, Klang und Vibration.
/// Schließt mit "Weiter".
Future<void> showLevelUp(
  BuildContext context,
  AppState state,
  int level,
  int cookies, {
  int? from,
}) async {
  HapticFeedback.heavyImpact();
  state.sound('levelup');
  await _show(
    context,
    _LevelUpView(
      state: state,
      level: level,
      cookies: cookies,
      from: from ?? level - 1,
      effect: state.rewards.effect,
    ),
  );
  await state.dismissLevelUp();
}

/// Vorschau eines Feier-Effekts (Shop).
Future<void> showEffectPreview(BuildContext context, AppState state, String effect) {
  HapticFeedback.mediumImpact();
  state.sound('levelup');
  return _show(
    context,
    _LevelUpView(
      state: state,
      level: state.level,
      cookies: 0,
      from: state.level - 1,
      effect: effect,
      preview: true,
    ),
  );
}

Future<void> _show(BuildContext context, Widget view) => showGeneralDialog<void>(
  context: context,
  barrierDismissible: false,
  barrierColor: Colors.black.withValues(alpha: 0.6),
  transitionDuration: const Duration(milliseconds: 250),
  pageBuilder: (context, _, _) => view,
);

class _LevelUpView extends StatefulWidget {
  final AppState state;
  final int level;
  final int cookies;
  final int from;
  final String effect;
  final bool preview;

  const _LevelUpView({
    required this.state,
    required this.level,
    required this.cookies,
    required this.from,
    required this.effect,
    this.preview = false,
  });

  @override
  State<_LevelUpView> createState() => _LevelUpViewState();
}

class _LevelUpViewState extends State<_LevelUpView> with TickerProviderStateMixin {
  late final _fx = AnimationController(
    vsync: this,
    duration: Duration(milliseconds: widget.effect == 'effect:fireworks' ? 3600 : 3000),
  )..forward();
  late final _pop = AnimationController(vsync: this, duration: const Duration(milliseconds: 900))
    ..forward();
  late final _spin = AnimationController(vsync: this, duration: const Duration(seconds: 20))
    ..repeat();
  late final _painter = _EffectPainter.of(widget.effect, widget.level, _fx);

  @override
  void dispose() {
    _fx.dispose();
    _pop.dispose();
    _spin.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final rewards = widget.state.rewards;
    // Shop-Hinweis auch, wenn mehrere Level auf einmal dazukamen
    final shopNew =
        !widget.preview && widget.from < shopUnlockLevel && widget.level >= shopUnlockLevel;
    final jump = widget.level - widget.from;
    // Spezialbelohnungen, die mit diesem Aufstieg freigeschaltet wurden
    final specials = widget.preview
        ? const <ShopItem>[]
        : [
            for (final i in shopItems)
              if (i.special == Special.level &&
                  i.minLevel > widget.from &&
                  i.minLevel <= widget.level)
                i,
          ];
    final pop = CurvedAnimation(parent: _pop, curve: Curves.elasticOut);
    final white = theme.textTheme.titleMedium!.copyWith(color: Colors.white);
    return Material(
      type: MaterialType.transparency,
      child: Stack(
        children: [
          Positioned.fill(
            child: IgnorePointer(child: CustomPaint(painter: _painter)),
          ),
          Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(28),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  Text(
                    widget.preview
                        ? 'VORSCHAU'
                        : widget.level >= maxLevel
                        ? 'MAX LEVEL!'
                        : 'LEVEL UP!',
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
                      child: FramedBadge(
                        color: c.primary,
                        size: 180,
                        shape: badgeShape(rewards.shape),
                        frame: rewards.frame,
                        child: AnimatedBuilder(
                          animation: _spin,
                          // Zahl bleibt gerade, nur die Form dreht sich
                          builder: (context, child) =>
                              Transform.rotate(angle: -_spin.value * 2 * math.pi, child: child),
                          child: Text(
                            widget.level >= maxLevel ? 'MAX' : '${widget.level}',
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
                  if (!widget.preview) ...[
                    Text(
                      'Level ${widget.level} erreicht!',
                      textAlign: TextAlign.center,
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
                  ],
                  if (shopNew) ...[
                    const SizedBox(height: 14),
                    Text('🛍️ Der Shop ist jetzt offen!', style: white),
                  ],
                  for (final s in specials) ...[
                    const SizedBox(height: 10),
                    Text(
                      '🎁 Neu freigeschaltet: ${s.name}',
                      style: white,
                      textAlign: TextAlign.center,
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
                    child: Text(widget.preview ? 'Schließen' : 'Weiter'),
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

// ---------------------------------------------------------------------------
// Effekte

const _confettiColors = [
  Color(0xFFF2C14E),
  Color(0xFF6FD3C6),
  Color(0xFF8FB4FF),
  Color(0xFFE76F8A),
  Color(0xFFB98CFF),
  Color(0xFFFFFFFF),
];

const _goldColors = [
  Color(0xFFFFE8A3),
  Color(0xFFF2C14E),
  Color(0xFFE0A800),
  Color(0xFFB07A00),
  Color(0xFFFFF4D1),
];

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

List<_Piece> _pieces(
  int seed,
  int count,
  List<Color> colors, {
  double minSize = 6,
  double maxSize = 14,
}) {
  final r = math.Random(seed);
  return [
    for (var i = 0; i < count; i++)
      _Piece(
        x: r.nextDouble(),
        delay: r.nextDouble() * 0.35,
        speed: 0.6 + r.nextDouble() * 0.7,
        drift: (r.nextDouble() - 0.5) * 0.4,
        size: minSize + r.nextDouble() * (maxSize - minSize),
        spin: (r.nextDouble() - 0.5) * 12,
        color: colors[r.nextInt(colors.length)],
        circle: r.nextBool(),
      ),
  ];
}

/// Zeichnet den gewählten Effekt; hört selbst auf die Animation.
abstract class _EffectPainter extends CustomPainter {
  final Animation<double> anim;

  _EffectPainter(this.anim) : super(repaint: anim);

  factory _EffectPainter.of(String effect, int seed, Animation<double> anim) => switch (effect) {
    'effect:cookies' => _CookiePainter(
      anim,
      _pieces(seed, 36, const [Colors.white], minSize: 20, maxSize: 34),
    ),
    'effect:stars' => _StarPainter(
      anim,
      _pieces(seed, 40, const [Color(0xFFFFF59D), Colors.white, Color(0xFFFFD740)]),
    ),
    'effect:fireworks' => _FireworkPainter(anim, seed),
    'effect:gold' => _ConfettiPainter(anim, _pieces(seed, 110, _goldColors)),
    'effect:diamonds' => _StarPainter(
      anim,
      _pieces(seed, 60, const [
        Colors.white,
        Color(0xFFB3E5FC),
        Color(0xFF80DEEA),
        Color(0xFF4FC3F7),
      ]),
    ),
    _ => _ConfettiPainter(anim, _pieces(seed, 90, _confettiColors)),
  };

  @override
  bool shouldRepaint(covariant CustomPainter old) => false;

  /// Fortschritt eines Teils mit Verzögerung (0..1, 0 = noch nicht da)
  static double local(double t, double delay) => ((t - delay) / (1 - delay)).clamp(0.0, 1.0);
}

class _ConfettiPainter extends _EffectPainter {
  final List<_Piece> pieces;

  _ConfettiPainter(super.anim, this.pieces);

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value;
    for (final p in pieces) {
      final local = _EffectPainter.local(t, p.delay);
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
}

/// Keks-Regen: fallende 🍪
class _CookiePainter extends _EffectPainter {
  final List<_Piece> pieces;
  final Map<int, TextPainter> _cache = {};

  _CookiePainter(super.anim, this.pieces);

  TextPainter _emoji(double size) => _cache.putIfAbsent(
    size.round(),
    () => TextPainter(
      text: TextSpan(
        text: '🍪',
        style: TextStyle(fontSize: size.roundToDouble()),
      ),
      textDirection: TextDirection.ltr,
    )..layout(),
  );

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value;
    for (final p in pieces) {
      final local = _EffectPainter.local(t, p.delay);
      if (local <= 0) continue;
      final tp = _emoji(p.size);
      final y = -40 + local * p.speed * (size.height + 80);
      final x = (p.x + p.drift * local * 0.5) * size.width;
      canvas.save();
      canvas.translate(x, y);
      canvas.rotate(local * p.spin * 0.4);
      tp.paint(canvas, Offset(-tp.width / 2, -tp.height / 2));
      canvas.restore();
    }
  }
}

/// Sternschnuppen: Sterne mit Schweif, schräg von oben
class _StarPainter extends _EffectPainter {
  final List<_Piece> pieces;

  _StarPainter(super.anim, this.pieces);

  static Path _star(double r) {
    final path = Path();
    for (var i = 0; i < 10; i++) {
      final a = -math.pi / 2 + i * math.pi / 5;
      final rr = i.isEven ? r : r * 0.45;
      final p = Offset(math.cos(a) * rr, math.sin(a) * rr);
      i == 0 ? path.moveTo(p.dx, p.dy) : path.lineTo(p.dx, p.dy);
    }
    return path..close();
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value;
    for (final p in pieces) {
      final local = _EffectPainter.local(t, p.delay);
      if (local <= 0) continue;
      final dist = local * p.speed * (size.height + 120);
      final start = Offset((p.x * 1.4 - 0.2) * size.width, -40);
      final dir = const Offset(0.45, 1);
      final pos = start + dir * dist;
      final alpha = (1 - local).clamp(0.0, 1.0);
      final tail = Paint()
        ..shader = LinearGradient(
          colors: [
            p.color.withValues(alpha: 0),
            p.color.withValues(alpha: alpha * 0.7),
          ],
        ).createShader(Rect.fromPoints(pos - dir * 60, pos))
        ..strokeWidth = p.size * 0.3
        ..strokeCap = StrokeCap.round;
      canvas.drawLine(pos - dir * 60, pos, tail);
      canvas.save();
      canvas.translate(pos.dx, pos.dy);
      canvas.rotate(local * p.spin * 0.3);
      canvas.drawPath(_star(p.size * 0.8), Paint()..color = p.color.withValues(alpha: alpha));
      canvas.restore();
    }
  }
}

/// Feuerwerk: Raketen explodieren in bunten Funkenkugeln
class _FireworkPainter extends _EffectPainter {
  final List<({Offset at, double start, Color color, List<double> angles, List<double> speeds})>
  bursts;

  _FireworkPainter(super.anim, int seed) : bursts = _make(seed);

  static List<({Offset at, double start, Color color, List<double> angles, List<double> speeds})>
  _make(int seed) {
    final r = math.Random(seed);
    const colors = [
      Color(0xFFFF5252),
      Color(0xFFFFD740),
      Color(0xFF69F0AE),
      Color(0xFF40C4FF),
      Color(0xFFE040FB),
      Color(0xFFFFFFFF),
    ];
    return [
      for (var i = 0; i < 7; i++)
        (
          at: Offset(0.15 + r.nextDouble() * 0.7, 0.12 + r.nextDouble() * 0.4),
          start: i * 0.1 + r.nextDouble() * 0.05,
          color: colors[r.nextInt(colors.length)],
          angles: [for (var k = 0; k < 36; k++) k / 36 * 2 * math.pi + r.nextDouble() * 0.2],
          speeds: [for (var k = 0; k < 36; k++) 0.7 + r.nextDouble() * 0.5],
        ),
    ];
  }

  @override
  void paint(Canvas canvas, Size size) {
    final t = anim.value;
    for (final b in bursts) {
      final center = Offset(b.at.dx * size.width, b.at.dy * size.height);
      // Aufstieg der Rakete (kurz), dann Explosion
      final rise = ((t - b.start) / 0.12).clamp(0.0, 1.0);
      if (t < b.start) continue;
      if (rise < 1) {
        final from = Offset(center.dx, size.height);
        final pos = Offset.lerp(from, center, Curves.easeOut.transform(rise))!;
        canvas.drawCircle(pos, 5, Paint()..color = Colors.white);
        continue;
      }
      final e = ((t - b.start - 0.12) / 0.45).clamp(0.0, 1.0);
      if (e >= 1) continue;
      final radius = size.shortestSide * 0.34;
      final paint = Paint()..color = b.color.withValues(alpha: (1 - e) * 0.95);
      for (var k = 0; k < b.angles.length; k++) {
        final d = Curves.easeOut.transform(e) * radius * b.speeds[k];
        final p =
            center +
            Offset(math.cos(b.angles[k]), math.sin(b.angles[k])) * d +
            Offset(0, e * e * 40); // Schwerkraft
        canvas.drawCircle(p, 6 * (1 - e * 0.5), paint);
      }
    }
  }
}
