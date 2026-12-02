import 'dart:io';

import 'package:drift/native.dart';
import 'package:drift_flutter/drift_flutter.dart';
import 'package:path_provider/path_provider.dart';
import 'package:sqlite3/common.dart' show CommonDatabase;
import 'package:sqlite3/sqlite3.dart';
import 'package:usage_collector/usage_collector.dart';

import 'database.dart';

/// Name der Datenbankdatei (im privaten App-Ordner `app_flutter/`).
const databaseName = 'tracking';

/// Öffnet die verschlüsselte Datenbank.
///
/// - Verschlüsselung: SQLite3MultipleCiphers (ChaCha20-Poly1305), siehe
///   `hooks` in pubspec.yaml. Auch WAL- und Journal-Dateien sind
///   verschlüsselt.
/// - Schlüssel: 256 Bit Zufall, geschützt durch den Android-Keystore
///   (DatabaseKeyStore.kt). Er steht nie im Code oder in einer Datei im
///   Klartext.
/// - Eine alte, unverschlüsselte Datenbank (bis M3) wird einmalig
///   verschlüsselt.
Future<AppDatabase> openSecureDatabase({UsageCollector collector = const UsageCollector()}) async {
  final key = await collector.databaseKey();
  final dir = await getApplicationDocumentsDirectory();
  final path = '${dir.path}${Platform.pathSeparator}$databaseName.sqlite';
  encryptIfPlaintext(path, key);

  return AppDatabase(
    driftDatabase(
      name: databaseName,
      native: DriftNativeOptions(
        // Hintergrund-Job (WorkManager) und App teilen sich die Datenbank
        shareAcrossIsolates: true,
        databasePath: () async => path,
        setup: (db) => applyKey(db, key),
      ),
    ),
  );
}

/// Größe der Datenbank auf dem Gerät in Bytes (inkl. WAL-Datei).
Future<int> databaseSize() async {
  final dir = await getApplicationDocumentsDirectory();
  var total = 0;
  for (final suffix in ['', '-wal', '-shm']) {
    final f = File('${dir.path}${Platform.pathSeparator}$databaseName.sqlite$suffix');
    if (f.existsSync()) total += f.lengthSync();
  }
  return total;
}

/// Für Tests: verschlüsselte Datenbank in einer bestimmten Datei.
AppDatabase openEncryptedFile(File file, String key) =>
    AppDatabase(NativeDatabase(file, setup: (db) => applyKey(db, key)));

/// Setzt den Schlüssel direkt nach dem Öffnen. Muss vor jedem anderen
/// Zugriff passieren. Ein falscher Schlüssel fällt beim Testlesen auf.
void applyKey(CommonDatabase db, String hexKey) {
  _checkHex(hexKey);
  db.execute("PRAGMA key = '$hexKey'");
  // Wirft "file is not a database", wenn der Schlüssel nicht passt
  db.select('SELECT count(*) FROM sqlite_master');
}

/// Ist die Datei eine normale, unverschlüsselte SQLite-Datei?
bool isPlaintextDatabase(String path) {
  final f = File(path);
  if (!f.existsSync() || f.lengthSync() < 16) return false;
  final raf = f.openSync();
  try {
    return String.fromCharCodes(raf.readSync(15)) == 'SQLite format 3';
  } finally {
    raf.closeSync();
  }
}

/// Verschlüsselt eine unverschlüsselte Datenbank an Ort und Stelle.
/// Gibt true zurück, wenn etwas verschlüsselt wurde.
bool encryptIfPlaintext(String path, String hexKey) {
  _checkHex(hexKey);
  if (!isPlaintextDatabase(path)) return false;
  final db = sqlite3.open(path);
  try {
    // "rekey" geht nicht im WAL-Modus; DELETE schreibt die WAL-Datei vorher
    // in die Hauptdatei zurück
    db.execute('PRAGMA journal_mode = DELETE');
    db.execute("PRAGMA rekey = '$hexKey'");
  } finally {
    db.close();
  }
  // Reste der alten, unverschlüsselten WAL-Dateien entfernen
  for (final suffix in ['-wal', '-shm']) {
    final f = File('$path$suffix');
    if (f.existsSync()) f.deleteSync();
  }
  return true;
}

void _checkHex(String key) {
  // Nur Hex-Zeichen, damit im PRAGMA nichts eingeschleust werden kann
  if (!RegExp(r'^[0-9a-f]{64}$').hasMatch(key)) {
    throw ArgumentError('Ungültiger Datenbank-Schlüssel');
  }
}
