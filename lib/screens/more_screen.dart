import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../background/background_tasks.dart';
import '../data/database.dart';
import '../ui/glass.dart';
import '../ui/shapes.dart';
import '../util/format.dart';
import 'diagnose_screen.dart';

/// Datenstand, Diagnose und Infos.
class MoreScreen extends StatefulWidget {
  final AppState state;

  const MoreScreen({super.key, required this.state});

  @override
  State<MoreScreen> createState() => _MoreScreenState();
}

class _MoreScreenState extends State<MoreScreen> {
  int? _events;
  HarvestInfo? _last;
  DateTime? _lastBackground;
  int _loadedRevision = -1;

  AppState get state => widget.state;

  Future<void> _load() async {
    _loadedRevision = state.revision;
    final db = state.db;
    final events = await db.eventCount();
    final last = await db.lastHarvest();
    final bg = await db.lastHarvestBy('Hintergrund');
    if (!mounted) return;
    setState(() {
      _events = events;
      _last = last;
      _lastBackground = bg;
    });
  }

  String _when(DateTime? t) =>
      t == null ? 'noch nie' : '${formatDay(t)}, ${formatTime(t).substring(0, 5)}';

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        if (_loadedRevision != state.revision) _load();
        return ListView(
          padding: EdgeInsets.fromLTRB(16, MediaQuery.paddingOf(context).top + 8, 16, 120),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Text(
                    'MEHR',
                    style: theme.textTheme.labelMedium!.copyWith(
                      color: c.primary,
                      letterSpacing: 1.5,
                      fontWeight: FontWeight.w800,
                    ),
                  ),
                  Text('Daten & Diagnose', style: theme.textTheme.headlineLarge),
                ],
              ),
            ),
            GlassPanel(
              child: Row(
                children: [
                  CookieBadge(
                    color: c.primaryContainer,
                    size: 64,
                    child: Icon(Icons.storage_rounded, color: c.onPrimaryContainer),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          '${_events ?? '…'} Events gespeichert',
                          style: theme.textTheme.titleMedium,
                        ),
                        if (state.oldest != null)
                          Text(
                            'seit ${formatDate(state.oldest!)}',
                            style: theme.textTheme.bodyMedium!.copyWith(color: c.onSurfaceVariant),
                          ),
                        const SizedBox(height: 8),
                        Text(
                          'Letzte Sammlung: ${_when(_last?.time)}'
                          '${_last == null ? '' : ' (${_last!.source}, +${_last!.inserted})'}',
                          style: theme.textTheme.bodySmall,
                        ),
                        Text(
                          'Letzte Hintergrund-Sammlung: ${_when(_lastBackground)}',
                          style: theme.textTheme.bodySmall,
                        ),
                      ],
                    ),
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GlassPanel(
              padding: const EdgeInsets.symmetric(vertical: 8),
              child: Column(
                children: [
                  _tile(
                    context,
                    Icons.refresh_rounded,
                    'Jetzt sammeln',
                    'Neue Nutzungsdaten von Android holen',
                    () async {
                      final r = await state.refresh();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        SnackBar(
                          content: Text(
                            r == null ? 'Sammeln fehlgeschlagen.' : '${r.inserted} neue Events.',
                          ),
                        ),
                      );
                    },
                  ),
                  _tile(
                    context,
                    Icons.schedule_rounded,
                    'Hintergrund-Sammlung testen',
                    'Startet den Hintergrund-Job einmal sofort',
                    () async {
                      await runBackgroundHarvestOnce();
                      if (!context.mounted) return;
                      ScaffoldMessenger.of(context).showSnackBar(
                        const SnackBar(
                          content: Text('Gestartet. In ein paar Sekunden "Jetzt sammeln" tippen.'),
                        ),
                      );
                    },
                  ),
                  _tile(
                    context,
                    Icons.data_object_rounded,
                    'Rohdaten ansehen',
                    'Sitzungen, Events und Vergleich mit Android',
                    () {
                      Navigator.of(context)
                          .push(MaterialPageRoute(builder: (_) => DiagnoseScreen(db: state.db)));
                    },
                  ),
                  _tile(
                    context,
                    Icons.admin_panel_settings_rounded,
                    'Nutzungszugriff',
                    'Berechtigung in den Einstellungen ansehen',
                    state.collector.openPermissionSettings,
                  ),
                ],
              ),
            ),
            const SizedBox(height: 12),
            GlassPanel(
              child: Row(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [
                  Icon(Icons.lock_rounded, color: c.primary),
                  const SizedBox(width: 12),
                  Expanded(
                    child: Text(
                      'Alle Daten bleiben auf diesem Gerät. Die App hat keinen Server '
                      'und sendet nichts ins Internet.',
                      style: theme.textTheme.bodyMedium,
                    ),
                  ),
                ],
              ),
            ),
          ],
        );
      },
    );
  }

  Widget _tile(
    BuildContext context,
    IconData icon,
    String title,
    String subtitle,
    VoidCallback onTap,
  ) {
    final c = Theme.of(context).colorScheme;
    return ListTile(
      contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
      leading: Container(
        width: 40,
        height: 40,
        decoration: BoxDecoration(
          color: c.secondaryContainer,
          borderRadius: BorderRadius.circular(14),
        ),
        child: Icon(icon, color: c.onSecondaryContainer, size: 22),
      ),
      title: Text(title),
      subtitle: Text(subtitle),
      onTap: onTap,
    );
  }
}
