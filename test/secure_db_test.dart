import 'dart:io';

import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:flutter_test/flutter_test.dart';
import 'package:sqlite3/sqlite3.dart';
import 'package:tracking_app/data/database.dart';
import 'package:tracking_app/data/secure_db.dart';
import 'package:usage_collector/usage_collector.dart';

final key = 'a1' * 32;
final otherKey = 'b2' * 32;

void main() {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  late Directory dir;
  late File file;

  setUp(() {
    dir = Directory.systemTemp.createTempSync('secure_db_test');
    file = File('${dir.path}/tracking.sqlite');
  });

  tearDown(() => dir.deleteSync(recursive: true));

  Future<void> writeSomething(AppDatabase db) async {
    await db.upsertApps({'com.geheim.app': const AppInfo(label: 'Geheime App')});
    await db.insertEvents([
      UsageEvent(
        package: 'com.geheim.app',
        className: 'Main',
        type: 1,
        time: DateTime(2026, 12, 1, 10),
      ),
    ]);
  }

  test('Datei ist verschlüsselt: kein SQLite-Kopf, kein Klartext', () async {
    final db = openEncryptedFile(file, key);
    await writeSomething(db);
    await db.close();

    expect(isPlaintextDatabase(file.path), isFalse);
    final bytes = file.readAsBytesSync();
    final text = String.fromCharCodes(bytes);
    expect(text.contains('Geheime App'), isFalse);
    expect(text.contains('com.geheim.app'), isFalse);
    // Auch die WAL-Datei (falls noch vorhanden) enthält keinen Klartext
    final wal = File('${file.path}-wal');
    if (wal.existsSync()) {
      expect(String.fromCharCodes(wal.readAsBytesSync()).contains('com.geheim.app'), isFalse);
    }
  });

  test('ohne oder mit falschem Schlüssel nicht lesbar', () async {
    final db = openEncryptedFile(file, key);
    await writeSomething(db);
    await db.close();

    final plain = sqlite3.open(file.path);
    expect(() => plain.select('SELECT * FROM apps'), throwsA(isA<SqliteException>()));
    plain.close();

    final wrong = openEncryptedFile(file, otherKey);
    await expectLater(wrong.appInfos(), throwsA(anything));
    await wrong.close().catchError((_) {});

    final right = openEncryptedFile(file, key);
    expect((await right.appInfos())['com.geheim.app']!.label, 'Geheime App');
    await right.close();
  });

  test('alte unverschlüsselte Datenbank wird verschlüsselt, Daten bleiben', () async {
    // Wie bis M3: normale SQLite-Datei im WAL-Modus
    final plain = sqlite3.open(file.path);
    plain.execute('PRAGMA journal_mode = WAL');
    plain.execute('CREATE TABLE t (x TEXT)');
    plain.execute("INSERT INTO t VALUES ('com.geheim.app')");
    plain.close();
    expect(isPlaintextDatabase(file.path), isTrue);

    expect(encryptIfPlaintext(file.path, key), isTrue);
    expect(isPlaintextDatabase(file.path), isFalse);
    expect(String.fromCharCodes(file.readAsBytesSync()).contains('com.geheim.app'), isFalse);
    expect(encryptIfPlaintext(file.path, key), isFalse, reason: 'nur einmal');

    final db = sqlite3.open(file.path);
    db.execute("PRAGMA key = '$key'");
    expect(db.select('SELECT x FROM t').single['x'], 'com.geheim.app');
    db.close();
  });

  test('Schlüssel mit Sonderzeichen wird abgelehnt', () {
    expect(() => encryptIfPlaintext(file.path, "x'; DROP TABLE t; --"), throwsArgumentError);
  });
}
