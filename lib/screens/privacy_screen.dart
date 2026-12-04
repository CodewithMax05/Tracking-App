import 'package:material_ui/material_ui.dart';

import '../ui/glass.dart';
import '../ui/responsive.dart';

/// Datenschutz in der App (Kurzfassung von docs/DATENSCHUTZ.md).
class PrivacyScreen extends StatelessWidget {
  const PrivacyScreen({super.key});

  static const _sections = <(IconData, String, String)>[
    (
      Icons.phone_android_rounded,
      'Alles bleibt auf deinem Gerät',
      'GetAddicted hat keinen Server, kein Konto und keine Internet-Berechtigung. '
          'Die App kann technisch nichts senden. Keine Werbung, keine Analyse-Dienste.',
    ),
    (
      Icons.dataset_outlined,
      'Welche Daten',
      'Welche App wann im Vordergrund war, Bildschirm an/aus, Entsperrungen, Datenvolumen '
          'pro App. Optional: wann eine App Medien abspielt oder eine Benachrichtigung schickt. '
          'Gespeichert wird nur App und Zeitpunkt, nie Inhalte, Titel oder Absender.',
    ),
    (
      Icons.enhanced_encryption_rounded,
      'Verschlüsselt',
      'Die Datenbank ist verschlüsselt (ChaCha20-Poly1305), der Schlüssel liegt geschützt im '
          'Android-Keystore. Kein Google-Backup, keine Übertragung beim Gerätewechsel.',
    ),
    (
      Icons.auto_delete_outlined,
      'Wie lange',
      'Rohdaten werden nach 90 Tagen gelöscht. Berechnete Statistiken und Erfolge bleiben, '
          'bis du die App deinstallierst oder ihre Daten löschst.',
    ),
    (
      Icons.widgets_outlined,
      'Widget',
      'Das Homescreen-Widget speichert nur, was es anzeigt (App-Zeit heute, Level, Nr. 1), '
          'weil es ohnehin sichtbar auf dem Startbildschirm steht.',
    ),
    (
      Icons.block_rounded,
      'Limit-Sperre (optional)',
      'Nur wenn du sie einschaltest: Ein Dienst prüft bei eingeschaltetem Bildschirm, welche App '
          'offen ist, und legt nach dem Tageslimit einen Sperrbildschirm darüber. Dafür braucht er '
          '„Über anderen Apps einblenden“. Deine Sperr-PIN wird nur verschlüsselt als Hash gespeichert.',
    ),
    (
      Icons.delete_forever_outlined,
      'Alles löschen',
      'Android-Einstellungen → Apps → GetAddicted → Speicher → „Daten löschen“ entfernt sofort '
          'alles. Beim Deinstallieren ebenso.',
    ),
  ];

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return Scaffold(
      appBar: AppBar(title: const Text('Datenschutz')),
      body: GlassBackground(
        child: MaxWidth(
          width: 720,
          child: ListView(
            padding: const EdgeInsets.fromLTRB(16, 8, 16, 32),
            children: [
              for (final (icon, title, text) in _sections) ...[
                GlassPanel(
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Icon(icon, color: c.primary),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Column(
                          crossAxisAlignment: CrossAxisAlignment.start,
                          children: [
                            Text(title, style: theme.textTheme.titleMedium),
                            const SizedBox(height: 4),
                            Text(text, style: theme.textTheme.bodyMedium),
                          ],
                        ),
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
              ],
            ],
          ),
        ),
      ),
    );
  }
}
