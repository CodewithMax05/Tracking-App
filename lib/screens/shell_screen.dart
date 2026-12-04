import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../ui/coach_tour.dart';
import '../ui/glass.dart';
import '../ui/level_up.dart';
import '../ui/responsive.dart';
import '../ui/spring_selector.dart';
import '../ui/theme.dart';
import '../usage/period.dart';
import 'achievements_screen.dart';
import 'apps_screen.dart';
import 'dashboard_screen.dart';
import 'insights_screen.dart';
import 'lock_screen.dart';
import 'more_screen.dart';
import 'onboarding_screen.dart';
import 'year_review_screen.dart';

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
  bool _celebrating = false;

  /// Jahresrückblick, der über eine Benachrichtigung geöffnet werden soll
  /// (erst nach dem Entsperren)
  int? _pendingReview;

  static const _tabNames = {
    'overview': 0,
    'apps': 1,
    'insights': 2,
    'achievements': 3,
    'settings': 4,
  };

  AppState get state => widget.state;

  @override
  void initState() {
    super.initState();
    WidgetsBinding.instance.addObserver(this);
    state.resume();
    _openLaunchTab();
  }

  /// Wurde die App über eine Benachrichtigung geöffnet? Dann gleich in den
  /// passenden Bereich springen (z. B. Erfolge).
  Future<void> _openLaunchTab() async {
    final name = await state.system.takeLaunchTab();
    if (name == null || !mounted) return;
    // Andere Apps können die App mit beliebigen Extras starten: nur
    // bekannte Ziele und plausible Jahre annehmen
    var review = name.startsWith('review:') ? int.tryParse(name.substring(7)) : null;
    if (review != null && (review < 2020 || review > DateTime.now().year)) review = null;
    if (name.startsWith('review:') && review == null) return;
    final tab = review != null ? 0 : _tabNames[name];
    if (tab == null) return;
    // Offene Unterseiten (z. B. Shop, App-Details) schließen
    Navigator.of(context).popUntil((route) => route.isFirst);
    setState(() {
      _tab = tab;
      _pendingReview = review;
    });
  }

  void _closeSubpages() => Navigator.of(context).popUntil((route) => route.isFirst);

  /// Rückblick aus einer Benachrichtigung: Jahresansicht zeigen und den
  /// Rückblick darüber öffnen. Läuft erst, wenn die App entsperrt ist.
  void _maybeOpenReview() {
    final year = _pendingReview;
    if (year == null) return;
    _pendingReview = null;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      await state.jumpTo(Period.containing(PeriodKind.year, DateTime(year, 6)));
      if (!mounted) return;
      await Navigator.of(context).push(
        MaterialPageRoute<void>(
          fullscreenDialog: true,
          builder: (_) => YearReviewScreen(state: state, year: year),
        ),
      );
    });
  }

  /// Level-Feier zeigen, sobald es etwas zu feiern gibt
  void _maybeCelebrate() {
    final pending = state.pendingLevelUp;
    if (pending == null || _celebrating) return;
    _celebrating = true;
    WidgetsBinding.instance.addPostFrameCallback((_) async {
      if (!mounted) return;
      await showLevelUp(context, state, pending.$1, pending.$2, from: pending.$3);
      _celebrating = false;
    });
  }

  @override
  void dispose() {
    WidgetsBinding.instance.removeObserver(this);
    super.dispose();
  }

  // Beim Zurückkehren in die App (z. B. aus den Einstellungen) neu sammeln
  @override
  void didChangeAppLifecycleState(AppLifecycleState s) {
    if (s == AppLifecycleState.resumed) {
      // Wieder gesperrt? Dann offene Unterseiten (Shop, Rohdaten, Dialoge …)
      // sofort schließen, sonst lägen sie über der Sperre
      if (state.relockIfDue()) _closeSubpages();
      state.resume();
      _openLaunchTab();
    }
    if (s == AppLifecycleState.paused || s == AppLifecycleState.hidden) state.paused();
  }

  @override
  Widget build(BuildContext context) {
    return ListenableBuilder(
      listenable: state,
      builder: (context, _) {
        if (state.startupError case final error?) return _StartupError(state: state, error: error);
        if (state.hasPermission == null) {
          return const Scaffold(body: Center(child: CircularProgressIndicator()));
        }
        // Einrichtung beim ersten Start (und wenn der Zugriff wieder fehlt)
        if (state.hasPermission == false || !state.onboardingDone) {
          return OnboardingScreen(state: state);
        }
        if (state.locked) {
          WidgetsBinding.instance.addPostFrameCallback((_) {
            if (mounted && state.locked) _closeSubpages();
          });
          return LockScreen(state: state);
        }
        _maybeCelebrate();
        _maybeOpenReview();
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
          // Punkt am Erfolge-Symbol, solange es etwas abzuholen gibt, und an
          // der Übersicht, solange ein fertiger Jahresrückblick wartet
          badges: {if (state.newReviewYear != null) 0, if (state.hasClaimable) 3},
          rainbow: state.themeItem.id == 'theme:rainbow',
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
              snow: state.themeItem.id == 'theme:winter',
              rainbow: state.themeItem.id == 'theme:rainbow',
              stars: state.themeItem.id == 'theme:galaxy',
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
                  // Rundgang einmal nach der Einrichtung (und auf Wunsch
                  // aus den Einstellungen): liegt über allem
                  if (!state.tourDone)
                    Positioned.fill(
                      child: CoachTour(
                        steps: appTourSteps,
                        onTab: (i) {
                          if (_tab != i) setState(() => _tab = i);
                        },
                        onDone: state.finishTour,
                      ),
                    ),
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

/// Die gespeicherten Daten ließen sich nicht öffnen: verständlich erklären,
/// den Fehlertext zum Weiterschicken zeigen und erneut versuchen lassen.
/// Löscht bewusst nichts.
class _StartupError extends StatelessWidget {
  final AppState state;
  final String error;

  const _StartupError({required this.state, required this.error});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return Scaffold(
      body: GlassBackground(
        child: SafeArea(
          child: Center(
            child: SingleChildScrollView(
              padding: const EdgeInsets.all(24),
              child: GlassPanel(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Icon(Icons.storage_rounded, size: 48, color: c.error),
                    const SizedBox(height: 12),
                    Text(
                      'Deine Daten lassen sich gerade nicht öffnen',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.titleLarge,
                    ),
                    const SizedBox(height: 8),
                    Text(
                      'Das kann nach einem Update passieren. Es wurde nichts gelöscht. '
                      'Bitte schick diesen Text an den Entwickler:',
                      textAlign: TextAlign.center,
                      style: theme.textTheme.bodyMedium!.copyWith(color: c.onSurfaceVariant),
                    ),
                    const SizedBox(height: 12),
                    SelectableText(error, style: theme.textTheme.bodySmall),
                    const SizedBox(height: 16),
                    FilledButton.icon(
                      onPressed: state.resume,
                      icon: const Icon(Icons.refresh_rounded),
                      label: const Text('Erneut versuchen'),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
