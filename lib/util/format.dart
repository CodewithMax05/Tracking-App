String _two(int n) => n.toString().padLeft(2, '0');

/// 1 h 05 min / 3 min 20 s / 12 s
String formatDuration(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes % 60;
  final s = d.inSeconds % 60;
  if (h > 0) return '$h h ${_two(m)} min';
  if (m > 0) return '$m min ${_two(s)} s';
  return '$s s';
}

/// 14:03:59
String formatTime(DateTime t) => '${_two(t.hour)}:${_two(t.minute)}:${_two(t.second)}';

/// Heute / Gestern / 28.11.2026
String formatDay(DateTime day) {
  final today = DateTime.now();
  final d0 = DateTime(today.year, today.month, today.day);
  final diff = d0.difference(DateTime(day.year, day.month, day.day)).inDays;
  if (diff == 0) return 'Heute';
  if (diff == 1) return 'Gestern';
  return formatDate(day);
}

/// 28.11.2026
String formatDate(DateTime d) => '${_two(d.day)}.${_two(d.month)}.${d.year}';

/// Kurz und rund für Übersichten: 2 h 14 min / 2 h / 14 min / 40 s.
String formatCompact(Duration d) => durationParts(d).map((p) => '${p.$1} ${p.$2}').join(' ');

/// Zahl und Einheit getrennt, z. B. [(2, 'h'), (14, 'min')], damit die Zahl
/// groß und die Einheit klein dargestellt werden kann.
List<(int, String)> durationParts(Duration d) {
  final h = d.inHours;
  final m = d.inMinutes % 60;
  if (h > 0) return [(h, 'h'), if (m > 0) (m, 'min')];
  if (m > 0) return [(m, 'min')];
  return [(d.inSeconds, 's')];
}

/// +12 % / −8 %
/// Ab dem Dreifachen als Faktor: ×4,2
String formatChange(double change) {
  if (change >= 2) return '×${(change + 1).toStringAsFixed(1).replaceAll('.', ',')}';
  final pct = (change * 100).round();
  return pct > 0 ? '+$pct %' : (pct < 0 ? '−${-pct} %' : '±0 %');
}

/// 512 KB / 1,2 MB / 3,4 GB (1000er-Schritte wie in den Android-Einstellungen)
String formatBytes(int bytes) {
  if (bytes < 1000) return '$bytes B';
  const units = ['KB', 'MB', 'GB', 'TB'];
  var v = bytes / 1000;
  var i = 0;
  while (v >= 1000 && i < units.length - 1) {
    v /= 1000;
    i++;
  }
  final text = v >= 100 ? v.toStringAsFixed(0) : v.toStringAsFixed(1);
  return '${text.replaceAll('.', ',')} ${units[i]}';
}
