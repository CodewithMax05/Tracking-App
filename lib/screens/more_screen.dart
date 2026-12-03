import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../background/background_tasks.dart';
import '../data/database.dart';
import '../ui/coach_tour.dart';
import '../ui/glass.dart';
import '../ui/responsive.dart';
import '../ui/shapes.dart';
import '../data/secure_db.dart';
import '../util/days.dart';
import '../util/format.dart';
import '../version.dart';
import 'diagnose_screen.dart';
import 'privacy_screen.dart';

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
  int? _size;
  int? _firstStats;

  /// Versteckte Entwickler-Optionen (7× auf die Version tippen)
  bool _dev = false;
  bool _devLoaded = false;
  int _versionTaps = 0;

  AppState get state => widget.state;

  Future<void> _load() async {
    _loadedRevision = state.revision;
    final db = state.db;
    final events = await db.eventCount();
    final last = await db.lastHarvest();
    final bg = await db.lastHarvestBy('Hintergrund');
    final days = await db.computedDays();
    final dev = await db.getMeta('devMode') == '1';
    int? size;
    try {
      size = await databaseSize();
    } catch (_) {
      size = null; // z. B. in Tests ohne Dateisystem-Plugin
    }
    if (!mounted) return;
    setState(() {
      _events = events;
      _last = last;
      _lastBackground = bg;
      _size = size;
      _firstStats = days.isEmpty ? null : days.reduce((a, b) => a < b ? a : b);
      // Nur einmal aus der DB übernehmen: ein späteres Neuladen darf ein
      // gerade umgeschaltetes "an/aus" nicht überschreiben
      if (!_devLoaded) _dev = dev;
      _devLoaded = true;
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
          // Alles aufbauen, damit der Rundgang auch quer "Rundgang ansehen" findet
          scrollCacheExtent: const ScrollCacheExtent.pixels(1500),
          padding: EdgeInsets.fromLTRB(
            16,
            MediaQuery.paddingOf(context).top + 8,
            16,
            bottomSpace(context),
          ),
          children: [
            Padding(
              padding: const EdgeInsets.fromLTRB(4, 0, 4, 16),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.start,
                children: [Text('Einstellungen', style: theme.textTheme.headlineLarge)],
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
                          _size == null ? 'Speicher' : '${formatBytes(_size!)} belegt',
                          style: theme.textTheme.titleMedium,
                        ),
                        Text(
                          '${_events ?? '…'} Rohdaten-Events'
                          '${state.oldest != null ? ' seit ${formatDate(state.oldest!)}' : ''}',
                          style: theme.textTheme.bodyMedium!.copyWith(color: c.onSurfaceVariant),
                        ),
                        if (_firstStats != null)
                          Text(
                            'Statistiken seit ${formatDate(fromDayKey(_firstStats!))}',
                            style: theme.textTheme.bodyMedium!.copyWith(color: c.onSurfaceVariant),
                          ),
                        Text(
                          'Rohdaten werden nach 90 Tagen gelöscht, Statistiken und Erfolge bleiben.',
                          style: theme.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant),
                        ),
                        if (_dev) ...[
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
                    Icons.music_note_rounded,
                    'Medien & Benachrichtigungen: ${state.mediaAccess ? 'an' : 'aus'}',
                    'Erkennt Musik/Videos im Hintergrund und zählt Benachrichtigungen pro App. '
                        'Liest dabei keine Inhalte.',
                    state.collector.openMediaAccessSettings,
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
            _securityCard(context),
            const SizedBox(height: 12),
            _aboutCard(context),
            if (_dev) ...[const SizedBox(height: 12), _devCard(context)],
          ],
        );
      },
    );
  }

  Widget _aboutCard(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return GlassPanel(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        children: [
          SwitchListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
            secondary: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: c.secondaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.music_note_rounded, color: c.onSecondaryContainer, size: 22),
            ),
            title: const Text('Töne'),
            subtitle: const Text('Klang bei Level-Aufstieg und Cookies (nicht im Lautlos-Modus)'),
            value: state.soundsOn,
            onChanged: state.setSounds,
          ),
          KeyedSubtree(
            key: TourTargets.settings,
            child: _tile(
              context,
              Icons.replay_rounded,
              'Rundgang ansehen',
              'Kurz zeigen, wo was in der App ist',
              state.replayTour,
            ),
          ),
          _tile(
            context,
            Icons.privacy_tip_outlined,
            'Datenschutz',
            'Welche Daten die App nutzt und wie sie geschützt sind',
            () =>
                Navigator.of(context)
                    .push(MaterialPageRoute(builder: (_) => const PrivacyScreen())),
          ),
          ListTile(
            contentPadding: const EdgeInsets.symmetric(horizontal: 20, vertical: 2),
            leading: Container(
              width: 40,
              height: 40,
              decoration: BoxDecoration(
                color: c.secondaryContainer,
                borderRadius: BorderRadius.circular(14),
              ),
              child: Icon(Icons.info_outline_rounded, color: c.onSecondaryContainer, size: 22),
            ),
            title: const Text('GetAddicted'),
            subtitle: const Text('Version $appVersion'),
            // 7× tippen: Entwickler-Optionen ein-/ausblenden (wie bei Android)
            onTap: () {
              if (++_versionTaps < 7) return;
              _versionTaps = 0;
              _setDev(!_dev);
            },
          ),
        ],
      ),
    );
  }

  Future<void> _setDev(bool on) async {
    await state.db.setMeta('devMode', on ? '1' : '0');
    if (!mounted) return;
    setState(() {
      _dev = on;
      _devLoaded = true;
    });
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(on ? 'Entwickler-Optionen an' : 'Entwickler-Optionen aus')),
    );
  }

  /// Werkzeuge zum Testen der Datenerfassung, für normale Nutzer versteckt.
  Widget _devCard(BuildContext context) {
    final theme = Theme.of(context);
    return GlassPanel(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Padding(
            padding: const EdgeInsets.fromLTRB(20, 8, 20, 4),
            child: Text('Entwickler', style: theme.textTheme.titleMedium),
          ),
          _tile(
            context,
            Icons.schedule_rounded,
            'Hintergrund-Sammlung testen',
            'Startet den stündlichen Hintergrund-Job einmal sofort',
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
            Icons.visibility_off_rounded,
            'Entwickler-Optionen ausblenden',
            'Wieder einblenden: 7× auf die Version tippen',
            () => _setDev(false),
          ),
        ],
      ),
    );
  }

  Widget _securityCard(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    Widget fact(IconData icon, String title, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Icon(icon, size: 20, color: c.primary),
          const SizedBox(width: 12),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(title, style: theme.textTheme.titleSmall),
                Text(text, style: theme.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant)),
              ],
            ),
          ),
        ],
      ),
    );
    return GlassPanel(
      padding: const EdgeInsets.fromLTRB(20, 12, 20, 16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          SwitchListTile(
            contentPadding: EdgeInsets.zero,
            secondary: Icon(Icons.fingerprint_rounded, color: c.primary),
            title: const Text('App-Sperre'),
            subtitle: const Text(
              'Beim Öffnen Fingerabdruck, Gesicht oder PIN verlangen. '
              'Inhalt ist dann auch in der App-Übersicht verborgen.',
            ),
            value: state.lockEnabled,
            onChanged: (v) async {
              final error = await state.setLockEnabled(v);
              if (error != null && context.mounted) {
                ScaffoldMessenger.of(context).showSnackBar(SnackBar(content: Text(error)));
              }
            },
          ),
          if (state.lockEnabled)
            ListTile(
              contentPadding: EdgeInsets.zero,
              leading: Icon(Icons.timer_outlined, color: c.primary),
              title: const Text('Sperren nach'),
              subtitle: const Text('So lange darf die App im Hintergrund sein, ohne neu zu fragen'),
              trailing: DropdownButton<Duration>(
                value: state.lockDelay,
                underline: const SizedBox.shrink(),
                borderRadius: BorderRadius.circular(16),
                items: [
                  for (final d in AppState.lockDelays)
                    DropdownMenuItem(value: d, child: Text(formatCompact(d))),
                ],
                onChanged: (d) {
                  if (d != null) state.setLockDelay(d);
                },
              ),
            ),
          const Divider(),
          Text('So sind deine Daten geschützt', style: theme.textTheme.titleMedium),
          const SizedBox(height: 4),
          fact(
            Icons.enhanced_encryption_rounded,
            'Verschlüsselte Datenbank',
            'ChaCha20-Poly1305. Der Schlüssel liegt geschützt im Android-Keystore '
                '(Sicherheits-Hardware) und nie im Klartext auf dem Gerät.',
          ),
          fact(
            Icons.wifi_off_rounded,
            'Kein Internet',
            'Die App hat keine Internet-Berechtigung und kann nichts senden.',
          ),
          fact(
            Icons.music_off_rounded,
            'Zählen ohne Mitlesen',
            'Bei Medien und Benachrichtigungen wird nur gespeichert, welche App wann. '
                'Nie Titel, Texte oder Absender. Auch der Zwischenspeicher ist verschlüsselt.',
          ),
          fact(
            Icons.cloud_off_rounded,
            'Kein Backup',
            'Die Daten landen nicht im Google-Backup und werden beim Gerätewechsel nicht kopiert.',
          ),
          fact(
            Icons.folder_off_rounded,
            'Nur diese App',
            'Andere Apps haben keinen Zugriff auf den privaten Speicher der App.',
          ),
        ],
      ),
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
