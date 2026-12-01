import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/glass.dart';
import '../ui/shapes.dart';

/// Wird gezeigt, solange die App-Sperre aktiv ist. Öffnet den System-Dialog
/// (Fingerabdruck / Gesicht / PIN) direkt beim Erscheinen.
class LockScreen extends StatefulWidget {
  final AppState state;

  const LockScreen({super.key, required this.state});

  @override
  State<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends State<LockScreen> {
  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addPostFrameCallback((_) => widget.state.unlock());
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return Scaffold(
      body: GlassBackground(
        child: Center(
          child: Padding(
            padding: const EdgeInsets.all(24),
            child: GlassPanel(
              padding: const EdgeInsets.all(32),
              child: Column(
                mainAxisSize: MainAxisSize.min,
                children: [
                  CookieBadge(
                    color: c.primaryContainer,
                    size: 96,
                    waves: 12,
                    child: Icon(Icons.lock_rounded, size: 40, color: c.onPrimaryContainer),
                  ),
                  const SizedBox(height: 20),
                  Text('Gesperrt', style: theme.textTheme.headlineMedium),
                  const SizedBox(height: 6),
                  Text(
                    'Entsperre mit Fingerabdruck, Gesicht oder deiner Geräte-PIN.',
                    textAlign: TextAlign.center,
                    style: theme.textTheme.bodyMedium!.copyWith(color: c.onSurfaceVariant),
                  ),
                  const SizedBox(height: 24),
                  FilledButton.icon(
                    onPressed: widget.state.unlock,
                    icon: const Icon(Icons.fingerprint_rounded),
                    label: const Text('Entsperren'),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
