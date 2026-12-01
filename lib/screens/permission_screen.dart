import 'package:material_ui/material_ui.dart';

/// Onboarding: erklärt den Nutzungszugriff und führt in die Einstellungen.
/// Nach der Rückkehr prüft die App automatisch erneut.
class PermissionScreen extends StatelessWidget {
  final VoidCallback onGrant;

  const PermissionScreen({super.key, required this.onGrant});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    return Scaffold(
      appBar: AppBar(title: const Text('Willkommen')),
      body: ListView(
        padding: const EdgeInsets.all(24),
        children: [
          Icon(Icons.insights, size: 56, color: theme.colorScheme.primary),
          const SizedBox(height: 16),
          Text('Nutzungszugriff erlauben', style: theme.textTheme.headlineSmall),
          const SizedBox(height: 12),
          const Text(
            'Damit die App sehen kann, welche Apps du wie lange nutzt, braucht sie '
            'den „Nutzungszugriff“. Android erlaubt das nur über die Einstellungen.',
          ),
          const SizedBox(height: 20),
          const _Step(1, 'Tippe unten auf „Einstellungen öffnen“.'),
          const _Step(2, 'Wähle in der Liste „Tracking-App“.'),
          const _Step(3, 'Schalte „Nutzungszugriff erlauben“ ein.'),
          const _Step(4, 'Kehre mit „Zurück“ in die App zurück.'),
          const SizedBox(height: 20),
          Card(
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Row(
                children: [
                  Icon(Icons.lock, color: theme.colorScheme.primary),
                  const SizedBox(width: 12),
                  const Expanded(
                    child: Text(
                      'Alle Daten bleiben auf deinem Gerät. '
                      'Es wird nichts hochgeladen.',
                    ),
                  ),
                ],
              ),
            ),
          ),
          const SizedBox(height: 24),
          FilledButton.icon(
            onPressed: onGrant,
            icon: const Icon(Icons.settings),
            label: const Text('Einstellungen öffnen'),
          ),
        ],
      ),
    );
  }
}

class _Step extends StatelessWidget {
  final int number;
  final String text;

  const _Step(this.number, this.text);

  @override
  Widget build(BuildContext context) {
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          CircleAvatar(radius: 14, child: Text('$number')),
          const SizedBox(width: 12),
          Expanded(child: Text(text)),
        ],
      ),
    );
  }
}
