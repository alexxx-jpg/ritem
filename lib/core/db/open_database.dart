import 'dart:io';

import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:flutter/services.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';

import 'database.dart';
import 'db_key.dart';

const _backupChannel = MethodChannel('ritem/backup');
final _hexKey = RegExp(r'^[0-9a-f]{64}$');

/// Odpre šifrirano bazo `ritem.db` v `getApplicationSupportDirectory()`.
///
/// Ključ pride iz [DbKeyStore]. Baza se odpre takoj (ne leno), da se napačen
/// ključ ali manjkajoč SQLCipher pokaže ob zagonu. Na iOS se datoteka izključi
/// iz varnostnih kopij.
Future<AppDatabase> openEncryptedDatabase({DbKeyStore? keyStore}) async {
  final key = await (keyStore ?? DbKeyStore()).readOrCreate();
  final dir = await getApplicationSupportDirectory();
  final file = File(p.join(dir.path, 'ritem.db'));
  final db = AppDatabase(encryptedExecutor(file, key));
  // Force open: runs setup (key + cipher check) and migrations now.
  await db.customSelect('SELECT count(*) FROM sqlite_master').get();
  if (Platform.isIOS) {
    await _backupChannel.invokeMethod<void>('exclude', file.path);
  }
  return db;
}

/// Izvajalec za SQLCipher bazo v [file] s ključem [hexKey] (64 hex znakov).
///
/// V `setup` nastavi `PRAGMA key` in preveri `PRAGMA cipher_version`; če je
/// prazen (navaden SQLite brez šifriranja), vrže [StateError].
QueryExecutor encryptedExecutor(File file, String hexKey) {
  if (!_hexKey.hasMatch(hexKey)) {
    throw ArgumentError.value('<redacted>', 'hexKey', 'expected 64 hex chars');
  }
  return NativeDatabase.createInBackground(
    file,
    setup: (raw) {
      raw.execute("PRAGMA key = \"x'$hexKey'\";");
      final rows = raw.select('PRAGMA cipher_version;');
      final version = rows.isEmpty ? null : rows.first.values.first;
      if (version == null || version.toString().isEmpty) {
        throw StateError('SQLCipher is not available (empty cipher_version)');
      }
    },
  );
}
