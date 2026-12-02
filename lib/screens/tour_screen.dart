import 'package:material_ui/material_ui.dart';

import '../ui/glass.dart';
import '../ui/responsive.dart';
import '../ui/shapes.dart';

/// Kurzer Rundgang nach der Einrichtung: zeigt in 6 Karten, wo was ist.
/// Später erneut aufrufbar unter Einstellungen → "Rundgang ansehen".
class TourScreen extends StatefulWidget {
  final VoidCallback onDone;

  const TourScreen({super.key, required this.onDone});

  @override
  State<TourScreen> createState() => _TourScreenState();
}

class _Step {
  final IconData icon;
  final String title;
  final List<(IconData, String)> points;

  const _Step(this.icon, this.title, this.points);
}

const _steps = [
  _Step(Icons.space_dashboard_rounded, 'Übersicht', [
    (Icons.date_range_rounded, 'Oben Tag, Woche, Monat oder Jahr wählen.'),
    (Icons.swipe_rounded, 'Zeitleiste darunter wischen und antippen, um zurückzuspringen.'),
    (
      Icons.calendar_month_rounded,
      'Kalender-Knopf: direkt ein Datum wählen. „Aktuell“ bringt dich zurück.',
    ),
    (Icons.refresh_rounded, 'Nach unten ziehen oder ↻ antippen aktualisiert.'),
  ]),
  _Step(Icons.apps_rounded, 'Apps', [
    (Icons.sort_rounded, 'Alle Apps nach Nutzung, Hintergrund oder Öffnungen sortieren.'),
    (Icons.touch_app_rounded, 'Eine App antippen: Verlauf, Sitzungen, Datenvolumen.'),
    (Icons.category_rounded, 'In den App-Details die Kategorie ändern, wenn sie nicht passt.'),
    (Icons.timer_outlined, 'Dort auch ein Tageslimit setzen, es erinnert dich per Hinweis.'),
  ]),
  _Step(Icons.insights_rounded, 'Auswertung', [
    (Icons.compare_arrows_rounded, 'Vergleich mit der Vorwoche und Trend über 8 Wochen.'),
    (Icons.nightlight_round, 'Entsperrungen und Nachtnutzung.'),
    (Icons.all_inclusive_rounded, 'Ein Gesamtlimit für alle Apps zusammen.'),
  ]),
  _Step(Icons.emoji_events_rounded, 'Erfolge', [
    (Icons.military_tech_rounded, 'Jede Minute bringt Erfahrungspunkte, so steigst du im Level.'),
    (Icons.stars_rounded, 'Über 25 Erfolge mit je 5 Stufen, auch pro Kategorie.'),
    (Icons.auto_awesome_rounded, 'Ab 30. Dezember: dein Jahresrückblick in der Jahresansicht.'),
  ]),
  _Step(Icons.settings_rounded, 'Einstellungen', [
    (Icons.fingerprint_rounded, 'App-Sperre mit Fingerabdruck oder PIN.'),
    (Icons.music_note_rounded, 'Musik- und Benachrichtigungs-Erkennung ein- oder ausschalten.'),
    (Icons.privacy_tip_outlined, 'Datenschutz: alles bleibt verschlüsselt auf dem Handy.'),
    (Icons.replay_rounded, 'Diesen Rundgang jederzeit wieder ansehen.'),
  ]),
  _Step(Icons.widgets_rounded, 'Tipp: Widget', [
    (Icons.touch_app_rounded, 'Startbildschirm lange drücken → „Widgets“ → GetAddicted.'),
    (Icons.today_rounded, 'Zeigt deine App-Zeit heute, dein Level und deine Nr. 1.'),
  ]),
];

class _TourScreenState extends State<TourScreen> {
  final _pages = PageController();
  int _page = 0;

  @override
  void dispose() {
    _pages.dispose();
    super.dispose();
  }

  void _next() {
    if (_page == _steps.length - 1) {
      widget.onDone();
      return;
    }
    _pages.nextPage(duration: const Duration(milliseconds: 400), curve: Curves.easeOutCubic);
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final last = _page == _steps.length - 1;
    return Scaffold(
      body: GlassBackground(
        child: SafeArea(
          child: MaxWidth(
            width: 560,
            child: Column(
              children: [
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 8, 8, 0),
                  child: Row(
                    children: [
                      Text(
                        'Rundgang ${_page + 1}/${_steps.length}',
                        style: theme.textTheme.labelLarge!.copyWith(color: c.primary),
                      ),
                      const Spacer(),
                      TextButton(onPressed: widget.onDone, child: const Text('Überspringen')),
                    ],
                  ),
                ),
                Expanded(
                  child: PageView(
                    controller: _pages,
                    onPageChanged: (i) => setState(() => _page = i),
                    children: [for (final s in _steps) _stepPage(context, s)],
                  ),
                ),
                Padding(
                  padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
                  child: Row(
                    children: [
                      for (var i = 0; i < _steps.length; i++)
                        AnimatedContainer(
                          duration: const Duration(milliseconds: 300),
                          margin: const EdgeInsets.only(right: 6),
                          width: i == _page ? 22 : 8,
                          height: 8,
                          decoration: BoxDecoration(
                            color: i <= _page ? c.primary : c.outlineVariant,
                            borderRadius: BorderRadius.circular(4),
                          ),
                        ),
                      const Spacer(),
                      FilledButton.icon(
                        onPressed: _next,
                        icon: Icon(last ? Icons.check_rounded : Icons.arrow_forward_rounded),
                        label: Text(last ? 'Fertig' : 'Weiter'),
                      ),
                    ],
                  ),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }

  Widget _stepPage(BuildContext context, _Step s) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 16, 20, 16),
      children: [
        Center(
          child: CookieBadge(
            color: c.primary,
            size: 112,
            waves: 12,
            child: Icon(s.icon, size: 50, color: c.onPrimary),
          ),
        ),
        const SizedBox(height: 18),
        Text(s.title, textAlign: TextAlign.center, style: theme.textTheme.headlineLarge),
        const SizedBox(height: 18),
        GlassPanel(
          child: Column(
            children: [
              for (final (icon, text) in s.points)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 8),
                  child: Row(
                    crossAxisAlignment: CrossAxisAlignment.start,
                    children: [
                      Container(
                        width: 36,
                        height: 36,
                        decoration: BoxDecoration(
                          color: c.secondaryContainer,
                          borderRadius: BorderRadius.circular(12),
                        ),
                        child: Icon(icon, size: 20, color: c.onSecondaryContainer),
                      ),
                      const SizedBox(width: 14),
                      Expanded(
                        child: Padding(
                          padding: const EdgeInsets.only(top: 7),
                          child: Text(text, style: theme.textTheme.bodyLarge),
                        ),
                      ),
                    ],
                  ),
                ),
            ],
          ),
        ),
      ],
    );
  }
}
