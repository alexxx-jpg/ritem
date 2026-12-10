import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ritem/core/db/db_key.dart';
import 'package:ritem/core/db/open_database.dart';
// ignore: depend_on_referenced_packages
import 'package:sqlite3/sqlite3.dart' as plain;

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('database is SQLCipher-encrypted and excluded from backup', (
    t,
  ) async {
    // Tests the real open path; remember what pre-existed so that user data
    // is never deleted and only test-created artifacts are cleaned up.
    const storage = FlutterSecureStorage();
    final dir = await getApplicationSupportDirectory();
    final dbPath = '${dir.path}/ritem.db';
    final dbExisted = File(dbPath).existsSync();
    final keyExisted =
        (await storage.read(key: DbKeyStore.storageKey))?.isNotEmpty ?? false;

    final db = await openEncryptedDatabase();
    var closed = false;
    addTearDown(() async {
      if (!closed) await db.close();
      if (!dbExisted) {
        for (final suffix in ['', '-wal', '-shm', '-journal']) {
          final f = File('$dbPath$suffix');
          if (f.existsSync()) f.deleteSync();
        }
      }
      if (!keyExisted) await storage.delete(key: DbKeyStore.storageKey);
    });

    final v = await db.customSelect('PRAGMA cipher_version').getSingle();
    expect(v.data.values.first.toString(), isNotEmpty);

    // Force the file to be fully written, then read its raw header.
    await db.close();
    closed = true;
    final raf = File(dbPath).openSync();
    final List<int> header;
    try {
      header = raf.readSync(16);
    } finally {
      raf.closeSync();
    }
    expect(header.length, 16, reason: 'db file must have at least 16 bytes');
    final plainMagic = 'SQLite format 3\u0000'.codeUnits;
    expect(header, isNot(equals(plainMagic)));

    // Without the key, plain open must fail.
    final raw = plain.sqlite3.open(dbPath, mode: plain.OpenMode.readOnly);
    try {
      expect(
        () => raw.select('SELECT count(*) FROM sqlite_master'),
        throwsA(predicate((e) => e.toString().contains('not a database'))),
      );
    } finally {
      raw.close();
    }

    if (Platform.isIOS) {
      expect(
        await const MethodChannel('ritem/backup')
            .invokeMethod<bool>('isExcluded', dbPath),
        isTrue,
      );
    }
  });
}
