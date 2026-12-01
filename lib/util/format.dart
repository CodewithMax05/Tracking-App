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
String formatTime(DateTime t) =>
    '${_two(t.hour)}:${_two(t.minute)}:${_two(t.second)}';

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
