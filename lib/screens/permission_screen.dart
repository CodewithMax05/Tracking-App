import 'package:material_ui/material_ui.dart';

import '../ui/glass.dart';
import '../ui/responsive.dart';
import '../ui/shapes.dart';

/// Onboarding: stellt die App vor, erklärt den Nutzungszugriff und führt in
/// die Einstellungen. Nach der Rückkehr prüft die App automatisch erneut.
class PermissionScreen extends StatelessWidget {
  final VoidCallback onGrant;

  const PermissionScreen({super.key, required this.onGrant});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;

    Widget feature(IconData icon, String title, String text) => Padding(
      padding: const EdgeInsets.symmetric(vertical: 6),
      child: Row(
        children: [
          CookieBadge(
            color: c.primaryContainer,
            size: 44,
            waves: 8,
            child: Icon(icon, size: 22, color: c.onPrimaryContainer),
          ),
          const SizedBox(width: 14),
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

    return Scaffold(
      body: GlassBackground(
        child: SafeArea(
          child: MaxWidth(
            width: 560,
            child: ListView(
              padding: const EdgeInsets.fromLTRB(20, 24, 20, 24),
              children: [
                Center(
                  child: CookieBadge(
                    color: c.primary,
                    size: 120,
                    waves: 12,
                    child: Icon(Icons.favorite_rounded, size: 52, color: c.onPrimary),
                  ),
                ),
                const SizedBox(height: 20),
                Text(
                  'Willkommen bei\nGetAddicted',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.headlineLarge,
                ),
                const SizedBox(height: 8),
                Text(
                  'Deine Bildschirmzeit als Spiel: Statistiken, Level und Erfolge.',
                  textAlign: TextAlign.center,
                  style: theme.textTheme.bodyLarge!.copyWith(color: c.onSurfaceVariant),
                ),
                const SizedBox(height: 20),
                GlassPanel(
                  child: Column(
                    children: [
                      feature(
                        Icons.insights_rounded,
                        'Statistiken',
                        'Tag, Woche, Monat und Jahr, jede App einzeln',
                      ),
                      feature(
                        Icons.emoji_events_rounded,
                        'Erfolge und Level',
                        'Für jede Minute gibt es Erfahrungspunkte',
                      ),
                      feature(
                        Icons.lock_rounded,
                        'Privat',
                        'Verschlüsselt auf deinem Gerät, ohne Internet',
                      ),
                    ],
                  ),
                ),
                const SizedBox(height: 12),
                GlassPanel(
                  child: Column(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Text('Nutzungszugriff erlauben', style: theme.textTheme.titleLarge),
                      const SizedBox(height: 6),
                      Text(
                        'Damit die App sieht, welche Apps du wie lange nutzt, braucht sie den '
                        '„Nutzungszugriff“. Android erlaubt das nur in den Einstellungen.',
                        style: theme.textTheme.bodyMedium,
                      ),
                      const SizedBox(height: 12),
                      const _Step(1, 'Tippe unten auf „Einstellungen öffnen“.'),
                      const _Step(2, 'Wähle in der Liste „GetAddicted“.'),
                      const _Step(3, 'Schalte „Nutzungszugriff erlauben“ ein.'),
                      const _Step(4, 'Kehre mit „Zurück“ in die App zurück.'),
                    ],
                  ),
                ),
                const SizedBox(height: 20),
                FilledButton.icon(
                  onPressed: onGrant,
                  icon: const Icon(Icons.settings_rounded),
                  label: const Text('Einstellungen öffnen'),
                ),
              ],
            ),
          ),
        ),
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
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 5),
      child: Row(
        children: [
          Container(
            width: 28,
            height: 28,
            alignment: Alignment.center,
            decoration: BoxDecoration(color: c.primary, shape: BoxShape.circle),
            child: Text('$number', style: theme.textTheme.labelLarge!.copyWith(color: c.onPrimary)),
          ),
          const SizedBox(width: 12),
          Expanded(child: Text(text, style: theme.textTheme.bodyMedium)),
        ],
      ),
    );
  }
}
