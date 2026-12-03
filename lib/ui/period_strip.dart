import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../usage/period.dart';

/// Wischbare Zeitleiste: ein Eintrag pro Tag/Woche/Monat/Jahr mit kleinem
/// Balken für die App-Zeit. Antippen springt direkt zu diesem Zeitraum.
/// Der gewählte Zeitraum wird automatisch in die Mitte gescrollt.
class PeriodStrip extends StatefulWidget {
  final AppState state;

  /// Punkt am Jahr mit neuem, fertigem Jahresrückblick
  final bool reviewMarks;

  const PeriodStrip({super.key, required this.state, this.reviewMarks = false});

  @override
  State<PeriodStrip> createState() => _PeriodStripState();
}

class _PeriodStripState extends State<PeriodStrip> {
  static const itemWidth = 58.0;
  final _scroll = ScrollController();
  Period? _centered;

  static const _maxItems = {
    PeriodKind.day: 120,
    PeriodKind.week: 104,
    PeriodKind.month: 60,
    PeriodKind.year: 20,
  };

  /// Alle wählbaren Zeiträume, neueste zuerst (die Leiste ist gespiegelt:
  /// neuester Eintrag ganz rechts, ältere schließen sich nach links an).
  List<Period> _periods() {
    final s = widget.state;
    final kind = s.kind;
    var p = Period.containing(kind, DateTime.now());
    final oldest = s.oldest;
    final list = <Period>[p];
    while (list.length < _maxItems[kind]! && oldest != null && p.start.isAfter(oldest)) {
      p = p.shift(-1);
      list.add(p);
    }
    // Mindestens ein paar Einträge, damit die Leiste nicht leer wirkt
    while (list.length < 5) {
      list.add(list.last.shift(-1));
    }
    return list;
  }

  void _center(List<Period> periods, {bool animate = true}) {
    final i = periods.indexOf(widget.state.period);
    if (i < 0 || !_scroll.hasClients) return;
    final viewport = _scroll.position.viewportDimension;
    final target = (i * itemWidth - (viewport - itemWidth) / 2).clamp(
      0.0,
      _scroll.position.maxScrollExtent,
    );
    if (animate) {
      _scroll.animateTo(
        target,
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutCubic,
      );
    } else {
      _scroll.jumpTo(target);
    }
  }

  @override
  void dispose() {
    _scroll.dispose();
    super.dispose();
  }

  (String, String) _label(Period p) {
    final d = p.start;
    return switch (p.kind) {
      PeriodKind.day => (weekdayShort(d), '${d.day}.${d.month}.'),
      PeriodKind.week => ('KW${isoWeek(d)}', '${d.day}.${d.month}.'),
      PeriodKind.month => (monthName(d).substring(0, 3), "'${d.year % 100}"),
      PeriodKind.year => ('${d.year}', ''),
    };
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final s = widget.state;
    final periods = _periods();
    final values = [for (final p in periods) s.periodTotal(p)];
    final max = values.fold(Duration.zero, (m, v) => v > m ? v : m);

    // Nach dem Bauen den gewählten Zeitraum in die Mitte holen
    if (_centered != s.period) {
      final first = _centered == null;
      _centered = s.period;
      WidgetsBinding.instance.addPostFrameCallback((_) => _center(periods, animate: !first));
    }

    return SizedBox(
      height: 84,
      child: ListView.builder(
        controller: _scroll,
        scrollDirection: Axis.horizontal,
        reverse: true,
        padding: const EdgeInsets.symmetric(horizontal: 12),
        itemExtent: itemWidth,
        itemCount: periods.length,
        itemBuilder: (context, i) {
          final p = periods[i];
          final selected = p == s.period;
          final (top, bottom) = _label(p);
          final f = max == Duration.zero ? 0.0 : values[i].inSeconds / max.inSeconds;
          return Semantics(
            button: true,
            selected: selected,
            label: '${p.title(DateTime.now())}, ${p.subtitle}',
            child: GestureDetector(
              onTap: () => s.jumpTo(p),
              child: AnimatedContainer(
                duration: const Duration(milliseconds: 250),
                curve: Curves.easeOutCubic,
                margin: const EdgeInsets.symmetric(horizontal: 3),
                padding: const EdgeInsets.fromLTRB(4, 8, 4, 6),
                decoration: BoxDecoration(
                  color: selected ? c.primary : Colors.transparent,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Column(
                  children: [
                    // Mini-Balken für die App-Zeit
                    Expanded(
                      child: Align(
                        alignment: Alignment.bottomCenter,
                        child: AnimatedContainer(
                          duration: const Duration(milliseconds: 400),
                          curve: Curves.easeOutBack,
                          width: 10,
                          height: values[i] == Duration.zero ? 4 : 4 + 26 * f,
                          decoration: BoxDecoration(
                            color: selected
                                ? c.onPrimary
                                : (values[i] == Duration.zero
                                      ? c.outlineVariant
                                      : c.primary.withValues(alpha: 0.55)),
                            borderRadius: BorderRadius.circular(5),
                          ),
                        ),
                      ),
                    ),
                    const SizedBox(height: 4),
                    Badge(
                      isLabelVisible:
                          widget.reviewMarks &&
                          p.kind == PeriodKind.year &&
                          p.start.year == s.newReviewYear,
                      smallSize: 8,
                      offset: const Offset(6, -4),
                      backgroundColor: const Color(0xFFF2C14E),
                      child: Text(
                        top,
                        maxLines: 1,
                        style: theme.textTheme.labelMedium!.copyWith(
                          fontWeight: FontWeight.w800,
                          color: selected ? c.onPrimary : c.onSurface,
                        ),
                      ),
                    ),
                    if (bottom.isNotEmpty)
                      Text(
                        bottom,
                        maxLines: 1,
                        style: theme.textTheme.labelSmall!.copyWith(
                          fontSize: 10,
                          color: selected ? c.onPrimary : c.onSurfaceVariant,
                        ),
                      ),
                  ],
                ),
              ),
            ),
          );
        },
      ),
    );
  }
}

/// Wischen über den Inhalt: nach rechts = früher, nach links = später.
class PeriodSwipe extends StatelessWidget {
  final AppState state;
  final Widget child;

  const PeriodSwipe({super.key, required this.state, required this.child});

  @override
  Widget build(BuildContext context) {
    return GestureDetector(
      behavior: HitTestBehavior.translucent,
      onHorizontalDragEnd: (d) {
        final v = d.primaryVelocity ?? 0;
        if (v > 400 && state.canGoBack) state.shift(-1);
        if (v < -400 && state.canGoForward) state.shift(1);
      },
      child: child,
    );
  }
}
