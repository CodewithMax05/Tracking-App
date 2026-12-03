import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/app_icon.dart';
import '../ui/glass.dart';
import '../ui/responsive.dart';
import '../ui/shapes.dart';

/// Einrichtung beim ersten Start, Schritt für Schritt:
/// Willkommen → Nutzungszugriff (nötig) → Benachrichtigungen (optional) →
/// Medien & Benachrichtigungen erkennen (optional) → Fertig.
///
/// Jeder Berechtigungs-Schritt zeigt animiert, welcher Schalter umgelegt
/// werden muss, öffnet die Einstellung direkt und erkennt selbst, wenn die
/// Berechtigung erteilt ist.
class OnboardingScreen extends StatefulWidget {
  final AppState state;

  const OnboardingScreen({super.key, required this.state});

  @override
  State<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends State<OnboardingScreen> with WidgetsBindingObserver {
  final _pages = PageController();
  int _page = 0;
  static const _count = 5;

  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    // Falls der Nutzungszugriff schon erteilt ist, direkt beim passenden
    // Schritt weitermachen
    WidgetsBinding.instance.addPostFrameCallback((_) => state.refreshPermissions());
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    _pages.dispose();
    super.dispose();
  }

  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    // Zurück aus den Einstellungen: Stand neu prüfen
    if (s == AppLifecycleState.resumed) state.refreshPermissions();
  }

  void _go(int page) {
    _pages.animateToPage(
      page,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        final usage = state.hasPermission ?? false;
        return Scaffold(
          body: GlassBackground(
            child: SafeArea(
              child: MaxWidth(
                width: 560,
                child: Column(
                  children: [
                    // Fortschritt als Punkte
                    Padding(
                      padding: const EdgeInsets.only(top: 16, bottom: 8),
                      child: Row(
                        mainAxisAlignment: MainAxisAlignment.center,
                        children: [
                          for (var i = 0; i < _count; i++)
                            AnimatedContainer(
                              duration: const Duration(milliseconds: 300),
                              margin: const EdgeInsets.symmetric(horizontal: 4),
                              width: i == _page ? 24 : 8,
                              height: 8,
                              decoration: BoxDecoration(
                                color: i <= _page ? c.primary : c.outlineVariant,
                                borderRadius: BorderRadius.circular(4),
                              ),
                            ),
                        ],
                      ),
                    ),
                    Expanded(
                      child: PageView(
                        controller: _pages,
                        // Nur über die Knöpfe weiter (Nutzungszugriff ist Pflicht)
                        physics: const NeverScrollableScrollPhysics(),
                        onPageChanged: (i) => setState(() => _page = i),
                        children: [
                          _welcome(context),
                          _usageStep(context, usage),
                          _notificationStep(context),
                          _mediaStep(context),
                          _done(context),
                        ],
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _scroll(List<Widget> children) =>
      ListView(padding: const EdgeInsets.fromLTRB(20, 8, 20, 24), children: children);

  Widget _welcome(BuildContext context) {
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
    return _scroll([
      const SizedBox(height: 12),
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
            feature(Icons.lock_rounded, 'Privat', 'Verschlüsselt auf deinem Gerät, ohne Internet'),
          ],
        ),
      ),
      const SizedBox(height: 20),
      FilledButton(onPressed: () => _go(1), child: const Text('Einrichten (1 Minute)')),
    ]);
  }

  /// Gemeinsamer Aufbau eines Berechtigungs-Schritts.
  Widget _permissionStep(
    BuildContext context, {
    required String title,
    required String text,
    required Widget demo,
    required bool granted,
    required String grantLabel,
    required VoidCallback onGrant,
    required VoidCallback onNext,
    bool optional = false,
    String? note,
  }) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return _scroll([
      Text(
        optional ? 'OPTIONAL' : 'NÖTIG',
        style: theme.textTheme.labelMedium!.copyWith(
          color: c.primary,
          letterSpacing: 1.5,
          fontWeight: FontWeight.w800,
        ),
      ),
      const SizedBox(height: 4),
      Text(title, style: theme.textTheme.headlineMedium),
      const SizedBox(height: 8),
      Text(text, style: theme.textTheme.bodyLarge),
      const SizedBox(height: 16),
      demo,
      if (note != null) ...[
        const SizedBox(height: 8),
        Text(note, style: theme.textTheme.bodySmall!.copyWith(color: c.onSurfaceVariant)),
      ],
      const SizedBox(height: 20),
      AnimatedSwitcher(
        duration: const Duration(milliseconds: 300),
        child: granted
            ? Container(
                key: const ValueKey('ok'),
                padding: const EdgeInsets.all(14),
                decoration: BoxDecoration(
                  color: c.tertiaryContainer,
                  borderRadius: BorderRadius.circular(20),
                ),
                child: Row(
                  children: [
                    Icon(Icons.check_circle_rounded, color: c.onTertiaryContainer),
                    const SizedBox(width: 10),
                    Text(
                      'Erlaubt, super!',
                      style: theme.textTheme.titleMedium!.copyWith(color: c.onTertiaryContainer),
                    ),
                  ],
                ),
              )
            : FilledButton.icon(
                key: const ValueKey('grant'),
                onPressed: onGrant,
                icon: const Icon(Icons.open_in_new_rounded),
                label: Text(grantLabel),
              ),
      ),
      const SizedBox(height: 8),
      if (granted)
        FilledButton(onPressed: onNext, child: const Text('Weiter'))
      else if (optional)
        TextButton(onPressed: onNext, child: const Text('Überspringen')),
    ]);
  }

  Widget _usageStep(BuildContext context, bool granted) => _permissionStep(
    context,
    title: 'Nutzungszugriff',
    text:
        'Damit GetAddicted sieht, welche Apps du wie lange nutzt, braucht es den '
        'Nutzungszugriff. Ich öffne dir die richtige Einstellung, du legst nur den '
        'Schalter um:',
    demo: _SettingsDemo(state: state, switchLabel: 'Nutzungszugriff erlauben'),
    note: 'Landet Android in einer Liste statt direkt bei der App: dort „GetAddicted“ antippen.',
    granted: granted,
    grantLabel: 'Einstellung öffnen',
    onGrant: () => state.system.openGuided(
      'usage',
      hint: 'Schalte „Nutzungszugriff erlauben“ ein. GetAddicted kommt danach von selbst zurück.',
    ),
    onNext: () => _go(2),
  );

  Widget _notificationStep(BuildContext context) => _permissionStep(
    context,
    title: 'Benachrichtigungen',
    text:
        'Für neue Erfolge, Level-Aufstiege und erreichte Tageslimits. '
        'Android fragt dich gleich in einem kleinen Fenster:',
    demo: _DialogDemo(),
    granted: state.notificationsEnabled,
    grantLabel: 'Benachrichtigungen erlauben',
    onGrant: () async {
      await state.requestNotifications();
      // Der Dialog liegt über der App; danach neu prüfen
      Future.delayed(const Duration(seconds: 1), state.refreshPermissions);
    },
    onNext: () => _go(3),
    optional: true,
  );

  Widget _mediaStep(BuildContext context) => _permissionStep(
    context,
    title: 'Musik & Benachrichtigungen erkennen',
    text:
        'Damit zählt GetAddicted, wie lange Musik, Videos und Podcasts im Hintergrund '
        'laufen, und wie viele Benachrichtigungen jede App schickt. Inhalte werden nie gelesen.',
    demo: _SettingsDemo(state: state, switchLabel: 'Benachrichtigungszugriff erlauben'),
    note:
        'Android zeigt danach eine Warnung, weil dieser Zugriff viel erlauben würde. '
        'GetAddicted speichert nur, welche App wann etwas abspielt oder meldet.',
    granted: state.mediaAccess,
    grantLabel: 'Einstellung öffnen',
    onGrant: () => state.system.openGuided(
      'media',
      hint: 'Schalte den Zugriff ein und bestätige mit „Zulassen“.',
    ),
    onNext: () => _go(4),
    optional: true,
  );

  Widget _done(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return _scroll([
      const SizedBox(height: 40),
      Center(
        child: CookieBadge(
          color: c.tertiary,
          size: 140,
          waves: 12,
          child: Icon(Icons.rocket_launch_rounded, size: 64, color: c.onTertiary),
        ),
      ),
      const SizedBox(height: 24),
      Text('Alles bereit!', textAlign: TextAlign.center, style: theme.textTheme.headlineLarge),
      const SizedBox(height: 8),
      Text(
        'Ab jetzt zählt jede Minute. Tipp: Leg dir das Widget auf den Startbildschirm, '
        'dann siehst du dein Level immer.',
        textAlign: TextAlign.center,
        style: theme.textTheme.bodyLarge!.copyWith(color: c.onSurfaceVariant),
      ),
      const SizedBox(height: 28),
      FilledButton.icon(
        onPressed: () async {
          try {
            await state.finishOnboarding();
          } catch (e) {
            // Nicht still scheitern: Fehler zeigen (z. B. Datenbank kaputt)
            if (context.mounted) {
              ScaffoldMessenger.of(context)
                  .showSnackBar(SnackBar(content: Text('Speichern fehlgeschlagen: $e')));
            }
          }
        },
        icon: const Icon(Icons.arrow_forward_rounded),
        label: const Text('Los geht’s'),
      ),
    ]);
  }
}

/// Nachbau einer Android-Einstellungsseite: Ein Finger tippt auf den
/// Schalter, der Schalter geht an. Zeigt, was man gleich tun muss.
class _SettingsDemo extends StatefulWidget {
  final AppState state;
  final String switchLabel;

  const _SettingsDemo({required this.state, required this.switchLabel});

  @override
  State<_SettingsDemo> createState() => _SettingsDemoState();
}

class _SettingsDemoState extends State<_SettingsDemo> with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 3200))
    ..repeat();

  @override
  void initState() {
    super.initState();
    widget.state.icons.ensure([_ownPackage]);
  }

  /// Paketname dieser App (für das eigene Icon in der Vorschau).
  static const _ownPackage = 'com.getaddicted.app';

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return Container(
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c.outlineVariant),
      ),
      padding: const EdgeInsets.all(16),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          Row(
            children: [
              Icon(Icons.arrow_back_rounded, size: 20, color: c.onSurfaceVariant),
              const SizedBox(width: 12),
              Text('Einstellungen', style: theme.textTheme.titleMedium),
            ],
          ),
          const SizedBox(height: 16),
          Row(
            children: [
              AppIcon(
                cache: widget.state.icons,
                package: _ownPackage,
                label: 'GetAddicted',
                size: 36,
              ),
              const SizedBox(width: 12),
              Text('GetAddicted', style: theme.textTheme.titleSmall),
            ],
          ),
          const SizedBox(height: 12),
          AnimatedBuilder(
            animation: _anim,
            builder: (context, _) {
              final t = _anim.value;
              // 0–0.35 Finger kommt, 0.35–0.45 Tippen, danach Schalter an
              final on = t > 0.42 && t < 0.95;
              final tap = t > 0.32 && t < 0.5;
              final fingerIn = Curves.easeOut.transform((t / 0.35).clamp(0.0, 1.0));
              return Stack(
                clipBehavior: Clip.none,
                children: [
                  Container(
                    padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 10),
                    decoration: BoxDecoration(
                      color: c.primaryContainer.withValues(alpha: 0.5),
                      borderRadius: BorderRadius.circular(16),
                    ),
                    child: Row(
                      children: [
                        Expanded(child: Text(widget.switchLabel, style: theme.textTheme.bodyLarge)),
                        IgnorePointer(
                          child: Switch(value: on, onChanged: (_) {}),
                        ),
                      ],
                    ),
                  ),
                  // Finger zeigt auf den Schalter
                  Positioned(
                    right: 8,
                    bottom: -34 + 18 * (1 - fingerIn),
                    child: Opacity(
                      opacity: t < 0.9 ? fingerIn : 0,
                      child: Stack(
                        alignment: Alignment.topCenter,
                        children: [
                          if (tap)
                            Container(
                              width: 44,
                              height: 44,
                              decoration: BoxDecoration(
                                shape: BoxShape.circle,
                                color: c.primary.withValues(alpha: 0.25),
                              ),
                            ),
                          Padding(
                            padding: const EdgeInsets.only(top: 10),
                            child: Icon(Icons.touch_app_rounded, size: 36, color: c.primary),
                          ),
                        ],
                      ),
                    ),
                  ),
                ],
              );
            },
          ),
          const SizedBox(height: 22),
        ],
      ),
    );
  }
}

/// Nachbau des Android-Dialogs "Benachrichtigungen erlauben?".
class _DialogDemo extends StatelessWidget {
  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return Container(
      padding: const EdgeInsets.all(20),
      decoration: BoxDecoration(
        color: c.surfaceContainerLowest,
        borderRadius: BorderRadius.circular(24),
        border: Border.all(color: c.outlineVariant),
      ),
      child: Column(
        children: [
          Icon(Icons.notifications_active_outlined, color: c.primary),
          const SizedBox(height: 8),
          Text(
            'GetAddicted erlauben, dir Benachrichtigungen zu senden?',
            textAlign: TextAlign.center,
            style: theme.textTheme.titleSmall,
          ),
          const SizedBox(height: 12),
          Container(
            width: double.infinity,
            padding: const EdgeInsets.symmetric(vertical: 10),
            decoration: BoxDecoration(color: c.primary, borderRadius: BorderRadius.circular(100)),
            child: Text(
              'Zulassen',
              textAlign: TextAlign.center,
              style: theme.textTheme.labelLarge!.copyWith(color: c.onPrimary),
            ),
          ),
          const SizedBox(height: 6),
          Text(
            'Nicht zulassen',
            style: theme.textTheme.labelLarge!.copyWith(color: c.onSurfaceVariant),
          ),
        ],
      ),
    );
  }
}
