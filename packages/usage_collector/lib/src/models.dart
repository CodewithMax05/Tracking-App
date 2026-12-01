/// Datenmodelle für die Nutzungsdaten, die vom Kotlin-Teil kommen.
library;

/// Event-Typen aus android.app.usage.UsageEvents.Event (nur die relevanten).
class UsageEventType {
  static const activityResumed = 1;
  static const activityPaused = 2;
  static const configurationChange = 5;
  static const userInteraction = 7;
  static const shortcutInvocation = 8;
  static const standbyBucketChanged = 11;
  static const screenInteractive = 15;
  static const screenNonInteractive = 16;
  static const keyguardShown = 17;
  static const keyguardHidden = 18;
  static const foregroundServiceStart = 19;
  static const foregroundServiceStop = 20;
  static const activityStopped = 23;
  static const deviceShutdown = 26;
  static const deviceStartup = 27;

  /// Eigene Typen (nicht von Android): Medienerkennung über
  /// MediaListenerService (M5).
  static const mediaPlaying = 1001;
  static const mediaStopped = 1002;

  /// Eigener Typ: Benachrichtigung einer App (nur gezählt, ohne Inhalt).
  static const notificationPosted = 1003;

  static const _names = {
    activityResumed: 'App geöffnet (RESUMED)',
    activityPaused: 'App verlassen (PAUSED)',
    configurationChange: 'Konfiguration geändert',
    userInteraction: 'Interaktion (System)',
    shortcutInvocation: 'Shortcut',
    standbyBucketChanged: 'Standby-Bucket geändert',
    screenInteractive: 'Bildschirm an',
    screenNonInteractive: 'Bildschirm aus',
    keyguardShown: 'Gesperrt',
    keyguardHidden: 'Entsperrt',
    foregroundServiceStart: 'Hintergrund-Dienst Start',
    foregroundServiceStop: 'Hintergrund-Dienst Stopp',
    activityStopped: 'App gestoppt (STOPPED)',
    deviceShutdown: 'Gerät aus',
    deviceStartup: 'Gerät an',
    mediaPlaying: 'Medien: spielt',
    mediaStopped: 'Medien: gestoppt',
    notificationPosted: 'Benachrichtigung',
  };

  static String name(int type) => _names[type] ?? 'Typ $type';
}

class UsageEvent {
  final String package;
  final String? className;
  final int type;
  final DateTime time;

  const UsageEvent({
    required this.package,
    required this.type,
    required this.time,
    this.className,
  });

  factory UsageEvent.fromMap(Map<dynamic, dynamic> m) => UsageEvent(
        package: m['package'] as String,
        className: m['className'] as String?,
        type: m['type'] as int,
        time: DateTime.fromMillisecondsSinceEpoch((m['timestamp'] as num).toInt()),
      );

  @override
  String toString() => '${time.toIso8601String()} $package ${UsageEventType.name(type)}';
}

/// Vom System aufsummierte Werte (zum Vergleich mit unserer Berechnung).
class AggregatedUsage {
  final String package;
  final Duration foreground;
  final Duration? visible;
  final Duration? foregroundService;

  const AggregatedUsage({
    required this.package,
    required this.foreground,
    this.visible,
    this.foregroundService,
  });

  static Duration? _ms(Object? v) =>
      v == null ? null : Duration(milliseconds: (v as num).toInt());

  factory AggregatedUsage.fromMap(Map<dynamic, dynamic> m) => AggregatedUsage(
        package: m['package'] as String,
        foreground: _ms(m['foregroundMs'])!,
        visible: _ms(m['visibleMs']),
        foregroundService: _ms(m['foregroundServiceMs']),
      );
}

class AppInfo {
  final String label;
  final int category;
  final bool isSystem;

  /// Standard-Startbildschirm (zählt nicht zur App-Zeit).
  final bool isLauncher;

  /// Rolle laut System ("browser", "audio", "communication", "image",
  /// "maps", "productivity", "tools", "game"), null = keine erkannt.
  final String? hint;

  const AppInfo({
    required this.label,
    this.category = -1,
    this.isSystem = false,
    this.isLauncher = false,
    this.hint,
  });

  factory AppInfo.fromMap(Map<dynamic, dynamic> m) => AppInfo(
        label: m['label'] as String,
        category: (m['category'] as num?)?.toInt() ?? -1,
        isSystem: m['isSystem'] as bool? ?? false,
        isLauncher: m['isLauncher'] as bool? ?? false,
        hint: m['hint'] as String?,
      );
}

/// Datenvolumen einer App in einem Netz (Bytes).
class NetworkUsage {
  final String package;

  /// "wifi" oder "mobile"
  final String network;
  final int fgRx, fgTx, bgRx, bgTx;

  const NetworkUsage({
    required this.package,
    required this.network,
    this.fgRx = 0,
    this.fgTx = 0,
    this.bgRx = 0,
    this.bgTx = 0,
  });

  factory NetworkUsage.fromMap(Map<dynamic, dynamic> m) => NetworkUsage(
        package: m['package'] as String,
        network: m['network'] as String,
        fgRx: (m['fgRx'] as num?)?.toInt() ?? 0,
        fgTx: (m['fgTx'] as num?)?.toInt() ?? 0,
        bgRx: (m['bgRx'] as num?)?.toInt() ?? 0,
        bgTx: (m['bgTx'] as num?)?.toInt() ?? 0,
      );

  int get total => fgRx + fgTx + bgRx + bgTx;
}
