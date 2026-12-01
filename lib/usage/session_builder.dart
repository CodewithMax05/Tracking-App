import 'package:usage_collector/usage_collector.dart';

/// Art einer Sitzung.
enum SessionType {
  /// App im Vordergrund (sichtbar, Bildschirm an).
  active,

  /// App läuft im Hintergrund mit Foreground-Service (Musik, Navi, ...).
  foregroundService,
}

class Session {
  final String package;
  final DateTime start;
  final DateTime end;
  final SessionType type;

  const Session(this.package, this.start, this.end, this.type);

  Duration get duration => end.difference(start);

  Session copyWith({DateTime? end}) => Session(package, start, end ?? this.end, type);

  @override
  String toString() => '$type $package ${start.toIso8601String()} - ${end.toIso8601String()}';
}

/// Zusammenfassung pro App.
class AppUsageSummary {
  final String package;
  Duration active = Duration.zero;
  Duration foregroundService = Duration.zero;
  int launches = 0;

  AppUsageSummary(this.package);
}

/// Ergebnis für einen Zeitraum.
class UsageReport {
  final List<Session> sessions;
  final Map<String, AppUsageSummary> apps;
  final Duration screenOn;
  final int unlocks;

  const UsageReport({
    required this.sessions,
    required this.apps,
    required this.screenOn,
    required this.unlocks,
  });

  Duration get totalActive =>
      apps.values.fold(Duration.zero, (sum, a) => sum + a.active);
}

/// Baut aus den Roh-Events Sitzungen.
///
/// [rangeStart]/[rangeEnd]: abgefragter Zeitraum. Offene Sitzungen werden an
/// den Rändern abgeschnitten.
/// [mergeGap]: Sitzungen derselben App mit kleinerer Lücke werden verbunden
/// (z. B. Wechsel zwischen zwei Activities derselben App).
UsageReport buildReport(
  List<UsageEvent> events,
  DateTime rangeStart,
  DateTime rangeEnd, {
  Duration mergeGap = const Duration(seconds: 2),
}) {
  final sorted = [...events]..sort((a, b) => a.time.compareTo(b.time));

  final raw = <Session>[];

  // Aktive Sitzungen: pro App die Menge der gerade sichtbaren Activities
  final openActivities = <String, Set<String>>{};
  final activeSince = <String, DateTime>{};
  // Foreground-Services: pro App+Service-Klasse
  final serviceSince = <String, DateTime>{};
  // Welche Apps/Services hatten schon ein Event (für "war schon offen")
  final seenPackages = <String>{};
  final seenServices = <String>{};

  DateTime? screenOnSince;
  var screenOn = Duration.zero;
  var screenSeen = false;
  var unlocks = 0;

  void closeActive(String pkg, DateTime t) {
    final since = activeSince.remove(pkg);
    openActivities.remove(pkg);
    if (since != null && t.isAfter(since)) {
      raw.add(Session(pkg, since, t, SessionType.active));
    }
  }

  for (final e in sorted) {
    final pkg = e.package;
    final cls = e.className ?? '';

    switch (e.type) {
      case UsageEventType.activityResumed:
        final open = openActivities.putIfAbsent(pkg, () => <String>{});
        if (open.isEmpty) activeSince[pkg] = e.time;
        open.add(cls);
        seenPackages.add(pkg);

      case UsageEventType.activityPaused:
      case UsageEventType.activityStopped:
        final open = openActivities[pkg];
        if (open != null && open.remove(cls)) {
          if (open.isEmpty) closeActive(pkg, e.time);
        } else if (e.type == UsageEventType.activityPaused &&
            !seenPackages.contains(pkg)) {
          // Erstes Event dieser App ist ein PAUSED: Sie war schon vor
          // Beginn des Zeitraums geöffnet.
          if (e.time.isAfter(rangeStart)) {
            raw.add(Session(pkg, rangeStart, e.time, SessionType.active));
          }
        }
        seenPackages.add(pkg);

      case UsageEventType.foregroundServiceStart:
        serviceSince.putIfAbsent('$pkg/$cls', () => e.time);
        seenServices.add('$pkg/$cls');

      case UsageEventType.foregroundServiceStop:
        final key = '$pkg/$cls';
        final since = serviceSince.remove(key) ??
            (seenServices.contains(key) ? null : rangeStart);
        if (since != null && e.time.isAfter(since)) {
          raw.add(Session(pkg, since, e.time, SessionType.foregroundService));
        }
        seenServices.add(key);

      case UsageEventType.screenInteractive:
        screenOnSince ??= e.time;
        screenSeen = true;

      case UsageEventType.screenNonInteractive:
        final since = screenOnSince ?? (screenSeen ? null : rangeStart);
        if (since != null) screenOn += e.time.difference(since);
        screenOnSince = null;
        screenSeen = true;
        // Sicherheitsnetz: Fehlt ein PAUSED, beendet "Bildschirm aus" alles
        for (final p in activeSince.keys.toList()) {
          closeActive(p, e.time);
        }

      case UsageEventType.deviceShutdown:
        for (final p in activeSince.keys.toList()) {
          closeActive(p, e.time);
        }
        serviceSince.clear();
        if (screenOnSince != null) screenOn += e.time.difference(screenOnSince);
        screenOnSince = null;

      case UsageEventType.keyguardHidden:
        unlocks++;
    }
  }

  // Noch offene Sitzungen am Ende des Zeitraums abschneiden
  for (final p in activeSince.keys.toList()) {
    closeActive(p, rangeEnd);
  }
  serviceSince.forEach((key, since) {
    final pkg = key.substring(0, key.indexOf('/'));
    if (rangeEnd.isAfter(since)) {
      raw.add(Session(pkg, since, rangeEnd, SessionType.foregroundService));
    }
  });
  if (screenOnSince != null) screenOn += rangeEnd.difference(screenOnSince);

  final sessions = _merge(raw, mergeGap);

  final apps = <String, AppUsageSummary>{};
  for (final s in sessions) {
    final a = apps.putIfAbsent(s.package, () => AppUsageSummary(s.package));
    if (s.type == SessionType.active) {
      a.active += s.duration;
      a.launches++;
    } else {
      a.foregroundService += s.duration;
    }
  }

  return UsageReport(
    sessions: sessions,
    apps: apps,
    screenOn: screenOn,
    unlocks: unlocks,
  );
}

/// Verbindet Sitzungen derselben App und Art, die sich überlappen oder nur
/// durch eine kleine Lücke getrennt sind.
List<Session> _merge(List<Session> sessions, Duration gap) {
  final groups = <String, List<Session>>{};
  for (final s in sessions) {
    groups.putIfAbsent('${s.package}|${s.type.name}', () => []).add(s);
  }
  final result = <Session>[];
  for (final list in groups.values) {
    list.sort((a, b) => a.start.compareTo(b.start));
    var current = list.first;
    for (final s in list.skip(1)) {
      if (!s.start.isAfter(current.end.add(gap))) {
        if (s.end.isAfter(current.end)) current = current.copyWith(end: s.end);
      } else {
        result.add(current);
        current = s;
      }
    }
    result.add(current);
  }
  result.sort((a, b) => a.start.compareTo(b.start));
  return result;
}
