import 'package:cupertino_ui/cupertino_ui.dart' show CupertinoTimerPicker, CupertinoTimerPickerMode;
import 'package:material_ui/material_ui.dart';

import '../util/format.dart';

/// Schnellauswahl für Tageslimits pro App.
const appLimitOptions = [15, 30, 60, 120];

/// Schnellauswahl für das Gesamtlimit aller Apps.
const totalLimitOptions = [60, 120, 240, 480];

/// Zeigt die Limit-Auswahl mit Stunden-/Minuten-Rädern (wie beim Wecker).
/// Erlaubt 0:01 bis 23:59. Ergebnis: Minuten, 0 = Limit entfernen,
/// null = abgebrochen.
Future<int?> pickLimit(
  BuildContext context, {
  required String title,
  required int? current,
  List<int> options = appLimitOptions,
}) {
  return showModalBottomSheet<int>(
    context: context,
    showDragHandle: true,
    isScrollControlled: true,
    builder: (context) => _LimitSheet(title: title, current: current, options: options),
  );
}

class _LimitSheet extends StatefulWidget {
  final String title;
  final int? current;
  final List<int> options;

  const _LimitSheet({required this.title, required this.current, required this.options});

  @override
  State<_LimitSheet> createState() => _LimitSheetState();
}

class _LimitSheetState extends State<_LimitSheet> {
  late Duration _value = Duration(minutes: widget.current ?? 60);

  /// Erhöht sich bei Schnellauswahl, damit die Räder neu aufgebaut werden.
  int _wheelKey = 0;

  static const _max = Duration(hours: 23, minutes: 59);

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final valid = _value >= const Duration(minutes: 1) && _value <= _max;

    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(widget.title, style: theme.textTheme.titleLarge),
            const SizedBox(height: 4),
            Text(
              valid ? '${formatCompact(_value)} pro Tag' : 'Mindestens 1 Minute',
              style: theme.textTheme.bodyLarge!.copyWith(
                color: valid ? c.primary : c.error,
                fontWeight: FontWeight.w700,
              ),
            ),
            const SizedBox(height: 8),
            // Räder für Stunden und Minuten (0–23 h, 0–59 min)
            SizedBox(
              height: 200,
              child: CupertinoTimerPicker(
                key: ValueKey(_wheelKey),
                mode: CupertinoTimerPickerMode.hm,
                initialTimerDuration: _value,
                onTimerDurationChanged: (d) => setState(() => _value = d),
              ),
            ),
            const SizedBox(height: 8),
            Wrap(
              spacing: 8,
              runSpacing: 8,
              children: [
                for (final m in widget.options)
                  ActionChip(
                    label: Text(formatCompact(Duration(minutes: m))),
                    shape: const StadiumBorder(),
                    onPressed: () => setState(() {
                      _value = Duration(minutes: m);
                      _wheelKey++;
                    }),
                  ),
              ],
            ),
            const SizedBox(height: 20),
            Row(
              children: [
                if (widget.current != null)
                  TextButton.icon(
                    onPressed: () => Navigator.pop(context, 0),
                    icon: const Icon(Icons.delete_outline_rounded),
                    label: const Text('Limit entfernen'),
                  ),
                const Spacer(),
                FilledButton(
                  onPressed: valid ? () => Navigator.pop(context, _value.inMinutes) : null,
                  child: const Text('Speichern'),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }
}
