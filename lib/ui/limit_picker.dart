import 'package:material_ui/material_ui.dart';

import '../util/format.dart';

/// Auswahl für Tageslimits pro App.
const appLimitOptions = [15, 30, 45, 60, 90, 120, 180, 240];

/// Auswahl für das Gesamtlimit aller Apps.
const totalLimitOptions = [60, 90, 120, 180, 240, 300, 360, 480];

/// Zeigt die Limit-Auswahl. Ergebnis: Minuten, 0 = Limit entfernen,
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
    builder: (context) {
      final theme = Theme.of(context);
      return SafeArea(
        child: Padding(
          padding: const EdgeInsets.fromLTRB(24, 0, 24, 24),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Text(title, style: theme.textTheme.titleLarge),
              const SizedBox(height: 16),
              Wrap(
                spacing: 8,
                runSpacing: 8,
                children: [
                  for (final m in options)
                    ChoiceChip(
                      label: Text(formatCompact(Duration(minutes: m))),
                      selected: current == m,
                      shape: const StadiumBorder(),
                      onSelected: (_) => Navigator.pop(context, m),
                    ),
                ],
              ),
              if (current != null) ...[
                const SizedBox(height: 16),
                TextButton.icon(
                  onPressed: () => Navigator.pop(context, 0),
                  icon: const Icon(Icons.delete_outline_rounded),
                  label: const Text('Limit entfernen'),
                ),
              ],
            ],
          ),
        ),
      );
    },
  );
}
