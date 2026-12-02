import 'package:fl_chart/fl_chart.dart';
import 'package:material_ui/material_ui.dart';

import '../usage/session_builder.dart';
import '../util/format.dart';
import 'app_icon.dart';
import 'theme.dart';

/// Balkendiagramm für Nutzungszeiten (Stunden eines Tages oder Tage eines
/// Zeitraums). Antippen eines Balkens meldet den Index über [onSelect].
class UsageBarChart extends StatelessWidget {
  final List<Duration> values;

  /// Beschriftung unter dem Balken, null = keine.
  final String? Function(int index) labelOf;

  /// Hervorgehobener Balken (z. B. heute / gewählt).
  final int? highlight;

  /// Balken ohne Daten (werden nur als blasse Spur gezeigt).
  final Set<int> missing;

  final ValueChanged<int>? onSelect;
  final double height;

  /// Durchschnittslinie zeichnen.
  final Duration? average;

  const UsageBarChart({
    super.key,
    required this.values,
    required this.labelOf,
    this.highlight,
    this.missing = const {},
    this.onSelect,
    this.height = 180,
    this.average,
  }) : countMode = false;

  /// Variante für Anzahlen (z. B. Entsperrungen pro Tag).
  UsageBarChart.counts({
    super.key,
    required List<int> counts,
    required this.labelOf,
    this.highlight,
    this.missing = const {},
    this.onSelect,
    this.height = 180,
  }) : values = [for (final n in counts) Duration(minutes: n)],
       average = null,
       countMode = true;

  /// Werte sind Anzahlen statt Zeiten (intern als Minuten gespeichert).
  final bool countMode;

  /// Schöne Rasterschritte in Minuten.
  static double _step(double maxMinutes) {
    const steps = [1, 2, 5, 10, 15, 30, 60, 120, 180, 240, 360, 480, 720];
    for (final s in steps) {
      if (maxMinutes / s <= 3) return s.toDouble();
    }
    return 1440;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final minutes = [for (final v in values) v.inSeconds / 60];
    final maxV = minutes.fold<double>(0, (m, v) => v > m ? v : m);
    final step = _step(maxV == 0 ? 1 : maxV);
    final maxY = ((maxV / step).ceil().clamp(1, 1000)) * step;
    final barWidth = values.length > 20 ? (values.length > 26 ? 6.0 : 7.0) : 22.0;
    final small = theme.textTheme.labelSmall!.copyWith(color: c.onSurfaceVariant);

    return SizedBox(
      height: height,
      child: BarChart(
        BarChartData(
          maxY: maxY,
          alignment: BarChartAlignment.spaceBetween,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            drawVerticalLine: false,
            horizontalInterval: step,
            getDrawingHorizontalLine: (_) => FlLine(
              color: c.outlineVariant.withValues(alpha: 0.6),
              strokeWidth: 1,
              dashArray: [4, 4],
            ),
          ),
          extraLinesData: ExtraLinesData(
            horizontalLines: [
              if (average != null && average! > Duration.zero)
                HorizontalLine(
                  y: average!.inSeconds / 60,
                  color: c.tertiary,
                  strokeWidth: 2,
                  dashArray: [2, 4],
                  label: HorizontalLineLabel(
                    show: true,
                    alignment: Alignment.topLeft,
                    style: small.copyWith(color: c.tertiary, fontWeight: FontWeight.w700),
                    labelResolver: (_) => 'Ø',
                  ),
                ),
            ],
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            leftTitles: const AxisTitles(),
            rightTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 56,
                interval: step,
                getTitlesWidget: (v, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(
                    v == 0
                        ? ''
                        : (countMode
                              ? '${v.round()}'
                              : formatCompact(Duration(minutes: v.round()))),
                    maxLines: 1,
                    softWrap: false,
                    style: small,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                getTitlesWidget: (v, meta) {
                  final label = labelOf(v.toInt());
                  return SideTitleWidget(
                    meta: meta,
                    child: Text(
                      label ?? '',
                      style: v.toInt() == highlight
                          ? small.copyWith(color: c.primary, fontWeight: FontWeight.w800)
                          : small,
                    ),
                  );
                },
              ),
            ),
          ),
          barTouchData: BarTouchData(
            enabled: onSelect != null,
            handleBuiltInTouches: false,
            touchCallback: (event, response) {
              final spot = response?.spot;
              if (event is FlTapUpEvent && spot != null) {
                onSelect?.call(spot.touchedBarGroupIndex);
              }
            },
          ),
          barGroups: [
            for (var i = 0; i < values.length; i++)
              BarChartGroupData(
                x: i,
                barRods: [
                  BarChartRodData(
                    toY: minutes[i],
                    width: barWidth,
                    color: i == highlight ? c.primary : c.primary.withValues(alpha: 0.45),
                    borderRadius: BorderRadius.circular(barWidth / 2),
                    backDrawRodData: BackgroundBarChartRodData(
                      show: true,
                      toY: maxY,
                      color: missing.contains(i)
                          ? Colors.transparent
                          : c.surfaceContainerHighest.withValues(alpha: 0.5),
                    ),
                  ),
                ],
              ),
          ],
        ),
        duration: const Duration(milliseconds: 400),
        curve: Curves.easeOutBack,
      ),
    );
  }
}

/// Tages-Zeitstrahl: pro App eine Zeile mit den Sitzungen über 24 Stunden.
class SessionTimeline extends StatelessWidget {
  final DateTime day;
  final List<Session> sessions;
  final List<String> packages;
  final String Function(String) labelOf;
  final IconCache icons;

  const SessionTimeline({
    super.key,
    required this.day,
    required this.sessions,
    required this.packages,
    required this.labelOf,
    required this.icons,
  });

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final palette = chartPalette(c);
    final dayStart = day;
    final dayEnd = DateTime(day.year, day.month, day.day + 1);
    final len = dayEnd.difference(dayStart).inSeconds;
    double frac(DateTime t) => (t.difference(dayStart).inSeconds / len).clamp(0.0, 1.0);
    final small = theme.textTheme.labelSmall!.copyWith(color: c.onSurfaceVariant);

    return Column(
      children: [
        for (final pkg in packages)
          Padding(
            padding: const EdgeInsets.symmetric(vertical: 5),
            child: Row(
              children: [
                Tooltip(
                  message: labelOf(pkg),
                  child: AppIcon(cache: icons, package: pkg, label: labelOf(pkg), size: 28),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: SizedBox(
                    height: 20,
                    child: CustomPaint(
                      painter: _TimelinePainter(
                        spans: [
                          for (final s in sessions)
                            if (s.package == pkg) (frac(s.start), frac(s.end)),
                        ],
                        color: palette[packages.indexOf(pkg) % palette.length],
                        track: c.surfaceContainerHighest.withValues(alpha: 0.6),
                      ),
                    ),
                  ),
                ),
              ],
            ),
          ),
        Row(
          children: [
            const SizedBox(width: 38),
            Expanded(
              child: Row(
                mainAxisAlignment: MainAxisAlignment.spaceBetween,
                children: [
                  for (final h in ['0', '6', '12', '18', '24']) Text(h, style: small),
                ],
              ),
            ),
          ],
        ),
      ],
    );
  }
}

class _TimelinePainter extends CustomPainter {
  final List<(double, double)> spans;
  final Color color;
  final Color track;

  _TimelinePainter({required this.spans, required this.color, required this.track});

  /// Lücken bis zu so vielen Pixeln werden geschlossen: Sitzungen, die
  /// optisch aneinanderstoßen, erscheinen als ein durchgehender Balken.
  static const joinGap = 5.0;

  @override
  void paint(Canvas canvas, Size size) {
    final r = Radius.circular(size.height / 2);
    canvas.drawRRect(RRect.fromRectAndRadius(Offset.zero & size, r), Paint()..color = track);

    // Feine Hilfslinien bei 6, 12 und 18 Uhr
    final grid = Paint()
      ..color = color.withValues(alpha: 0.12)
      ..strokeWidth = 1;
    for (final f in const [0.25, 0.5, 0.75]) {
      canvas.drawLine(Offset(size.width * f, 3), Offset(size.width * f, size.height - 3), grid);
    }

    // In Pixel umrechnen, Mindestbreite, dann nahe Blöcke verbinden
    final blocks = <(double, double)>[];
    for (final (a, b) in [...spans]..sort((x, y) => x.$1.compareTo(y.$1))) {
      var left = a * size.width;
      var right = b * size.width;
      if (right - left < 4) {
        final mid = (left + right) / 2;
        left = mid - 2;
        right = mid + 2;
      }
      if (blocks.isNotEmpty && left - blocks.last.$2 <= joinGap) {
        final last = blocks.removeLast();
        blocks.add((last.$1, right > last.$2 ? right : last.$2));
      } else {
        blocks.add((left, right));
      }
    }

    for (final (left, right) in blocks) {
      final rect = Rect.fromLTRB(
        left.clamp(0, size.width),
        2,
        right.clamp(0, size.width),
        size.height - 2,
      );
      final paint = Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [Color.lerp(color, Colors.white, 0.25)!, color],
        ).createShader(rect);
      canvas.drawRRect(RRect.fromRectAndRadius(rect, Radius.circular(rect.height / 2)), paint);
    }
  }

  @override
  bool shouldRepaint(_TimelinePainter old) =>
      old.spans != spans || old.color != color || old.track != track;
}

/// Ring-Diagramm mit Legende (z. B. Kategorien).
class DonutWithLegend extends StatelessWidget {
  /// (Name, Icon, Wert, Farbe)
  final List<(String, IconData, Duration, Color)> entries;

  const DonutWithLegend({super.key, required this.entries});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final total = entries.fold(Duration.zero, (s, e) => s + e.$3);
    if (total == Duration.zero) return const SizedBox.shrink();
    return Row(
      children: [
        SizedBox.square(
          dimension: 132,
          child: PieChart(
            PieChartData(
              centerSpaceRadius: 34,
              sectionsSpace: 4,
              startDegreeOffset: -90,
              sections: [
                for (final e in entries)
                  PieChartSectionData(
                    value: e.$3.inSeconds.toDouble(),
                    color: e.$4,
                    radius: 30,
                    cornerRadius: 8,
                    showTitle: false,
                  ),
              ],
            ),
          ),
        ),
        const SizedBox(width: 20),
        Expanded(
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              for (final e in entries)
                Padding(
                  padding: const EdgeInsets.symmetric(vertical: 4),
                  child: Row(
                    children: [
                      Icon(e.$2, size: 18, color: e.$4),
                      const SizedBox(width: 8),
                      Expanded(
                        child: Text(
                          e.$1,
                          style: theme.textTheme.bodyMedium,
                          overflow: TextOverflow.ellipsis,
                        ),
                      ),
                      Text(
                        _percent(e.$3.inSeconds * 100 / total.inSeconds),
                        style: theme.textTheme.labelLarge,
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

String _percent(double p) => p > 0 && p < 1 ? '< 1 %' : '${p.round()} %';

/// Große Zahl mit kleiner Einheit, z. B. **2** h **14** min.
class BigDuration extends StatelessWidget {
  final Duration value;
  final TextStyle? style;
  final Color? color;

  const BigDuration(this.value, {super.key, this.style, this.color});

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final big = (style ?? theme.textTheme.displayMedium!).copyWith(color: color, height: 1);
    final unit = big.copyWith(
      fontSize: (big.fontSize ?? 40) * 0.42,
      fontWeight: FontWeight.w700,
      letterSpacing: 0,
    );
    final parts = durationParts(value);
    return Text.rich(
      TextSpan(
        children: [
          for (var i = 0; i < parts.length; i++) ...[
            TextSpan(text: '${parts[i].$1}', style: big),
            TextSpan(text: ' ${parts[i].$2}${i < parts.length - 1 ? '  ' : ''}', style: unit),
          ],
        ],
      ),
    );
  }
}

/// Kumulierter Tagesverlauf: Wie viel App-Zeit bis zu jeder Uhrzeit
/// zusammengekommen ist. Optional gestrichelt der Durchschnitt der Vortage
/// zum Vergleich.
class CumulativeDayChart extends StatelessWidget {
  /// App-Zeit pro Stunde (24 Werte).
  final List<Duration> hourly;

  /// Durchschnitt pro Stunde zum Vergleich (24 Werte) oder null.
  final List<Duration>? compare;

  /// Bis zu dieser Stunde (Kommazahl) zeichnen, z. B. 14.5 für heute 14:30.
  /// null = ganzer Tag.
  final double? until;
  final double height;

  const CumulativeDayChart({
    super.key,
    required this.hourly,
    this.compare,
    this.until,
    this.height = 190,
  });

  static List<FlSpot> _spots(List<Duration> hourly, double end) {
    final spots = <FlSpot>[const FlSpot(0, 0)];
    var sum = 0.0;
    for (var h = 0; h < 24; h++) {
      final minutes = hourly[h].inSeconds / 60;
      if (h + 1 > end) {
        // Laufende Stunde: Linie endet bei "jetzt"
        sum += minutes;
        spots.add(FlSpot(end, sum));
        break;
      }
      sum += minutes;
      spots.add(FlSpot(h + 1.0, sum));
    }
    return spots;
  }

  @override
  Widget build(BuildContext context) {
    final theme = Theme.of(context);
    final c = theme.colorScheme;
    final small = theme.textTheme.labelSmall!.copyWith(color: c.onSurfaceVariant);
    final end = (until ?? 24).clamp(0.0, 24.0);
    final main = _spots(hourly, end);
    final cmp = compare == null ? null : _spots(compare!, 24);
    final maxV = [
      ...main.map((s) => s.y),
      ...?cmp?.map((s) => s.y),
    ].fold<double>(1, (m, v) => v > m ? v : m);
    final step = UsageBarChart._step(maxV);
    final maxY = (maxV / step).ceil() * step;

    return SizedBox(
      height: height,
      child: LineChart(
        LineChartData(
          minX: 0,
          maxX: 24,
          minY: 0,
          maxY: maxY,
          borderData: FlBorderData(show: false),
          gridData: FlGridData(
            drawVerticalLine: true,
            verticalInterval: 6,
            horizontalInterval: step,
            getDrawingHorizontalLine: (_) => FlLine(
              color: c.outlineVariant.withValues(alpha: 0.6),
              strokeWidth: 1,
              dashArray: [4, 4],
            ),
            getDrawingVerticalLine: (_) =>
                FlLine(color: c.outlineVariant.withValues(alpha: 0.4), strokeWidth: 1),
          ),
          titlesData: FlTitlesData(
            topTitles: const AxisTitles(),
            leftTitles: const AxisTitles(),
            rightTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 56,
                interval: step,
                getTitlesWidget: (v, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text(
                    v == 0 ? '' : formatCompact(Duration(minutes: v.round())),
                    maxLines: 1,
                    softWrap: false,
                    style: small,
                  ),
                ),
              ),
            ),
            bottomTitles: AxisTitles(
              sideTitles: SideTitles(
                showTitles: true,
                reservedSize: 24,
                interval: 6,
                getTitlesWidget: (v, meta) => SideTitleWidget(
                  meta: meta,
                  child: Text('${v.round()}', style: small),
                ),
              ),
            ),
          ),
          lineTouchData: LineTouchData(
            touchTooltipData: LineTouchTooltipData(
              getTooltipColor: (_) => c.inverseSurface,
              getTooltipItems: (spots) => [
                for (final s in spots)
                  LineTooltipItem(
                    '${s.barIndex == 0 ? 'Bis' : 'Ø bis'} ${_clock(s.x)} Uhr\n'
                    '${formatCompact(Duration(minutes: s.y.round()))}',
                    TextStyle(
                      color: c.onInverseSurface,
                      fontWeight: s.barIndex == 0 ? FontWeight.w800 : FontWeight.w500,
                    ),
                  ),
              ],
            ),
          ),
          lineBarsData: [
            LineChartBarData(
              spots: main,
              isCurved: true,
              preventCurveOverShooting: true,
              color: c.primary,
              barWidth: 4,
              isStrokeCapRound: true,
              dotData: FlDotData(
                show: true,
                checkToShowDot: (s, _) => s == main.last,
                getDotPainter: (s, p, b, i) => FlDotCirclePainter(
                  radius: 6,
                  color: c.primary,
                  strokeWidth: 3,
                  strokeColor: c.surface,
                ),
              ),
              belowBarData: BarAreaData(
                show: true,
                gradient: LinearGradient(
                  begin: Alignment.topCenter,
                  end: Alignment.bottomCenter,
                  colors: [c.primary.withValues(alpha: 0.35), c.primary.withValues(alpha: 0.02)],
                ),
              ),
            ),
            if (cmp != null)
              LineChartBarData(
                spots: cmp,
                isCurved: true,
                preventCurveOverShooting: true,
                color: c.tertiary,
                barWidth: 2,
                dashArray: [4, 5],
                dotData: const FlDotData(show: false),
              ),
          ],
        ),
        duration: const Duration(milliseconds: 400),
      ),
    );
  }

  static String _clock(double x) {
    final h = x.floor();
    final m = ((x - h) * 60).round();
    return '$h:${m.toString().padLeft(2, '0')}';
  }
}
