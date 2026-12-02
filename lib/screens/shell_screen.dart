import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/glass.dart';
import '../ui/responsive.dart';
import '../ui/spring_selector.dart';
import '../ui/theme.dart';
import 'achievements_screen.dart';
import 'apps_screen.dart';
import 'dashboard_screen.dart';
import 'insights_screen.dart';
import 'lock_screen.dart';
import 'more_screen.dart';
import 'onboarding_screen.dart';
import 'tour_screen.dart';

/// Grundgerüst: prüft die Berechtigung, sammelt beim Öffnen neue Daten und
/// zeigt die vier Bereiche mit schwebender Glas-Navigationsleiste (hochkant
/// unten, im Quermodus links).
class ShellScreen extends StatefulWidget {
  final AppState state;

  const ShellScreen({super.key, required this.state});

  @override
  State<ShellScreen> createState() => _ShellScreenState();
}

class _ShellScreenState extends State<ShellScreen> with WidgetsBindingObserver {
  int _tab = 0;

  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    state.resume();
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Beim Zurückkehren in die App (z. B. aus den Einstellungen) neu sammeln
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) state.resume();
    if (s == AppLifecycleState.paused || s == AppLifecycleState.hidden) state.paused();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        if (state.hasPermission == null) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        // Einrichtung beim ersten Start (und wenn der Zugriff wieder fehlt)
        if (state.hasPermission == false || !state.onboardingDone) {
          return OnboardingScreen(state: state);
        }
        if (state.locked) return LockScreen(state: state);
        // Kurzer Rundgang einmal nach der Einrichtung
        if (!state.tourDone) return TourScreen(onDone: state.finishTour);
        final wide = isWide(context);
        const items = [
          (Icons.space_dashboard_outlined, Icons.space_dashboard_rounded, 'Übersicht'),
          (Icons.apps_outlined, Icons.apps_rounded, 'Apps'),
          (Icons.insights_outlined, Icons.insights_rounded, 'Auswertung'),
          (Icons.emoji_events_outlined, Icons.emoji_events_rounded, 'Erfolge'),
          (Icons.settings_outlined, Icons.settings_rounded, 'Einstellungen'),
        ];
        final nav = GlassNavBar(
          vertical: wide,
          selected: _tab,
          onSelected: (i) => setState(() => _tab = i),
          items: items,
        );
        final pages = IndexedStack(
          index: _tab,
          children: [
            // Nur der sichtbare Bereich darf Hero-Animationen haben,
            // sonst gibt es dasselbe App-Icon doppelt
            for (final (i, page) in [
              DashboardScreen(state: state, onShowAllApps: () => setState(() => _tab = 1)),
              AppsScreen(state: state),
              InsightsScreen(state: state),
              AchievementsScreen(state: state),
              MoreScreen(state: state),
            ].indexed)
              HeroMode(enabled: i == _tab, child: page),
          ],
        );
        return AnnotatedRegion<SystemUiOverlayStyle>(
          value: overlayStyle(Theme.of(context).brightness),
          child: Scaffold(
            extendBody: true,
            body: GlassBackground(
              child: Stack(
                children: [
                  if (wide)
                    // Quermodus: Leiste links, Inhalt rechts daneben (mit
                    // Abstand zur Kamera-Aussparung)
                    Row(
                      crossAxisAlignment: CrossAxisAlignment.stretch,
                      children: [
                        nav,
                        Expanded(
                          child: SafeArea(top: false, bottom: false, left: false, child: pages),
                        ),
                      ],
                    )
                  else
                    pages,
                  // Statusleiste aus Glas, damit gescrollter Inhalt darunter
                  // verschwimmt statt mit der Uhrzeit zu kollidieren
                  Positioned(
                    left: 0,
                    right: 0,
                    top: 0,
                    height: MediaQuery.paddingOf(context).top,
                    child: const GlassPanel(
                      padding: EdgeInsets.zero,
                      borderRadius: BorderRadius.zero,
                      opacity: 0.5,
                      border: false,
                      child: SizedBox.expand(),
                    ),
                  ),
                  if (state.error != null) _errorBanner(context),
                  if (!wide) Positioned(left: 0, right: 0, bottom: 0, child: nav),
                ],
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _errorBanner(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    return SafeArea(
      child: Align(
        alignment: Alignment.topCenter,
        child: Padding(
          padding: const EdgeInsets.all(12),
          child: Material(
            color: c.errorContainer,
            borderRadius: BorderRadius.circular(16),
            child: Padding(
              padding: const EdgeInsets.all(12),
              child: Text(
                'Fehler beim Sammeln: ${state.error}',
                style: TextStyle(color: c.onErrorContainer),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
