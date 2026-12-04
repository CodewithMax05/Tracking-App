/// Liest Android-Nutzungsdaten (UsageStatsManager) über einen MethodChannel.
///
/// Der Kotlin-Teil liegt in android/src/main/kotlin/.../UsageCollector*.kt.
library;

import 'package:flutter/services.dart';

import 'src/models.dart';

export 'src/models.dart';

class UsageCollector {
  static const _channel = MethodChannel('com.codewithmax.usage_collector');

  const UsageCollector();

  Future<bool> hasPermission() async => await _channel.invokeMethod<bool>('hasPermission') ?? false;

  /// Öffnet die Einstellung "Nutzungszugriff" (wenn möglich direkt bei
  /// dieser App). [hint] erscheint kurz als Hinweis über den Einstellungen.
  Future<void> openPermissionSettings({String? hint}) =>
      _channel.invokeMethod('openPermissionSettings', {'hint': hint});

  /// Roh-Events im Zeitraum [start, end).
  Future<List<UsageEvent>> queryEvents(DateTime start, DateTime end) async {
    final raw = await _channel.invokeListMethod<Map<dynamic, dynamic>>('queryEvents', {
      'start': start.millisecondsSinceEpoch,
      'end': end.millisecondsSinceEpoch,
    });
    return (raw ?? []).map(UsageEvent.fromMap).toList();
  }

  /// Vom System berechnete Tageswerte (nur zum Vergleich).
  Future<List<AggregatedUsage>> queryAggregated(DateTime start, DateTime end) async {
    final raw = await _channel.invokeListMethod<Map<dynamic, dynamic>>('queryAggregated', {
      'start': start.millisecondsSinceEpoch,
      'end': end.millisecondsSinceEpoch,
    });
    return (raw ?? []).map(AggregatedUsage.fromMap).toList();
  }

  /// Anzeigename, Kategorie und System-Flag für Pakete.
  Future<Map<String, AppInfo>> appInfo(Iterable<String> packages) async {
    final raw = await _channel.invokeMapMethod<String, Map<dynamic, dynamic>>('appInfo', {
      'packages': packages.toList(),
    });
    return (raw ?? {}).map((k, v) => MapEntry(k, AppInfo.fromMap(v)));
  }

  /// App-Icons als PNG-Bytes ([size] = Kantenlänge in Pixeln).
  Future<Map<String, Uint8List>> appIcons(Iterable<String> packages, {int size = 96}) async {
    final raw = await _channel.invokeMapMethod<String, Uint8List>('appIcons', {
      'packages': packages.toList(),
      'size': size,
    });
    return raw ?? {};
  }

  /// Schlüssel für die verschlüsselte Datenbank (Hex, 64 Zeichen). Liegt
  /// geschützt durch den Android-Keystore, siehe DatabaseKeyStore.kt.
  Future<String> databaseKey() async => (await _channel.invokeMethod<String>('databaseKey'))!;

  /// Darf die App Benachrichtigungen zeigen?
  Future<bool> notificationsEnabled() async =>
      await _channel.invokeMethod<bool>('notificationsEnabled') ?? false;

  /// Zeigt eine Benachrichtigung (gleiche [id] ersetzt die vorherige).
  /// [channel]: "achievements", "limits" oder "rewards". [badge]: Emoji im
  /// großen Bild, [color]: Akzentfarbe (ARGB), [tab]: Bereich, der sich beim
  /// Antippen öffnet.
  Future<void> showNotification(
    int id,
    String title,
    String text, {
    String channel = 'limits',
    int? color,
    String? badge,
    String? tab,
  }) => _channel.invokeMethod('showNotification', {
    'id': id,
    'title': title,
    'text': text,
    'channel': channel,
    'color': color,
    'badge': badge,
    'tab': tab,
  });

  /// Datenvolumen pro App und Netz im Zeitraum [start, end).
  Future<List<NetworkUsage>> networkUsage(DateTime start, DateTime end) async {
    final raw = await _channel.invokeListMethod<Map<dynamic, dynamic>>('networkUsage', {
      'start': start.millisecondsSinceEpoch,
      'end': end.millisecondsSinceEpoch,
    });
    return (raw ?? []).map(NetworkUsage.fromMap).toList();
  }

  /// Medien-Events (spielt / spielt nicht) und Benachrichtigungen seit dem
  /// letzten Aufruf. Der Puffer auf dem Gerät wird dabei geleert.
  Future<List<UsageEvent>> drainMediaEvents() async {
    final raw = await _channel.invokeListMethod<Map<dynamic, dynamic>>('drainMediaEvents');
    return (raw ?? []).map(UsageEvent.fromMap).toList();
  }

  /// Ist die Medienerkennung (Benachrichtigungszugriff) erlaubt?
  // ---------- Limit-Sperre ----------

  /// Stand der Limit-Sperre: an?, PIN gesetzt?, Overlay-Recht?, heute per
  /// PIN entsperrte Apps.
  Future<BlockStatus> blockStatus() async {
    final m = await _channel.invokeMapMethod<String, Object?>('blockStatus') ?? const {};
    return BlockStatus(
      enabled: m['enabled'] as bool? ?? false,
      hasPin: m['hasPin'] as bool? ?? false,
      overlay: m['overlay'] as bool? ?? false,
      unlockedToday: {for (final p in (m['unlocked'] as List? ?? const [])) p as String},
    );
  }

  /// Sperre an/aus und Tageslimits (Paket -> Minuten); startet oder
  /// beendet den Sperr-Dienst.
  Future<void> setBlockConfig({required bool enabled, required Map<String, int> limits}) =>
      _channel.invokeMethod('setBlockConfig', {'enabled': enabled, 'limits': limits});

  /// Neue Sperr-PIN (4–8 Ziffern), wird nur als Hash gespeichert.
  Future<void> setBlockPin(String pin) => _channel.invokeMethod('setBlockPin', {'pin': pin});

  /// PIN prüfen. [wait] > 0: zu viele Versuche, so viele Sekunden warten.
  Future<({bool ok, int wait})> verifyBlockPin(String pin) async {
    final m =
        await _channel.invokeMapMethod<String, Object?>('verifyBlockPin', {'pin': pin}) ?? const {};
    return (ok: m['ok'] as bool? ?? false, wait: m['wait'] as int? ?? 0);
  }

  Future<bool> mediaAccessGranted() async =>
      await _channel.invokeMethod<bool>('mediaAccessGranted') ?? false;

  Future<void> openMediaAccessSettings({String? hint}) =>
      _channel.invokeMethod('openMediaAccessSettings', {'hint': hint});

  /// Neuen Stand für das Homescreen-Widget (nur was es anzeigt).
  Future<void> updateWidget({
    required int dayKey,
    required String time,
    required int level,
    required int progress,
    String? sub,
    int streak = 0,
    int cookies = 0,
    String style = 'classic',
  }) => _channel.invokeMethod('updateWidget', {
    'dayKey': dayKey,
    'time': time,
    'level': level,
    'progress': progress,
    'sub': sub,
    'streak': streak,
    'cookies': cookies,
    'style': style,
  });
}

/// Stand der Limit-Sperre (siehe [UsageCollector.blockStatus]).
class BlockStatus {
  final bool enabled;
  final bool hasPin;

  /// Recht "Über anderen Apps einblenden"
  final bool overlay;

  /// Heute per PIN freigegebene Apps
  final Set<String> unlockedToday;

  const BlockStatus({
    this.enabled = false,
    this.hasPin = false,
    this.overlay = false,
    this.unlockedToday = const {},
  });
}
