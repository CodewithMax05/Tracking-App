import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../usage/period.dart';
import 'spring_selector.dart';

/// Kopfbereich mit Zeitraum-Titel, Blättern und Tag/Woche/Monat-Auswahl.
/// Wird von Übersicht und App-Liste gemeinsam genutzt.
class PeriodHeader extends StatelessWidget {
  final AppState state;

  /// Kleine Überschrift über dem Zeitraum, z. B. "Übersicht".
  final String eyebrow;

  const PeriodHeader({super.key, required this.state, required this.eyebrow});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final p = state.period;
    final tonal = IconButton.styleFrom(
      sizeVariant: ButtonSizeVariant.medium,
      iconButtonWidth: IconButtonWidthVariant.standard,
    );

    final titleBlock = Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Text(
          eyebrow.toUpperCase(),
          style: theme.textTheme.labelMedium!.copyWith(
            color: c.primary,
            letterSpacing: 1.5,
            fontWeight: FontWeight.w800,
          ),
        ),
        const SizedBox(height: 2),
        AnimatedSwitcher(
          duration: const Duration(milliseconds: 250),
          transitionBuilder: (child, a) => FadeTransition(
            opacity: a,
            child: SlideTransition(
              position: Tween(begin: const Offset(0, 0.25), end: Offset.zero).animate(a),
              child: child,
            ),
          ),
          child: Text(
            p.title(DateTime.now()),
            key: ValueKey(p),
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            style: theme.textTheme.headlineLarge,
          ),
        ),
        Text(p.subtitle, style: theme.textTheme.bodyMedium!.copyWith(color: c.onSurfaceVariant)),
      ],
    );

    final arrows = <Widget>[
      IconButton.filledTonal(
        tooltip: 'Zurück',
        style: tonal,
        onPressed: state.canGoBack ? () => state.shift(-1) : null,
        icon: const Icon(Icons.chevron_left_rounded),
      ),
      const SizedBox(width: 4),
      IconButton.filledTonal(
        tooltip: 'Weiter',
        style: tonal,
        onPressed: state.canGoForward ? () => state.shift(1) : null,
        icon: const Icon(Icons.chevron_right_rounded),
      ),
    ];

    final selector = SpringSelector(
      labels: const ['Tag', 'Woche', 'Monat', 'Jahr'],
      selected: state.kind.index,
      onChanged: (i) => state.setKind(PeriodKind.values[i]),
    );

    return LayoutBuilder(
      builder: (context, box) {
        // Quermodus / breit: alles in einer Zeile, spart Höhe
        if (box.maxWidth >= 640) {
          return Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
            child: Row(
              children: [
                Expanded(child: titleBlock),
                SizedBox(width: 380, child: selector),
                const SizedBox(width: 12),
                ...arrows,
              ],
            ),
          );
        }
        return Padding(
          padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Row(
                children: [
                  Expanded(child: titleBlock),
                  ...arrows,
                ],
              ),
              const SizedBox(height: 16),
              Padding(padding: const EdgeInsets.only(right: 8), child: selector),
            ],
          ),
        );
      },
    );
  }
}
