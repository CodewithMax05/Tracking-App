import 'dart:ui' show ImageFilter;

import 'package:material_ui/material_ui.dart';

import 'snowfall.dart';

/// Farbiger, weicher Hintergrund. Ohne Farbe dahinter wäre der Glas-Effekt
/// (Unschärfe) nicht zu sehen.
///
/// Enthält eine [BackdropGroup]: Alle [GlassPanel]s darin teilen sich ein
/// Hintergrundbild, das ist deutlich schneller als jeder Blur für sich.
class GlassBackground extends StatelessWidget {
  final Widget child;

  /// Schneefall hinter den Karten (Thema "Winterzauber")
  final bool snow;

  const GlassBackground({super.key, required this.child, this.snow = false});

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final a = dark ? 0.30 : 0.22;
    return ColoredBox(
      color: c.surface,
      child: Stack(
        children: [
          // Farbflecken, bleiben beim Scrollen stehen
          Positioned.fill(
            child: IgnorePointer(
              child: RepaintBoundary(
                child: CustomPaint(
                  painter: _BlobPainter([
                    (const Alignment(-1.1, -0.95), 0.75, c.primary.withValues(alpha: a)),
                    (const Alignment(1.2, -0.35), 0.6, c.tertiary.withValues(alpha: a)),
                    (const Alignment(-0.9, 0.55), 0.6, c.secondary.withValues(alpha: a * 0.8)),
                    (const Alignment(1.0, 1.1), 0.7, c.primary.withValues(alpha: a * 0.8)),
                  ]),
                ),
              ),
            ),
          ),
          if (snow) const Positioned.fill(child: Snowfall()),
          // Eigene (durchsichtige) Material-Fläche, sonst wären Tipp-Effekte
          // unter dem farbigen Hintergrund unsichtbar
          BackdropGroup(
            child: Material(type: MaterialType.transparency, child: child),
          ),
        ],
      ),
    );
  }
}

class _BlobPainter extends CustomPainter {
  final List<(Alignment, double, Color)> blobs;

  _BlobPainter(this.blobs);

  @override
  void paint(Canvas canvas, Size size) {
    for (final (align, radiusFactor, color) in blobs) {
      final center = align.alongSize(size);
      final r = size.width * radiusFactor;
      final paint = Paint()
        ..shader = RadialGradient(colors: [color, color.withValues(alpha: 0)])
            .createShader(Rect.fromCircle(center: center, radius: r));
      canvas.drawCircle(center, r, paint);
    }
  }

  @override
  bool shouldRepaint(_BlobPainter old) => old.blobs != blobs;
}

/// Fläche aus "Milchglas": verschwimmt den Inhalt dahinter, halbtransparent,
/// mit feinem hellem Rand.
class GlassPanel extends StatelessWidget {
  final Widget child;
  final EdgeInsetsGeometry padding;
  final BorderRadius borderRadius;
  final double blur;

  /// Stärke der Tönung (0 = klar, 1 = deckend).
  final double opacity;
  final VoidCallback? onTap;

  /// Feiner heller Rand.
  final bool border;

  /// Optionale Akzentfarbe (z. B. Gold für "Abholen"): färbt Glas und Rand.
  final Color? tint;

  const GlassPanel({
    super.key,
    required this.child,
    this.padding = const EdgeInsets.all(20),
    this.borderRadius = const BorderRadius.all(Radius.circular(32)),
    this.blur = 24,
    this.opacity = 0.55,
    this.onTap,
    this.border = true,
    this.tint,
  });

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final dark = Theme.of(context).brightness == Brightness.dark;
    final base = dark ? c.surfaceContainerHigh : c.surfaceContainerLowest;
    final glass = tint == null ? base : Color.lerp(base, tint, dark ? 0.22 : 0.3)!;

    Widget content = Padding(padding: padding, child: child);
    if (onTap != null) {
      content = InkWell(onTap: onTap, borderRadius: borderRadius, child: content);
    }
    // Tipp-Effekte von Zeilen im Panel über der Glas-Tönung zeichnen
    content = Material(type: MaterialType.transparency, child: content);

    return ClipRRect(
      borderRadius: borderRadius,
      child: BackdropFilter.grouped(
        filter: ImageFilter.blur(sigmaX: blur, sigmaY: blur),
        child: DecoratedBox(
          decoration: BoxDecoration(
            borderRadius: borderRadius,
            // Lichtkante oben links, wie bei echtem Glas
            gradient: LinearGradient(
              begin: Alignment.topLeft,
              end: Alignment.bottomRight,
              colors: [
                glass.withValues(alpha: (opacity + 0.15).clamp(0, 1)),
                glass.withValues(alpha: opacity),
              ],
            ),
            border: !border
                ? null
                : tint != null
                ? Border.all(color: tint!.withValues(alpha: 0.8), width: 1.5)
                : Border.all(color: Colors.white.withValues(alpha: dark ? 0.10 : 0.6), width: 1),
          ),
          child: content,
        ),
      ),
    );
  }
}
