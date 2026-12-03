import 'dart:math' as math;

import 'package:flutter/scheduler.dart' show Ticker;
import 'package:material_ui/material_ui.dart';

import '../usage/shop.dart' show cookiesPerHour, shopUnlockLevel;

/// Stellen in der App, die der Rundgang hervorhebt. Die Seiten hängen
/// diese Schlüssel an die passenden Widgets (`KeyedSubtree`).
abstract final class TourTargets {
  static final period = GlobalKey(debugLabel: 'tour-period');
  static final hero = GlobalKey(debugLabel: 'tour-hero');
  static final firstApp = GlobalKey(debugLabel: 'tour-app');
  static final insights = GlobalKey(debugLabel: 'tour-insights');
  static final level = GlobalKey(debugLabel: 'tour-level');
  static final cookies = GlobalKey(debugLabel: 'tour-cookies');
  static final shop = GlobalKey(debugLabel: 'tour-shop');
  static final settings = GlobalKey(debugLabel: 'tour-settings');
}

/// Ein Schritt: welcher Tab, welche Stelle, was dazu erklärt wird.
class TourStep {
  /// Tab der Navigation (0 = Übersicht … 4 = Einstellungen)
  final int tab;

  /// Hervorgehobene Stelle (null = Blase in der Mitte)
  final GlobalKey? target;
  final IconData icon;
  final String title;
  final String text;

  const TourStep({
    required this.tab,
    this.target,
    required this.icon,
    required this.title,
    required this.text,
  });
}

/// Die Schritte des Rundgangs. Bewusst nur das Wichtigste.
final appTourSteps = [
  const TourStep(
    tab: 0,
    icon: Icons.waving_hand_rounded,
    title: 'Kurzer Rundgang',
    text:
        'Ich zeige dir in ein paar Schritten, wo du was findest. '
        'Du kannst jederzeit oben rechts abbrechen.',
  ),
  TourStep(
    tab: 0,
    target: TourTargets.period,
    icon: Icons.date_range_rounded,
    title: 'Zeitraum wählen',
    text:
        'Tag, Woche, Monat oder Jahr. Die Leiste darunter kannst du wischen '
        'und antippen, um in frühere Zeiträume zu springen.',
  ),
  TourStep(
    tab: 0,
    target: TourTargets.hero,
    icon: Icons.space_dashboard_rounded,
    title: 'Deine Übersicht',
    text:
        'Wie lange du am Handy warst, wie oft du entsperrt und Apps geöffnet '
        'hast. Weiter unten: Verlauf, Top-Apps und Kategorien.',
  ),
  TourStep(
    tab: 1,
    target: TourTargets.firstApp,
    icon: Icons.apps_rounded,
    title: 'Alle Apps',
    text:
        'Tippe eine App an: Verlauf, Sitzungen und Datenvolumen. Dort kannst '
        'du auch die Kategorie ändern oder ein Tageslimit setzen.',
  ),
  TourStep(
    tab: 2,
    target: TourTargets.insights,
    icon: Icons.insights_rounded,
    title: 'Auswertung',
    text: 'Vergleich mit der Vorwoche, dein Trend über 8 Wochen, Entsperrungen und Nachtnutzung.',
  ),
  TourStep(
    tab: 3,
    target: TourTargets.level,
    icon: Icons.military_tech_rounded,
    title: 'Level und XP',
    text:
        'Jede Minute App-Zeit bringt 1 XP, jede abgeholte Erfolgsstufe 50 XP. '
        'So steigst du im Level auf.',
  ),
  TourStep(
    tab: 3,
    target: TourTargets.cookies,
    icon: Icons.cookie_rounded,
    title: 'Cookies 🍪',
    text:
        'Deine Währung: $cookiesPerHour Cookies pro volle Stunde App-Zeit, dazu '
        'Cookies für Erfolge, Tagesaufgaben und Level-Aufstiege. Erfolge holst du '
        'selbst ab, ein Punkt an „Erfolge“ zeigt, wenn etwas bereitliegt.',
  ),
  TourStep(
    tab: 3,
    target: TourTargets.shop,
    icon: Icons.storefront_rounded,
    title: 'Shop',
    text:
        'Hier gibst du deine Cookies aus: Farbthemen, App-Icons, Rahmen, '
        'Effekte und Booster. Der Shop öffnet ab Level $shopUnlockLevel.',
  ),
  TourStep(
    tab: 4,
    target: TourTargets.settings,
    icon: Icons.settings_rounded,
    title: 'Einstellungen',
    text: 'App-Sperre, Töne und Datenschutz. Und hier findest du diesen Rundgang jederzeit wieder.',
  ),
  const TourStep(
    tab: 0,
    icon: Icons.celebration_rounded,
    title: 'Alles bereit!',
    text:
        'Tipp: Startbildschirm lange drücken → „Widgets“ → GetAddicted. Dann '
        'siehst du deine App-Zeit direkt auf dem Homescreen.',
  ),
];

/// Interaktiver Rundgang: dunkelt die App ab, hebt eine Stelle mit einem
/// Lichtkegel hervor und erklärt sie in einer Blase daneben. "Weiter"
/// springt zum nächsten Schritt und wechselt dabei in den passenden Tab.
class CoachTour extends StatefulWidget {
  final List<TourStep> steps;

  /// Tab wechseln (macht die Shell)
  final ValueChanged<int> onTab;

  /// Fertig oder abgebrochen
  final VoidCallback onDone;

  const CoachTour({super.key, required this.steps, required this.onTab, required this.onDone});

  @override
  State<CoachTour> createState() => _CoachTourState();
}

class _CoachTourState extends State<CoachTour> with SingleTickerProviderStateMixin {
  final _box = GlobalKey();
  final _pulse = ValueNotifier<double>(0);
  late final Ticker _ticker;
  int _i = 0;

  /// Gezeichneter Lichtkegel; gleitet jedes Bild ein Stück zum Ziel
  Rect? _shown;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(_tick)..start();
    WidgetsBinding.instance.addPostFrameCallback((_) => _goTo(0));
  }

  @override
  void dispose() {
    _ticker.dispose();
    _pulse.dispose();
    super.dispose();
  }

  TourStep get _step => widget.steps[_i];

  Future<void> _goTo(int i) async {
    if (!mounted) return;
    setState(() => _i = i);
    widget.onTab(widget.steps[i].tab);
    // Ein Bild warten, bis der Tab sichtbar ist, dann hinscrollen
    await WidgetsBinding.instance.endOfFrame;
    final ctx = widget.steps[i].target?.currentContext;
    if (!mounted || ctx == null || !ctx.mounted) return;
    await Scrollable.ensureVisible(
      ctx,
      alignment: 0.3,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  /// Ziel jedes Bild neu messen (Scrollen, Drehen, Nachladen) und den
  /// Lichtkegel weich hinterhergleiten lassen.
  void _tick(Duration elapsed) {
    _pulse.value = (elapsed.inMilliseconds % 1600) / 1600;
    final target = _measure();
    final next = target == null || _shown == null ? target : Rect.lerp(_shown, target, 0.25)!;
    if (!_same(next, _shown)) setState(() => _shown = next);
  }

  Rect? _measure() {
    final ro = _step.target?.currentContext?.findRenderObject();
    final overlay = _box.currentContext?.findRenderObject();
    if (ro is! RenderBox || overlay is! RenderBox || !ro.attached || !ro.hasSize) return null;
    if (!overlay.hasSize) return null;
    final topLeft = overlay.globalToLocal(ro.localToGlobal(Offset.zero));
    final r = (topLeft & ro.size).inflate(6);
    // Nur den sichtbaren Teil (lange Karten ragen über den Rand)
    final visible = r.intersect((Offset.zero & overlay.size).deflate(4));
    return visible.isEmpty || visible.height < 8 ? null : visible;
  }

  static bool _same(Rect? a, Rect? b) {
    if (a == null || b == null) return a == b;
    return (a.left - b.left).abs() < 0.5 &&
        (a.top - b.top).abs() < 0.5 &&
        (a.right - b.right).abs() < 0.5 &&
        (a.bottom - b.bottom).abs() < 0.5;
  }

  void _next() {
    if (_i == widget.steps.length - 1) {
      widget.onDone();
    } else {
      _goTo(_i + 1);
    }
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final pad = MediaQuery.paddingOf(context);
    return PopScope(
      // Zurück-Taste beendet den Rundgang
      canPop: false,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) widget.onDone();
      },
      child: LayoutBuilder(
        key: _box,
        builder: (context, box) {
          final size = box.biggest;
          final width = math.min(size.width - 32, 380.0);
          final hole = _shown;
          return Stack(
            children: [
              // Abdunkeln + Lichtkegel; Tippen daneben bewirkt nichts
              Positioned.fill(
                child: GestureDetector(
                  behavior: HitTestBehavior.opaque,
                  onTap: () {},
                  child: CustomPaint(
                    painter: _SpotlightPainter(
                      hole: hole,
                      pulse: _pulse,
                      scrim: Colors.black.withValues(alpha: 0.62),
                      ring: Colors.white,
                    ),
                  ),
                ),
              ),
              Positioned.fill(
                // Blase unter, über oder neben dem Lichtkegel, wo sie passt
                child: CustomSingleChildLayout(
                  delegate: _BubbleLayout(hole: hole, width: width, safe: pad),
                  child: AnimatedSwitcher(
                    duration: const Duration(milliseconds: 250),
                    transitionBuilder: (child, a) => FadeTransition(
                      opacity: a,
                      child: ScaleTransition(
                        scale: Tween(begin: 0.94, end: 1.0).animate(a),
                        child: child,
                      ),
                    ),
                    child: KeyedSubtree(key: ValueKey(_i), child: _bubble(theme, c)),
                  ),
                ),
              ),
            ],
          );
        },
      ),
    );
  }

  Widget _bubble(ThemeData theme, ColorScheme c) {
    final last = _i == widget.steps.length - 1;
    final step = _step;
    return Material(
      color: c.surfaceContainerLowest,
      elevation: 12,
      shadowColor: Colors.black54,
      borderRadius: BorderRadius.circular(28),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(20, 16, 12, 14),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Row(
              children: [
                Container(
                  width: 40,
                  height: 40,
                  decoration: BoxDecoration(color: c.primaryContainer, shape: BoxShape.circle),
                  child: Icon(step.icon, color: c.onPrimaryContainer, size: 22),
                ),
                const SizedBox(width: 12),
                Expanded(child: Text(step.title, style: theme.textTheme.titleLarge)),
                IconButton(
                  tooltip: 'Rundgang beenden',
                  onPressed: widget.onDone,
                  icon: const Icon(Icons.close_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            Padding(
              padding: const EdgeInsets.only(right: 8),
              child: Text(step.text, style: theme.textTheme.bodyMedium),
            ),
            const SizedBox(height: 14),
            Row(
              children: [
                // Fortschritt als Punkte (schrumpfen bei wenig Platz)
                Expanded(
                  child: FittedBox(
                    fit: BoxFit.scaleDown,
                    alignment: Alignment.centerLeft,
                    child: Row(
                      children: [
                        for (var k = 0; k < widget.steps.length; k++)
                          AnimatedContainer(
                            duration: const Duration(milliseconds: 250),
                            margin: const EdgeInsets.only(right: 3),
                            width: k == _i ? 14 : 5,
                            height: 5,
                            decoration: BoxDecoration(
                              color: k <= _i ? c.primary : c.outlineVariant,
                              borderRadius: BorderRadius.circular(3),
                            ),
                          ),
                      ],
                    ),
                  ),
                ),
                if (_i > 0)
                  IconButton(
                    tooltip: 'Zurück',
                    onPressed: () => _goTo(_i - 1),
                    icon: const Icon(Icons.arrow_back_rounded),
                  ),
                const SizedBox(width: 4),
                FilledButton(
                  style: FilledButton.styleFrom(
                    padding: const EdgeInsets.symmetric(horizontal: 20, vertical: 12),
                  ),
                  onPressed: _next,
                  child: Text(last ? 'Los geht’s' : 'Weiter'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}

/// Setzt die Blase dorthin, wo sie ganz auf den Bildschirm passt: unter
/// den Lichtkegel, sonst darüber, rechts oder links daneben, zur Not an den
/// unteren Rand.
class _BubbleLayout extends SingleChildLayoutDelegate {
  final Rect? hole;
  final double width;
  final EdgeInsets safe;

  _BubbleLayout({required this.hole, required this.width, required this.safe});

  static const _gap = 14.0;
  static const _margin = 12.0;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) => BoxConstraints(
    minWidth: width,
    maxWidth: width,
    maxHeight: math.max(0, constraints.maxHeight - safe.vertical - 2 * _margin),
  );

  @override
  Offset getPositionForChild(Size size, Size child) {
    final h = hole;
    final minX = safe.left + _margin;
    final maxX = math.max(minX, size.width - safe.right - _margin - child.width);
    final minY = safe.top + _margin;
    final maxY = math.max(minY, size.height - safe.bottom - _margin - child.height);
    if (h == null) {
      return Offset(
        (size.width - child.width) / 2,
        ((size.height - child.height) / 2).clamp(minY, maxY),
      );
    }
    double x(double v) => v.clamp(minX, maxX);
    double y(double v) => v.clamp(minY, maxY);
    if (h.bottom + _gap <= maxY) {
      return Offset(x(h.center.dx - child.width / 2), h.bottom + _gap);
    }
    if (h.top - _gap - child.height >= minY) {
      return Offset(x(h.center.dx - child.width / 2), h.top - _gap - child.height);
    }
    if (h.right + _gap <= maxX) {
      return Offset(h.right + _gap, y(h.center.dy - child.height / 2));
    }
    if (h.left - _gap - child.width >= minX) {
      return Offset(h.left - _gap - child.width, y(h.center.dy - child.height / 2));
    }
    return Offset(x(h.center.dx - child.width / 2), maxY);
  }

  @override
  bool shouldRelayout(_BubbleLayout old) =>
      old.hole != hole || old.width != width || old.safe != safe;
}

/// Dunkle Fläche mit einem Loch (Lichtkegel) und pulsierendem Rand.
class _SpotlightPainter extends CustomPainter {
  final Rect? hole;
  final ValueNotifier<double> pulse;
  final Color scrim;
  final Color ring;

  _SpotlightPainter({
    required this.hole,
    required this.pulse,
    required this.scrim,
    required this.ring,
  }) : super(repaint: pulse);

  @override
  void paint(Canvas canvas, Size size) {
    final h = hole;
    final path = Path()
      ..fillType = PathFillType.evenOdd
      ..addRect(Offset.zero & size);
    if (h == null) {
      canvas.drawPath(path, Paint()..color = scrim);
      return;
    }
    final rr = RRect.fromRectAndRadius(h, const Radius.circular(24));
    path.addRRect(rr);
    canvas.drawPath(path, Paint()..color = scrim);
    canvas.drawRRect(
      rr,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2.5
        ..color = ring.withValues(alpha: 0.9),
    );
    // Pulsierender Ring nach außen
    final p = pulse.value;
    canvas.drawRRect(
      rr.inflate(3 + p * 12),
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 2
        ..color = ring.withValues(alpha: (1 - p) * 0.55),
    );
  }

  @override
  bool shouldRepaint(_SpotlightPainter old) =>
      old.hole != hole || old.scrim != scrim || old.ring != ring;
}
