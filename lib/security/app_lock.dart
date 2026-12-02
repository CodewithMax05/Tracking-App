import 'package:flutter/services.dart';
import 'package:local_auth/local_auth.dart';

/// Kanal zur MainActivity (nur in der sichtbaren App vorhanden, nicht im
/// Hintergrund-Job).
class SystemChannel {
  static const _channel = MethodChannel('com.getaddicted.app/system');

  const SystemChannel();

  /// FLAG_SECURE: keine Screenshots, App-Übersicht zeigt keinen Inhalt.
  Future<void> setSecureScreen(bool enabled) async {
    try {
      await _channel.invokeMethod('setSecureScreen', {'enabled': enabled});
    } on MissingPluginException {
      // Tests / andere Plattformen
    }
  }

  /// Einstellung geführt öffnen ([what]: "usage" oder "media"). Die Seite
  /// schließt sich selbst, sobald die Berechtigung erteilt ist.
  Future<void> openGuided(String what, {String? hint}) async {
    try {
      await _channel.invokeMethod('openGuided', {'what': what, 'hint': hint});
    } on MissingPluginException {
      // Tests / andere Plattformen
    }
  }

  /// Bereich, den eine angetippte Benachrichtigung öffnen will
  /// ("achievements", "insights"), danach wieder null.
  Future<String?> takeLaunchTab() async {
    try {
      return await _channel.invokeMethod<String>('takeLaunchTab');
    } on MissingPluginException {
      return null;
    }
  }

  /// App-Icon auf dem Startbildschirm wechseln ("ocean", "sunset", …).
  Future<void> setLauncherIcon(String name) async {
    try {
      await _channel.invokeMethod('setLauncherIcon', {'name': name});
    } on MissingPluginException {
      // Tests / andere Plattformen
    }
  }

  /// Kurzer Klang: "levelup" oder "coin". Stumm im Lautlos-Modus.
  Future<void> playSound(String name) async {
    try {
      await _channel.invokeMethod('playSound', {'name': name});
    } on MissingPluginException {
      // Tests / andere Plattformen
    }
  }

  /// Ab Android 13: Dialog "Benachrichtigungen erlauben?".
  Future<void> requestNotificationPermission() async {
    try {
      await _channel.invokeMethod('requestNotificationPermission');
    } on MissingPluginException {
      // Tests / andere Plattformen
    }
  }
}

/// Optionale App-Sperre mit Fingerabdruck, Gesicht oder Geräte-PIN.
///
/// Die Daten selbst sind unabhängig davon immer verschlüsselt. Die Sperre
/// schützt zusätzlich, wenn jemand das entsperrte Handy in der Hand hat.
class AppLock {
  final LocalAuthentication _auth;

  AppLock([LocalAuthentication? auth]) : _auth = auth ?? LocalAuthentication();

  /// Hat das Gerät eine Displaysperre (PIN, Muster, Passwort oder Biometrie)?
  /// Ohne die kann die App-Sperre nicht funktionieren.
  Future<bool> isSupported() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  /// Zeigt den System-Dialog. true = erfolgreich entsperrt.
  Future<bool> authenticate(String reason) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        // Auch Geräte-PIN erlauben (nicht jeder hat Fingerabdruck)
        biometricOnly: false,
        persistAcrossBackgrounding: true,
      );
    } catch (_) {
      return false;
    }
  }
}
