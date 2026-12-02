import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../usage/period.dart';
import '../util/days.dart';

/// Kalender zum direkten Springen: Tag/Woche über einen Monatskalender,
/// Monat über ein Monatsraster, Jahr über eine Liste.
Future<void> showPeriodPicker(BuildContext context, AppState state) {
  return showModalBottomSheet<void>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 16),
        child: _PickerBody(state: state),
      ),
    ),
  );
}

class _PickerBody extends StatefulWidget {
  final AppState state;

  const _PickerBody({required this.state});

  @override
  State<_PickerBody> createState() => _PickerBodyState();
}

class _PickerBodyState extends State<_PickerBody> {
  late int _year = widget.state.period.start.year;

  AppState get state => widget.state;

  DateTime get _first {
    final oldest = state.oldest;
    final today = dayStart(DateTime.now());
    // Mindestens ein Jahr zurück anbieten, auch wenn es noch keine Daten gibt
    final yearAgo = DateTime(today.year - 1, today.month, today.day);
    return oldest == null || oldest.isAfter(yearAgo) ? yearAgo : dayStart(oldest);
  }

  void _pick(Period p) {
    Navigator.of(context).pop();
    state.jumpTo(p);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final kind = state.kind;
    final today = dayStart(DateTime.now());
    final title = switch (kind) {
      PeriodKind.day => 'Tag wählen',
      PeriodKind.week => 'Woche wählen (beliebigen Tag antippen)',
      PeriodKind.month => 'Monat wählen',
      PeriodKind.year => 'Jahr wählen',
    };

    Widget body;
    switch (kind) {
      case PeriodKind.day:
      case PeriodKind.week:
        final initial = state.period.start.isBefore(_first) ? _first : state.period.start;
        body = CalendarDatePicker(
          initialDate: initial.isAfter(today) ? today : initial,
          firstDate: _first,
          lastDate: today,
          onDateChanged: (d) => _pick(Period.containing(kind, d)),
        );
      case PeriodKind.month:
        body = Column(
          mainAxisSize: MainAxisSize.min,
          children: [
            Row(
              mainAxisAlignment: MainAxisAlignment.center,
              children: [
                IconButton(
                  tooltip: 'Jahr zurück',
                  onPressed: _year > _first.year ? () => setState(() => _year--) : null,
                  icon: const Icon(Icons.chevron_left_rounded),
                ),
                SizedBox(
                  width: 100,
                  child: Text(
                    '$_year',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.titleLarge,
                  ),
                ),
                IconButton(
                  tooltip: 'Jahr vor',
                  onPressed: _year < today.year ? () => setState(() => _year++) : null,
                  icon: const Icon(Icons.chevron_right_rounded),
                ),
              ],
            ),
            const SizedBox(height: 8),
            GridView.count(
              crossAxisCount: 4,
              shrinkWrap: true,
              mainAxisSpacing: 8,
              crossAxisSpacing: 8,
              childAspectRatio: 1.6,
              physics: const NeverScrollableScrollPhysics(),
              children: [
                for (var m = 1; m <= 12; m++)
                  () {
                    final p = Period.containing(PeriodKind.month, DateTime(_year, m));
                    final enabled = !p.start.isAfter(today) && p.end.isAfter(_first);
                    final selected = p == state.period;
                    final total = state.periodTotal(p);
                    return Material(
                      color: selected ? c.primary : c.surfaceContainerHigh,
                      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(18)),
                      child: InkWell(
                        borderRadius: BorderRadius.circular(18),
                        onTap: enabled ? () => _pick(p) : null,
                        child: Column(
                          mainAxisAlignment: MainAxisAlignment.center,
                          children: [
                            Text(
                              monthName(p.start).substring(0, 3),
                              style: theme.textTheme.titleSmall!.copyWith(
                                fontWeight: FontWeight.w800,
                                color: selected ? c.onPrimary : (enabled ? c.onSurface : c.outline),
                              ),
                            ),
                            if (total > Duration.zero)
                              Icon(
                                Icons.circle,
                                size: 6,
                                color: selected ? c.onPrimary : c.primary,
                              ),
                          ],
                        ),
                      ),
                    );
                  }(),
              ],
            ),
          ],
        );
      case PeriodKind.year:
        body = Wrap(
          spacing: 8,
          runSpacing: 8,
          children: [
            for (var y = today.year; y >= _first.year; y--)
              ChoiceChip(
                label: Text('$y'),
                selected: state.period.start.year == y,
                shape: const StadiumBorder(),
                onSelected: (_) => _pick(Period.containing(PeriodKind.year, DateTime(y))),
              ),
          ],
        );
    }

    return Column(
      mainAxisSize: MainAxisSize.min,
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Padding(
          padding: const EdgeInsets.symmetric(horizontal: 8),
          child: Text(title, style: theme.textTheme.titleLarge),
        ),
        const SizedBox(height: 8),
        body,
      ],
    );
  }
}
