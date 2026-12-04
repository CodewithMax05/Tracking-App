import 'package:usage_collector/usage_collector.dart';

/// Apps, die nie als Nutzung zählen: Einrichtungsassistenten (Samsung
/// "Einrichtungsassistent", Google Setup Wizard, Bereitstellung). Nach dem
/// Neu-Aufsetzen bleiben sie oft stundenlang "im Vordergrund", ohne dass
/// jemand das Handy nutzt (Feldtest 04.12.2026: 0–17 Uhr).
bool isIgnoredPackage(String pkg) {
  final p = pkg.toLowerCase();
  return p.contains('setupwizard') ||
      p == 'com.android.provision' ||
      p == 'com.android.managedprovisioning' ||
      p == 'com.google.android.apps.restore';
}

/// Art einer Sitzung.
enum SessionType {
  /// App im Vordergrund (sichtbar, Bildschirm an).
  active,

  /// App läuft im Hintergrund mit Foreground-Service (Musik, Navi, ...).
  foregroundService,

  /// App spielt Medien ab (Musik, Video, Podcast), erkannt über die
  /// Mediensitzung (M5). Kann gleichzeitig zu aktiv/Dienst laufen.
  media,
}

class Session {
  final String package;
  final DateTime start;
  final DateTime end;
  final SessionType type;

  const Session(this.package, this.start, this.end, this.type);

  Duration get duration => end.difference(start);

  Session copyWith({DateTime? start, DateTime? end}) =>
      Session(package, start ?? this.start, end ?? this.end, type);

  @override
  bool operator ==(Object other) =>
      other is Session &&
      other.package == package &&
      other.start == start &&
      other.end == end &&
      other.type == type;

  @override
  int get hashCode => Object.hash(package, start, end, type);

  @override
  String toString() => '$type $package ${start.toIso8601String()} - ${end.toIso8601String()}';
}

/// Ein Zeitraum ohne App-Bezug (z. B. Bildschirm an).
class TimeSpan {
  final DateTime start;
  final DateTime end;

  const TimeSpan(this.start, this.end);

  Duration get duration => end.difference(start);
}

/// Zusammenfassung pro App.
class AppUsageSummary {
  final String package;
  Duration active = Duration.zero;
  Duration foregroundService = Duration.zero;
  Duration media = Duration.zero;
  int launches = 0;
  int notifications = 0;

  /// Wie oft eine Wiedergabe (Musik/Video) gestartet wurde
  int mediaPlays = 0;

  /// Reaktionszeit: Zeit von einer Benachrichtigung bis zum Öffnen der App
  /// (Summe und Anzahl, siehe [reactionsOf])
  Duration reactionTime = Duration.zero;
  int reactions = 0;

  AppUsageSummary(this.package);
}

/// Längste Zeit zwischen Benachrichtigung und Öffnen, die noch als
/// "Reaktion" zählt. Wer erst Stunden später reinschaut, hat nicht reagiert.
const maxReaction = Duration(minutes: 60);

/// Ergebnis für einen Zeitraum.
class UsageReport {
  final List<Session> sessions;
  final Map<String, AppUsageSummary> apps;
  final Duration screenOn;
  final int unlocks;

  /// Aktive Zeit aller Apps zusammen, ohne Überlappungen (Split-Screen,
  /// Bild-im-Bild) doppelt zu zählen und ohne ausgeschlossene Pakete
  /// (z. B. Startbildschirm).
  final Duration appTime;

  /// Zeit, in der mindestens eine App im Hintergrund lief (Dienst). Laufen
  /// mehrere Apps gleichzeitig, zählt die Zeit nur einmal, höchstens 24 h.
  final Duration backgroundTime;

  const UsageReport({
    required this.sessions,
    required this.apps,
    required this.screenOn,
    required this.unlocks,
    required this.appTime,
    this.backgroundTime = Duration.zero,
  });
}

/// Rohes Ergebnis der Engine über den ganzen Event-Strom.
class EngineResult {
  final List<Session> sessions;
  final List<TimeSpan> screenOn;
  final List<DateTime> unlocks;

  /// Benachrichtigungen (App, Zeitpunkt)
  final List<(String, DateTime)> notifications;

  const EngineResult(this.sessions, this.screenOn, this.unlocks, [this.notifications = const []]);
}

/// Sitzungen derselben App mit kleinerer Lücke werden verbunden
/// (z. B. Wechsel zwischen zwei Activities derselben App).
const defaultMergeGap = Duration(seconds: 2);

/// Kürzere aktive Sitzungen sind meist nur Übergänge (App-Wechsel) und
/// werden verworfen.
const defaultMinActive = Duration(seconds: 1);

/// Kommt so lange gar kein Event, lief das Gerät nicht (ausgeschaltet ohne
/// "Gerät aus"-Event, Emulator-Snapshot, ...). Offene aktive Sitzungen und
/// "Bildschirm an" enden dann beim letzten Event vor der Lücke.
/// Annahme, auf echten Handys noch zu prüfen.
const defaultMaxSilence = Duration(hours: 6);

/// Wie [defaultMaxSilence], aber für Hintergrund-Dienste. Großzügiger, weil
/// z. B. Einschlafmusik nachts lange ohne andere Events laufen kann.
const defaultMaxServiceSilence = Duration(hours: 24);

/// Baut aus den Roh-Events Sitzungen.
///
/// [streamStart]/[streamEnd]: Zeitraum, den die Events abdecken. Offene
/// Sitzungen werden an diesen Rändern abgeschnitten.
EngineResult runEngine(
  List<UsageEvent> events,
  DateTime streamStart,
  DateTime streamEnd, {
  Duration mergeGap = defaultMergeGap,
  Duration minActive = defaultMinActive,
  Duration maxSilence = defaultMaxSilence,
  Duration maxServiceSilence = defaultMaxServiceSilence,
}) {
  // Stabil nach Zeit sortieren (Dart-Sortierung ist nicht stabil)
  final indexed = [for (var i = 0; i < events.length; i++) (i, events[i])];
  indexed.sort((a, b) {
    final t = a.$2.time.compareTo(b.$2.time);
    return t != 0 ? t : a.$1 - b.$1;
  });
  final ordered = _moveStartupsBeforeBootBurst([for (final x in indexed) x.$2]);

  final raw = <Session>[];
  final screenOn = <TimeSpan>[];
  final unlocks = <DateTime>[];
  final notifications = <(String, DateTime)>[];

  // Aktive Sitzungen: pro App die Menge der gerade sichtbaren Activities
  final openActivities = <String, Set<String>>{};
  final activeSince = <String, DateTime>{};
  // Foreground-Services: pro App+Service-Klasse
  final serviceSince = <String, DateTime>{};
  // Medienwiedergabe: pro App
  final mediaSince = <String, DateTime>{};
  // Welche Apps/Services hatten schon ein Event (für "war schon offen")
  final seenPackages = <String>{};
  final seenServices = <String>{};

  DateTime? screenOnSince;
  var screenSeen = false;
  DateTime? lastEventTime;

  // Zeiten mit sicher ausgeschaltetem Display (zwischen "Bildschirm aus" und
  // "Bildschirm an"). Aktive Sitzungen darin zählen nicht, z. B. Android Auto,
  // das auf dem Auto-Display läuft, während das Handy aus ist.
  final screenOff = <TimeSpan>[];
  DateTime? screenOffSince;

  // Custom Tabs: Öffnet eine App einen Link im Browser-Tab (z. B. Google-App
  // → Chrome-Tab), gehört die Zeit zur öffnenden App, wie bei Digital
  // Wellbeing. Schlüssel: Browser-Paket/Klasse → öffnende App.
  final tabOwner = <String, String>{};
  String? lastPausedPkg;
  DateTime? lastPausedAt;

  void closeActive(String pkg, DateTime t) {
    final since = activeSince.remove(pkg);
    openActivities.remove(pkg);
    if (since != null && t.isAfter(since)) {
      raw.add(Session(pkg, since, t, SessionType.active));
    }
  }

  void closeAllActive(DateTime t) {
    for (final p in activeSince.keys.toList()) {
      closeActive(p, t);
    }
  }

  void closeAllServices(DateTime t) {
    serviceSince.forEach((key, since) {
      if (t.isAfter(since)) {
        raw.add(Session(_pkgOf(key), since, t, SessionType.foregroundService));
      }
    });
    serviceSince.clear();
    mediaSince.forEach((pkg, since) {
      if (t.isAfter(since)) raw.add(Session(pkg, since, t, SessionType.media));
    });
    mediaSince.clear();
  }

  void closeScreen(DateTime t) {
    final since = screenOnSince;
    if (since != null && t.isAfter(since)) screenOn.add(TimeSpan(since, t));
    screenOnSince = null;
  }

  for (final e in ordered) {
    final cls = e.className ?? '';
    var pkg = e.package;
    if (_isCustomTab(cls)) {
      final key = '$pkg/$cls';
      if (e.type == UsageEventType.activityResumed) {
        final owner = lastPausedPkg;
        final pausedAt = lastPausedAt;
        final recent =
            pausedAt != null && e.time.difference(pausedAt) <= const Duration(seconds: 10);
        if (owner != null && owner != pkg && recent) tabOwner[key] = owner;
      }
      pkg = tabOwner[key] ?? pkg;
    }

    // Lange Funkstille: Gerät lief in der Zwischenzeit nicht
    final last = lastEventTime;
    if (last != null) {
      final silence = e.time.difference(last);
      if (silence > maxSilence) {
        closeAllActive(last);
        closeScreen(last);
      }
      if (silence > maxServiceSilence) closeAllServices(last);
    }

    switch (e.type) {
      case UsageEventType.activityResumed:
        final open = openActivities.putIfAbsent(pkg, () => <String>{});
        if (open.isEmpty) activeSince[pkg] = e.time;
        open.add(cls);
        seenPackages.add(pkg);

      case UsageEventType.activityPaused:
      case UsageEventType.activityStopped:
        if (e.type == UsageEventType.activityPaused) {
          lastPausedPkg = pkg;
          lastPausedAt = e.time;
        }
        final open = openActivities[pkg];
        if (open != null && open.remove(cls)) {
          if (open.isEmpty) closeActive(pkg, e.time);
        } else if (e.type == UsageEventType.activityPaused && !seenPackages.contains(pkg)) {
          // Erstes Event dieser App ist ein PAUSED: Sie war schon vor
          // Beginn des Event-Stroms geöffnet.
          if (e.time.isAfter(streamStart)) {
            raw.add(Session(pkg, streamStart, e.time, SessionType.active));
          }
        }
        seenPackages.add(pkg);

      case UsageEventType.foregroundServiceStart:
        serviceSince.putIfAbsent('$pkg/$cls', () => e.time);
        seenServices.add('$pkg/$cls');

      case UsageEventType.foregroundServiceStop:
        final key = '$pkg/$cls';
        final since = serviceSince.remove(key) ?? (seenServices.contains(key) ? null : streamStart);
        if (since != null && e.time.isAfter(since)) {
          raw.add(Session(pkg, since, e.time, SessionType.foregroundService));
        }
        seenServices.add(key);

      case UsageEventType.mediaPlaying:
        mediaSince.putIfAbsent(pkg, () => e.time);

      case UsageEventType.mediaStopped:
        final since = mediaSince.remove(pkg);
        if (since != null && e.time.isAfter(since)) {
          raw.add(Session(pkg, since, e.time, SessionType.media));
        }

      case UsageEventType.screenInteractive:
        screenOnSince ??= e.time;
        screenSeen = true;
        final off = screenOffSince;
        if (off != null && e.time.isAfter(off)) screenOff.add(TimeSpan(off, e.time));
        screenOffSince = null;

      case UsageEventType.screenNonInteractive:
        if (screenOnSince == null && !screenSeen) screenOnSince = streamStart;
        closeScreen(e.time);
        screenSeen = true;
        screenOffSince ??= e.time;
        // Sicherheitsnetz: Fehlt ein PAUSED, beendet "Bildschirm aus" alles
        closeAllActive(e.time);

      case UsageEventType.deviceShutdown:
        closeAllActive(e.time);
        closeAllServices(e.time);
        closeScreen(e.time);
        screenOffSince = null;

      case UsageEventType.deviceStartup:
        // Kam vorher kein "Gerät aus" (Absturz, Akku leer), wissen wir nur,
        // dass das Gerät spätestens beim letzten Event noch lief.
        final t = lastEventTime ?? e.time;
        closeAllActive(t);
        closeAllServices(t);
        closeScreen(t);
        openActivities.clear();
        final off = screenOffSince;
        if (off != null && t.isAfter(off)) screenOff.add(TimeSpan(off, t));
        screenOffSince = null;

      case UsageEventType.keyguardHidden:
        unlocks.add(e.time);

      case UsageEventType.notificationPosted:
        notifications.add((pkg, e.time));
    }
    lastEventTime = e.time;
  }

  // Noch offene Sitzungen am Ende des Stroms abschneiden
  closeAllActive(streamEnd);
  closeAllServices(streamEnd);
  closeScreen(streamEnd);
  final offEnd = screenOffSince;
  if (offEnd != null && streamEnd.isAfter(offEnd)) screenOff.add(TimeSpan(offEnd, streamEnd));

  final sessions = _merge([
    for (final s in raw)
      if (s.type == SessionType.active) ..._subtract(s, screenOff) else s,
  ], mergeGap).where((s) => s.type != SessionType.active || s.duration >= minActive).toList();

  return EngineResult(sessions, screenOn, unlocks, notifications);
}

/// Browser-Tabs, die eine andere App öffnet (Chrome, Firefox, Samsung,
/// Edge, Brave nutzen ähnliche Klassennamen).
bool _isCustomTab(String className) {
  final c = className.toLowerCase();
  return c.contains('customtab') || c.contains('externalappbrowser');
}

/// Schneidet die Zeiten [cuts] aus einer Sitzung heraus.
List<Session> _subtract(Session s, List<TimeSpan> cuts) {
  var parts = [s];
  for (final cut in cuts) {
    if (!cut.end.isAfter(s.start) || !cut.start.isBefore(s.end)) continue;
    parts = [
      for (final p in parts) ...[
        if (cut.start.isAfter(p.start) && cut.start.isBefore(p.end)) p.copyWith(end: cut.start),
        if (cut.end.isAfter(p.start) && cut.end.isBefore(p.end)) p.copyWith(start: cut.end),
        if (!cut.end.isAfter(p.start) || !cut.start.isBefore(p.end)) p,
      ],
    ];
  }
  return parts.where((p) => p.end.isAfter(p.start)).toList();
}

String _pkgOf(String serviceKey) => serviceKey.substring(0, serviceKey.indexOf('/'));

/// Beim Booten schreibt Android einige Events (Konfiguration, Bildschirm an,
/// Launcher geöffnet) schon kurz VOR dem Event "Gerät an". Damit die Engine
/// den Neustart erkennt, bevor sie diese Events verarbeitet, wird "Gerät an"
/// vor diesen Boot-Block verschoben.
///
/// Boot-Block = Events direkt vor "Gerät an" mit Lücken von höchstens
/// [maxGap], insgesamt höchstens [maxBurst] lang.
List<UsageEvent> _moveStartupsBeforeBootBurst(
  List<UsageEvent> events, {
  Duration maxGap = const Duration(seconds: 10),
  Duration maxBurst = const Duration(seconds: 60),
}) {
  final list = [...events];
  for (var k = 0; k < list.length; k++) {
    final startup = list[k];
    if (startup.type != UsageEventType.deviceStartup) continue;
    var j = k;
    while (j > 0 &&
        list[j - 1].type != UsageEventType.deviceStartup &&
        list[j - 1].type != UsageEventType.deviceShutdown &&
        list[j].time.difference(list[j - 1].time) <= maxGap &&
        startup.time.difference(list[j - 1].time) <= maxBurst) {
      j--;
    }
    if (j < k) {
      list.removeAt(k);
      list.insert(j, startup);
    }
  }
  return list;
}

/// Schneidet das Engine-Ergebnis auf [start, end) zu und fasst zusammen.
///
/// [excludeFromAppTime]: Pakete, die nicht in [UsageReport.appTime]
/// einfließen (z. B. der Startbildschirm). Sie erscheinen trotzdem in
/// [UsageReport.apps].
UsageReport summarize(
  EngineResult r,
  DateTime start,
  DateTime end, {
  Set<String> excludeFromAppTime = const {},
}) {
  final sessions = <Session>[];
  final apps = <String, AppUsageSummary>{};

  for (final s in r.sessions) {
    if (!s.end.isAfter(start) || !s.start.isBefore(end)) continue;
    final clipped = s.copyWith(
      start: s.start.isBefore(start) ? start : s.start,
      end: s.end.isAfter(end) ? end : s.end,
    );
    sessions.add(clipped);

    final a = apps.putIfAbsent(s.package, () => AppUsageSummary(s.package));
    if (s.type == SessionType.active) {
      a.active += clipped.duration;
      // Als "geöffnet" zählt nur, was in diesem Zeitraum begonnen hat
      if (!s.start.isBefore(start)) a.launches++;
    } else if (s.type == SessionType.media) {
      a.media += clipped.duration;
      if (!s.start.isBefore(start)) a.mediaPlays++;
    } else {
      a.foregroundService += clipped.duration;
    }
  }

  final notified = <String, List<DateTime>>{};
  for (final (pkg, t) in r.notifications) {
    if (t.isBefore(start) || !t.isBefore(end)) continue;
    apps.putIfAbsent(pkg, () => AppUsageSummary(pkg)).notifications++;
    notified.putIfAbsent(pkg, () => []).add(t);
  }
  for (final MapEntry(key: pkg, value: times) in notified.entries) {
    final opens = [
      for (final s in r.sessions)
        if (s.package == pkg && s.type == SessionType.active) TimeSpan(s.start, s.end),
    ];
    final (total, count) = reactionsOf(times, opens);
    apps[pkg]!
      ..reactionTime = total
      ..reactions = count;
  }

  var screenOn = Duration.zero;
  for (final span in r.screenOn) {
    final s = span.start.isBefore(start) ? start : span.start;
    final e = span.end.isAfter(end) ? end : span.end;
    if (e.isAfter(s)) screenOn += e.difference(s);
  }

  final unlocks = r.unlocks.where((t) => !t.isBefore(start) && t.isBefore(end)).length;

  final appTime = unionDuration(
    sessions
        .where((s) => s.type == SessionType.active && !excludeFromAppTime.contains(s.package))
        .map((s) => TimeSpan(s.start, s.end)),
  );

  final backgroundTime = unionDuration(
    sessions
        .where((s) => s.type == SessionType.foregroundService)
        .map((s) => TimeSpan(s.start, s.end)),
  );

  return UsageReport(
    sessions: sessions,
    apps: apps,
    screenOn: screenOn,
    unlocks: unlocks,
    appTime: appTime,
    backgroundTime: backgroundTime,
  );
}

/// Kurzform: Engine laufen lassen und auf [rangeStart, rangeEnd) zuschneiden.
///
/// [streamStart]: ab wann [events] vorliegen. Liegt er vor [rangeStart]
/// (Vorlauf), weiß die Engine, welche Apps um Mitternacht schon offen waren.
/// [streamEnd]: bis wann [events] reichen (Standard: [rangeEnd]).
UsageReport buildReport(
  List<UsageEvent> events,
  DateTime rangeStart,
  DateTime rangeEnd, {
  DateTime? streamStart,
  DateTime? streamEnd,
  Set<String> excludeFromAppTime = const {},
  Duration mergeGap = defaultMergeGap,
  Duration minActive = defaultMinActive,
}) {
  final r = runEngine(
    events,
    streamStart ?? rangeStart,
    streamEnd ?? rangeEnd,
    mergeGap: mergeGap,
    minActive: minActive,
  );
  return summarize(r, rangeStart, rangeEnd, excludeFromAppTime: excludeFromAppTime);
}

/// Gesamtdauer mehrerer Zeiträume, Überlappungen nur einmal gezählt.
Duration unionDuration(Iterable<TimeSpan> spans) {
  final list = spans.toList()..sort((a, b) => a.start.compareTo(b.start));
  var total = Duration.zero;
  DateTime? curStart, curEnd;
  for (final s in list) {
    if (curEnd != null && !s.start.isAfter(curEnd)) {
      if (s.end.isAfter(curEnd)) curEnd = s.end;
    } else {
      if (curStart != null) total += curEnd!.difference(curStart);
      curStart = s.start;
      curEnd = s.end;
    }
  }
  if (curStart != null) total += curEnd!.difference(curStart);
  return total;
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

/// Reaktionszeiten einer App: Für jedes Öffnen ([opens], aktive Sitzungen)
/// die Zeit seit der ersten Benachrichtigung davor, auf die noch nicht
/// reagiert wurde. Benachrichtigungen, während die App ohnehin offen war,
/// zählen nicht; Öffnen nach mehr als [maxReaction] auch nicht.
/// Ergebnis: (Summe, Anzahl).
(Duration, int) reactionsOf(List<DateTime> notifications, List<TimeSpan> opens) {
  final sorted = [...opens]..sort((a, b) => a.start.compareTo(b.start));
  final times = [...notifications]..sort();
  var total = Duration.zero;
  var count = 0;
  DateTime? usedOpen;
  for (final t in times) {
    // App war gerade offen: keine Reaktion nötig
    if (sorted.any((o) => !o.start.isAfter(t) && o.end.isAfter(t))) continue;
    final next = sorted.where((o) => !o.start.isBefore(t)).firstOrNull;
    if (next == null) continue;
    // Mehrere Nachrichten vor demselben Öffnen: nur die erste zählt
    if (next.start == usedOpen) continue;
    final d = next.start.difference(t);
    if (d > maxReaction) continue;
    usedOpen = next.start;
    total += d;
    count++;
  }
  return (total, count);
}
