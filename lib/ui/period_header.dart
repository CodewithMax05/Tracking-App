import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../usage/period.dart';
import 'period_picker.dart';
import 'period_strip.dart';
import 'spring_selector.dart';

/// Kopfbereich: Titel des Zeitraums, "Aktuell"-Sprung, Aktualisieren,
/// Tag/Woche/Monat/Jahr-Auswahl und die wischbare Zeitleiste.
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
    final isCurrent = p.contains(DateTime.now());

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

    final actions = <Widget>[
      // Zurück zu heute / dieser Woche / ... (nur wenn man woanders ist)
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 250),
        transitionBuilder: (child, a) => ScaleTransition(scale: a, child: child),
        child: isCurrent
            ? const SizedBox.shrink()
            : FilledButton.tonalIcon(
                key: const ValueKey('today'),
                onPressed: state.goToNow,
                icon: const Icon(Icons.today_rounded, size: 18),
                label: const Text('Aktuell'),
              ),
      ),
      const SizedBox(width: 4),
      IconButton.filledTonal(
        tooltip: 'Im Kalender wählen',
        onPressed: () => showPeriodPicker(context, state),
        icon: const Icon(Icons.calendar_month_rounded),
      ),
      const SizedBox(width: 4),
      IconButton.filledTonal(
        tooltip: 'Aktualisieren',
        onPressed: state.loading ? null : state.refresh,
        icon: state.loading
            ? const SizedBox.square(
                dimension: 20,
                child: CircularProgressIndicator(strokeWidth: 2.5),
              )
            : const Icon(Icons.refresh_rounded),
      ),
    ];

    final selector = SpringSelector(
      labels: const ['Tag', 'Woche', 'Monat', 'Jahr'],
      selected: state.kind.index,
      onChanged: (i) => state.setKind(PeriodKind.values[i]),
    );

    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth >= 640;
        return Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(20, 8, 12, 0),
              child: wide
                  ? Row(
                      children: [
                        Expanded(child: titleBlock),
                        SizedBox(width: 380, child: selector),
                        const SizedBox(width: 12),
                        ...actions,
                      ],
                    )
                  : Column(
                      children: [
                        Row(
                          children: [
                            Expanded(child: titleBlock),
                            ...actions,
                          ],
                        ),
                        const SizedBox(height: 14),
                        Padding(padding: const EdgeInsets.only(right: 8), child: selector),
                      ],
                    ),
            ),
            const SizedBox(height: 8),
            PeriodStrip(state: state),
          ],
        );
      },
    );
  }
}
