import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

import '../app_state.dart';
import '../data/year_review_repository.dart';
import '../ui/app_icon.dart';
import '../ui/shapes.dart';
import '../usage/period.dart';
import '../usage/year_review.dart';
import '../util/categories.dart';
import '../util/format.dart';

const _weekdayNames = [
  'Montag',
  'Dienstag',
  'Mittwoch',
  'Donnerstag',
  'Freitag',
  'Samstag',
  'Sonntag',
];

/// Jahresrückblick im Story-Format: Vollbild-Folien, die automatisch
/// weiterlaufen. Tippen rechts = weiter, links = zurück, halten = Pause.
class YearReviewScreen extends StatefulWidget {
  final AppState state;
  final int year;

  const YearReviewScreen({super.key, required this.state, required this.year});

  @override
  State<YearReviewScreen> createState() => _YearReviewScreenState();
}

class _YearReviewScreenState extends State<YearReviewScreen> with TickerProviderStateMixin {
  static const slideDuration = Duration(seconds: 7);

  YearReview? _review;
  final _pages = PageController();
  late final _timer = AnimationController(vsync: this, duration: slideDuration)
    ..addStatusListener((s) {
      if (s == AnimationStatus.completed) _go(1);
    });
  // Dreht die Deko-Formen langsam
  late final _spin = AnimationController(vsync: this, duration: const Duration(seconds: 40))
    ..repeat();
  int _page = 0;
  int _count = 1;

  @override
  void initState() {
    super.initState();
    YearReviewRepository(widget.state.db).load(widget.year).then((r) {
      if (!mounted) return;
      widget.state.icons.ensure(r.topApps.take(5).map((a) => a.$1));
      // Fertiger Rückblick angesehen: Markierung "NEU" weg
      if (r.savedAt != null) widget.state.markReviewOpened(r.year);
      setState(() => _review = r);
      _timer.forward(from: 0);
    });
  }

  @override
  void dispose() {
    _timer.dispose();
    _spin.dispose();
    _pages.dispose();
    super.dispose();
  }

  void _go(int delta) {
    final next = _page + delta;
    if (next < 0) {
      _timer.forward(from: 0);
      return;
    }
    if (next >= _count) {
      _timer.stop();
      return; // letzte Folie bleibt stehen
    }
    _pages.animateToPage(
      next,
      duration: const Duration(milliseconds: 450),
      curve: Curves.easeOutCubic,
    );
  }

  @override
  Widget build(BuildContext context) {
    final r = _review;
    final c = Theme.of(context).colorScheme;
    if (r == null) {
      return Scaffold(
        backgroundColor: c.primary,
        body: Center(child: CircularProgressIndicator(color: c.onPrimary)),
      );
    }
    final slides = _slides(context, r);
    _count = slides.length;

    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light.copyWith(statusBarColor: Colors.transparent),
      child: Scaffold(
        backgroundColor: Colors.black,
        body: GestureDetector(
          onTapUp: (d) => _go(d.localPosition.dx < MediaQuery.sizeOf(context).width / 3 ? -1 : 1),
          onLongPressStart: (_) => _timer.stop(),
          onLongPressEnd: (_) => _timer.forward(),
          child: Stack(
            children: [
              PageView(
                controller: _pages,
                onPageChanged: (i) {
                  setState(() => _page = i);
                  _timer.forward(from: 0);
                  // Bis zum Ende angesehen: Belohnung "Zeitreisender"
                  if (i == slides.length - 1) widget.state.markReviewSeen();
                },
                children: [
                  for (final (i, s) in slides.indexed)
                    _SlideFrame(spin: _spin, index: i, active: i == _page, child: s),
                ],
              ),
              // Fortschritt oben (wie bei Stories)
              SafeArea(
                child: Padding(
                  padding: const EdgeInsets.fromLTRB(12, 8, 4, 0),
                  child: Row(
                    children: [
                      for (var i = 0; i < slides.length; i++)
                        Expanded(
                          child: Padding(
                            padding: const EdgeInsets.symmetric(horizontal: 2),
                            child: ClipRRect(
                              borderRadius: BorderRadius.circular(2),
                              child: AnimatedBuilder(
                                animation: _timer,
                                builder: (context, _) => LinearProgressIndicator(
                                  value: i < _page ? 1 : (i == _page ? _timer.value : 0),
                                  minHeight: 3,
                                  color: Colors.white,
                                  backgroundColor: Colors.white24,
                                ),
                              ),
                            ),
                          ),
                        ),
                      IconButton(
                        tooltip: 'Schließen',
                        onPressed: () => Navigator.of(context).pop(),
                        icon: const Icon(Icons.close_rounded, color: Colors.white),
                      ),
                    ],
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }

  List<Widget> _slides(BuildContext context, YearReview r) {
    final state = widget.state;
    String name(String pkg) => r.labels[pkg] ?? state.label(pkg);
    if (r.isEmpty) {
      return [
        _Slide(
          eyebrow: 'JAHRESRÜCKBLICK ${r.year}',
          title: 'Noch nichts da',
          body: 'Für ${r.year} gibt es noch keine Daten. Nutze dein Handy, wir zählen mit!',
          icon: Icons.hourglass_empty_rounded,
        ),
      ];
    }
    final partial = r.firstDay != null && r.firstDay!.isAfter(DateTime(r.year, 1, 7));
    final now = reviewClock();
    // Laufendes Jahr: live berechnet, wächst bis Silvester mit
    final live = r.savedAt == null && r.year == now.year;
    final top = r.topApps.firstOrNull;
    final cat = r.categories.firstOrNull;
    final catShare = cat == null || r.total == Duration.zero
        ? 0
        : (cat.$2.inSeconds * 100 / r.total.inSeconds).round();
    final type = r.type;
    String day(DateTime d) => '${d.day}. ${monthName(d)}';

    return [
      _Slide(
        eyebrow: 'JAHRESRÜCKBLICK',
        big: '${r.year}',
        title: 'Dein Jahr auf dem Bildschirm',
        body: [
          if (live) 'Stand: ${day(now)}. Bis Silvester kommt noch was dazu.',
          if (partial) 'Seit dem ${day(r.firstDay!)} zählen wir mit.',
          'Tippe rechts für weiter, links für zurück.',
        ].join(' '),
        icon: Icons.auto_awesome_rounded,
      ),
      _Slide(
        eyebrow: 'INSGESAMT',
        count: r.total.inMinutes / 60,
        countFormat: (v) =>
            v >= 10 ? v.round().toString() : v.toStringAsFixed(1).replaceAll('.', ','),
        unit: 'Stunden',
        title: r.comparison,
        body: 'Im Schnitt ${formatCompact(r.avgPerDay)} an ${r.daysWithData} Tagen mit Nutzung.',
        icon: Icons.hourglass_full_rounded,
      ),
      if (top != null)
        _Slide(
          eyebrow: 'DEINE NR. 1',
          hero: CookieBadge(
            color: Colors.white,
            size: 150,
            waves: 12,
            child: AppIcon(cache: state.icons, package: top.$1, label: name(top.$1), size: 88),
          ),
          title: name(top.$1),
          body:
              '${formatCompact(top.$2)} zusammen. '
              'Das sind ${(top.$2.inSeconds * 100 / r.total.inSeconds).round()} % deiner App-Zeit.',
        ),
      if (r.topApps.length >= 3)
        _Slide(
          eyebrow: 'DEINE TOP 5',
          title: 'Ohne diese Apps ging nichts',
          child: Column(
            children: [
              for (final (i, (pkg, d)) in r.topApps.take(5).indexed)
                _RankRow(
                  rank: i + 1,
                  state: state,
                  package: pkg,
                  label: name(pkg),
                  value: formatCompact(d),
                  delay: i,
                ),
            ],
          ),
        ),
      if (cat != null)
        _Slide(
          eyebrow: 'LIEBLINGSKATEGORIE',
          hero: CookieBadge(
            color: Colors.white,
            size: 150,
            waves: 9,
            child: Icon(categoryIcon(cat.$1), size: 72, color: Colors.black87),
          ),
          title: categoryName(cat.$1),
          body: '$catShare % deiner Zeit. Dafür schlägt dein Herz.',
        ),
      if (r.bestDay != null)
        _Slide(
          eyebrow: 'DEIN REKORDTAG',
          big: day(r.bestDay!.$1),
          title: '${formatCompact(r.bestDay!.$2)} an einem Tag',
          body: 'An diesem ${_weekdayNames[r.bestDay!.$1.weekday - 1]} hast du alles gegeben.',
          icon: Icons.bolt_rounded,
        ),
      _Slide(
        eyebrow: 'DEIN RHYTHMUS',
        title: 'Wann du am meisten am Handy bist',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            _Fact(
              icon: Icons.calendar_month_rounded,
              value: monthName(DateTime(r.year, r.bestMonth + 1)),
              label: 'stärkster Monat',
            ),
            _Fact(
              icon: Icons.today_rounded,
              value: _weekdayNames[r.bestWeekday],
              label: 'stärkster Wochentag',
            ),
            _Fact(
              icon: Icons.schedule_rounded,
              value: '${r.peakHour}–${r.peakHour + 1} Uhr',
              label: 'aktivste Stunde',
            ),
          ],
        ),
      ),
      _Slide(
        eyebrow: 'DEIN TYP',
        hero: CookieBadge(
          color: Colors.white,
          size: 150,
          waves: 12,
          child: Icon(type.icon, size: 72, color: Colors.black87),
        ),
        title: type.name,
        body: type.text,
      ),
      if (r.notifications > 0 || r.launches > 0)
        _Slide(
          eyebrow: 'IMMER IN KONTAKT',
          count: r.notifications.toDouble(),
          countFormat: (v) => v.round().toString(),
          unit: 'Benachrichtigungen',
          title: r.topNotifier == null
              ? 'Dein Handy hatte dir einiges zu sagen.'
              : 'Am meisten von ${name(r.topNotifier!.$1)} (${r.topNotifier!.$2}).',
          body: r.mostOpened == null
              ? null
              : '${r.launches}× Apps geöffnet, am häufigsten ${name(r.mostOpened!.$1)} (${r.mostOpened!.$2}×).',
          icon: Icons.forum_rounded,
        ),
      _Slide(
        eyebrow: 'NOCH MEHR ZAHLEN',
        title: 'Was sonst noch so los war',
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (r.longestSession != null)
              _Fact(
                icon: Icons.directions_run_rounded,
                value: formatCompact(r.longestSession!.$2),
                label: 'am Stück in ${name(r.longestSession!.$1)}',
              ),
            _Fact(icon: Icons.lock_open_rounded, value: '${r.unlocks}', label: 'Mal entsperrt'),
            _Fact(icon: Icons.apps_rounded, value: '${r.distinctApps}', label: 'verschiedene Apps'),
            if (r.bytes > 0)
              _Fact(
                icon: Icons.cloud_download_rounded,
                value: formatBytes(r.bytes),
                label: 'Daten',
              ),
            if (r.media > Duration.zero)
              _Fact(
                icon: Icons.headphones_rounded,
                value: formatCompact(r.media),
                label: 'Medien abgespielt',
              ),
          ],
        ),
      ),
      _Slide(
        eyebrow: 'ERFOLGE',
        hero: CookieBadge(
          color: Colors.white,
          size: 150,
          waves: 12,
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              const Text(
                'LEVEL',
                style: TextStyle(
                  color: Colors.black87,
                  fontWeight: FontWeight.w800,
                  letterSpacing: 1.5,
                ),
              ),
              Text(
                '${r.level}',
                style: const TextStyle(
                  color: Colors.black87,
                  fontSize: 56,
                  fontWeight: FontWeight.w800,
                  height: 1,
                ),
              ),
            ],
          ),
        ),
        title: '${r.achievementTiers} Erfolgsstufen freigeschaltet',
        body: 'Mal sehen, wie weit du nächstes Jahr kommst.',
      ),
      _Slide(
        eyebrow: 'DAS WAR ${r.year}',
        title: 'Danke fürs Mitzählen!',
        child: _Summary(review: r, state: state),
      ),
    ];
  }
}

/// Farbiger Hintergrund mit langsam drehenden Expressive-Formen.
class _SlideFrame extends StatelessWidget {
  final Animation<double> spin;
  final int index;
  final bool active;
  final Widget child;

  const _SlideFrame({
    required this.spin,
    required this.index,
    required this.active,
    required this.child,
  });

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).colorScheme;
    final palettes = [
      (c.primary, c.tertiary),
      (c.tertiary, c.primary),
      (const Color(0xFF6A3FD0), c.primary),
      (const Color(0xFFD9577B), const Color(0xFF7B3FA0)),
      (const Color(0xFF2E8B74), c.primary),
      (const Color(0xFFE8833A), const Color(0xFFD9577B)),
    ];
    final (a, b) = palettes[index % palettes.length];
    return DecoratedBox(
      decoration: BoxDecoration(
        gradient: LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: [a, b],
        ),
      ),
      child: Stack(
        children: [
          AnimatedBuilder(
            animation: spin,
            builder: (context, _) => Stack(
              children: [
                Positioned(
                  right: -80,
                  top: 60,
                  child: Transform.rotate(
                    angle: spin.value * 2 * math.pi,
                    child: Opacity(
                      opacity: 0.14,
                      child: CookieBadge(
                        color: Colors.white,
                        size: 260,
                        waves: 9,
                        child: const SizedBox(),
                      ),
                    ),
                  ),
                ),
                Positioned(
                  left: -60,
                  bottom: 40,
                  child: Transform.rotate(
                    angle: -spin.value * 2 * math.pi,
                    child: Opacity(
                      opacity: 0.10,
                      child: CookieBadge(
                        color: Colors.white,
                        size: 200,
                        waves: 6,
                        child: const SizedBox(),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
          SafeArea(
            child: Padding(
              padding: const EdgeInsets.fromLTRB(28, 48, 28, 28),
              // Inhalt erscheint mit Feder-Effekt, sobald die Folie aktiv ist
              child: AnimatedScale(
                scale: active ? 1 : 0.92,
                duration: const Duration(milliseconds: 500),
                curve: Curves.easeOutBack,
                child: AnimatedOpacity(
                  opacity: active ? 1 : 0,
                  duration: const Duration(milliseconds: 350),
                  child: child,
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Eine Folie: Überschrift, große Zahl/Grafik, Titel, Text.
class _Slide extends StatelessWidget {
  final String eyebrow;
  final String? big;
  final double? count;
  final String Function(double)? countFormat;
  final String? unit;
  final String? title;
  final String? body;
  final IconData? icon;
  final Widget? hero;
  final Widget? child;

  const _Slide({
    required this.eyebrow,
    this.big,
    this.count,
    this.countFormat,
    this.unit,
    this.title,
    this.body,
    this.icon,
    this.hero,
    this.child,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    const white = Colors.white;
    return LayoutBuilder(
      builder: (context, box) {
        final wide = box.maxWidth > box.maxHeight;
        final visual =
            hero ??
            (icon == null
                ? null
                : CookieBadge(
                    color: Colors.white24,
                    size: 84,
                    child: Icon(icon, size: 40, color: white),
                  ));
        final text = Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              eyebrow,
              style: t.labelLarge!.copyWith(
                color: white,
                letterSpacing: 2,
                fontWeight: FontWeight.w800,
              ),
            ),
            const SizedBox(height: 12),
            if (big != null)
              FittedBox(
                fit: BoxFit.scaleDown,
                alignment: Alignment.centerLeft,
                child: Text(
                  big!,
                  style: t.displayLarge!.copyWith(color: white, fontSize: 72, height: 1),
                ),
              ),
            if (count != null)
              TweenAnimationBuilder<double>(
                tween: Tween(begin: 0, end: count!),
                duration: const Duration(milliseconds: 1400),
                curve: Curves.easeOutCubic,
                builder: (context, v, _) => FittedBox(
                  fit: BoxFit.scaleDown,
                  alignment: Alignment.centerLeft,
                  child: Text(
                    countFormat?.call(v) ?? v.round().toString(),
                    style: t.displayLarge!.copyWith(color: white, fontSize: 88, height: 1),
                  ),
                ),
              ),
            if (unit != null)
              Text(unit!, style: t.headlineMedium!.copyWith(color: white.withValues(alpha: 0.9))),
            if (title != null) ...[
              const SizedBox(height: 16),
              Text(
                title!,
                style: t.headlineSmall!.copyWith(color: white, fontWeight: FontWeight.w800),
              ),
            ],
            if (body != null) ...[
              const SizedBox(height: 8),
              Text(
                body!,
                style: t.titleMedium!.copyWith(
                  color: white.withValues(alpha: 0.9),
                  fontWeight: FontWeight.w500,
                ),
              ),
            ],
            if (child != null) ...[const SizedBox(height: 20), child!],
          ],
        );
        if (wide) {
          return Row(
            children: [
              if (visual != null) ...[visual, const SizedBox(width: 32)],
              Expanded(child: SingleChildScrollView(child: text)),
            ],
          );
        }
        return Column(
          mainAxisAlignment: MainAxisAlignment.center,
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            if (visual != null) ...[visual, const SizedBox(height: 28)],
            Flexible(child: SingleChildScrollView(child: text)),
          ],
        );
      },
    );
  }
}

class _RankRow extends StatelessWidget {
  final int rank;
  final AppState state;
  final String package;
  final String label;
  final String value;
  final int delay;

  const _RankRow({
    required this.rank,
    required this.state,
    required this.package,
    required this.label,
    required this.value,
    required this.delay,
  });

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    // Zeilen erscheinen nacheinander
    return TweenAnimationBuilder<double>(
      tween: Tween(begin: 0, end: 1),
      duration: Duration(milliseconds: 500 + delay * 180),
      curve: Curves.easeOutBack,
      builder: (context, v, child) => Opacity(
        opacity: v.clamp(0.0, 1.0),
        child: Transform.translate(offset: Offset(40 * (1 - v), 0), child: child),
      ),
      child: Padding(
        padding: const EdgeInsets.symmetric(vertical: 6),
        child: Row(
          children: [
            SizedBox(
              width: 36,
              child: Text('$rank', style: t.headlineMedium!.copyWith(color: Colors.white)),
            ),
            AppIcon(cache: state.icons, package: package, label: label, size: 40),
            const SizedBox(width: 12),
            Expanded(
              child: Text(
                label,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: t.titleMedium!.copyWith(color: Colors.white, fontWeight: FontWeight.w700),
              ),
            ),
            Text(value, style: t.titleMedium!.copyWith(color: Colors.white)),
          ],
        ),
      ),
    );
  }
}

class _Fact extends StatelessWidget {
  final IconData icon;
  final String value;
  final String label;

  const _Fact({required this.icon, required this.value, required this.label});

  @override
  Widget build(BuildContext context) {
    final t = Theme.of(context).textTheme;
    return Padding(
      padding: const EdgeInsets.symmetric(vertical: 8),
      child: Row(
        children: [
          CookieBadge(
            color: Colors.white24,
            size: 48,
            child: Icon(icon, color: Colors.white),
          ),
          const SizedBox(width: 14),
          Expanded(
            child: Column(
              crossAxisAlignment: CrossAxisAlignment.start,
              children: [
                Text(
                  value,
                  style: t.headlineSmall!.copyWith(
                    color: Colors.white,
                    fontWeight: FontWeight.w800,
                  ),
                ),
                Text(
                  label,
                  style: t.bodyMedium!.copyWith(color: Colors.white.withValues(alpha: 0.85)),
                ),
              ],
            ),
          ),
        ],
      ),
    );
  }
}

/// Letzte Folie: alles auf einen Blick (gut für einen Screenshot).
class _Summary extends StatelessWidget {
  final YearReview review;
  final AppState state;

  const _Summary({required this.review, required this.state});

  @override
  Widget build(BuildContext context) {
    final r = review;
    final t = Theme.of(context).textTheme;
    Widget cell(String value, String label) => Container(
      padding: const EdgeInsets.all(14),
      decoration: BoxDecoration(
        color: Colors.white.withValues(alpha: 0.16),
        borderRadius: BorderRadius.circular(20),
      ),
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          FittedBox(
            fit: BoxFit.scaleDown,
            alignment: Alignment.centerLeft,
            child: Text(
              value,
              style: t.titleLarge!.copyWith(color: Colors.white, fontWeight: FontWeight.w800),
            ),
          ),
          Text(label, style: t.labelMedium!.copyWith(color: Colors.white.withValues(alpha: 0.85))),
        ],
      ),
    );
    final cells = [
      cell(formatCompact(r.total), 'App-Zeit'),
      cell(
        r.topApps.isEmpty ? '–' : r.labels[r.topApps.first.$1] ?? state.label(r.topApps.first.$1),
        'Nr. 1',
      ),
      cell(r.categories.isEmpty ? '–' : categoryName(r.categories.first.$1), 'Kategorie'),
      cell(r.type.name, 'Typ'),
      cell('${r.notifications}', 'Benachrichtigungen'),
      cell('Level ${r.level}', 'Erfolge'),
    ];
    return LayoutBuilder(
      builder: (context, box) {
        final w = (box.maxWidth - 10) / 2;
        return Wrap(
          spacing: 10,
          runSpacing: 10,
          children: [for (final c in cells) SizedBox(width: w, child: c)],
        );
      },
    );
  }
}

/// Uhr für die Freischaltung des Rückblicks (in Tests ersetzbar).
DateTime Function() reviewClock = DateTime.now;

/// Rückblick, der in der Übersicht ganz oben steht: im Dezember der des
/// laufenden Jahres (live). Nur wenn es für das Jahr Daten gibt
/// ([dayTotals]: App-Zeit pro dayKey). Nach Silvester markiert stattdessen
/// ein Punkt den fertigen Rückblick im alten Jahr (`AppState.newReviewYear`).
int? featuredReviewYear(DateTime now, Map<int, Duration> dayTotals) {
  if (now.month != 12) return null;
  final hasData = dayTotals.entries.any(
    (e) => e.key ~/ 10000 == now.year && e.value > Duration.zero,
  );
  return hasData ? now.year : null;
}

/// Karte in der Jahresansicht. Vor dem 1.12. ein Vorgeschmack mit
/// Countdown, im Dezember live ("Stand heute"), für vergangene Jahre der
/// dauerhaft gespeicherte Rückblick.
class YearReviewTeaser extends StatelessWidget {
  final AppState state;
  final int year;

  /// Ganz oben in der Übersicht: mit Glanz, damit man sie nicht übersieht
  final bool featured;

  const YearReviewTeaser({
    super.key,
    required this.state,
    required this.year,
    this.featured = false,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final now = reviewClock();
    final from = reviewAvailableFrom(year);
    final available = !now.isBefore(from);
    final finished = now.year > year;
    // Nach Silvester fertig geworden und noch nicht angesehen
    final isNew = state.newReviewYear == year;
    final daysLeft = DateTime(
      from.year,
      from.month,
      from.day,
    ).difference(DateTime(now.year, now.month, now.day)).inDays;
    final fg = available ? c.onPrimary : c.onSurfaceVariant;

    final card = ClipRRect(
      borderRadius: BorderRadius.circular(32),
      child: Material(
        child: Ink(
          decoration: BoxDecoration(
            gradient: available
                ? LinearGradient(colors: [c.primary, c.tertiary])
                : LinearGradient(colors: [c.surfaceContainerHigh, c.surfaceContainerHighest]),
          ),
          child: InkWell(
            onTap: available
                ? () => Navigator.of(context).push(
                    MaterialPageRoute(
                      fullscreenDialog: true,
                      builder: (_) => YearReviewScreen(state: state, year: year),
                    ),
                  )
                : null,
            child: Padding(
              padding: const EdgeInsets.all(20),
              child: Row(
                children: [
                  CookieBadge(
                    color: available ? c.onPrimary : c.surfaceContainerLowest,
                    size: 64,
                    waves: 12,
                    child: Icon(
                      available ? Icons.auto_awesome_rounded : Icons.lock_clock_rounded,
                      color: available ? c.primary : c.onSurfaceVariant,
                      size: 30,
                    ),
                  ),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Row(
                          children: [
                            Flexible(
                              child: Text(
                                'Jahresrückblick $year',
                                style: theme.textTheme.titleLarge!.copyWith(
                                  color: available ? fg : c.onSurface,
                                ),
                              ),
                            ),
                            if (isNew) ...[
                              const SizedBox(width: 8),
                              Container(
                                padding: const EdgeInsets.symmetric(horizontal: 8, vertical: 2),
                                decoration: BoxDecoration(
                                  color: const Color(0xFFF2C14E),
                                  borderRadius: BorderRadius.circular(8),
                                ),
                                child: Text(
                                  'NEU',
                                  style: theme.textTheme.labelSmall!.copyWith(
                                    color: Colors.black87,
                                    fontWeight: FontWeight.w900,
                                  ),
                                ),
                              ),
                            ],
                          ],
                        ),
                        Text(
                          !available
                              ? 'Ab 1. Dezember verfügbar, noch $daysLeft ${daysLeft == 1 ? 'Tag' : 'Tage'}'
                              : isNew
                              ? 'Jetzt komplett mit dem ganzen Dezember.'
                              : finished
                              ? 'Top-Apps, Rekorde, Nutzungstyp. Dauerhaft gespeichert.'
                              : 'Stand heute. Wächst bis Silvester mit.',
                          style: theme.textTheme.bodyMedium!.copyWith(color: fg),
                        ),
                      ],
                    ),
                  ),
                  if (available) Icon(Icons.play_circle_fill_rounded, color: c.onPrimary, size: 40),
                ],
              ),
            ),
          ),
        ),
      ),
    );
    return featured && available ? _Shine(child: card) : card;
  }
}

/// Glanzstreifen, der alle paar Sekunden über die Karte wandert.
class _Shine extends StatefulWidget {
  final Widget child;

  const _Shine({required this.child});

  @override
  State<_Shine> createState() => _ShineState();
}

class _ShineState extends State<_Shine> with SingleTickerProviderStateMixin {
  late final _anim = AnimationController(vsync: this, duration: const Duration(milliseconds: 3600))
    ..repeat();

  @override
  void dispose() {
    _anim.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) => Stack(
    children: [
      widget.child,
      Positioned.fill(
        child: IgnorePointer(
          child: ClipRRect(
            borderRadius: BorderRadius.circular(32),
            child: AnimatedBuilder(
              animation: _anim,
              builder: (context, _) {
                // Streifen im ersten Drittel der Runde, danach Pause
                final p = -0.3 + 1.6 * (_anim.value * 3).clamp(0.0, 1.0);
                if (p < -0.15 || p > 1.15) return const SizedBox.shrink();
                return DecoratedBox(
                  decoration: BoxDecoration(
                    gradient: LinearGradient(
                      begin: Alignment.topLeft,
                      end: Alignment.bottomRight,
                      colors: [
                        Colors.white.withValues(alpha: 0),
                        Colors.white.withValues(alpha: 0.32),
                        Colors.white.withValues(alpha: 0),
                      ],
                      stops: [
                        (p - 0.14).clamp(0.0, 1.0),
                        p.clamp(0.0, 1.0),
                        (p + 0.14).clamp(0.0, 1.0),
                      ],
                    ),
                  ),
                );
              },
            ),
          ),
        ),
      ),
    ],
  );
}
