import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/db/database.dart';
import 'package:ritem/core/db/db_key.dart';
import 'package:ritem/core/db/open_database.dart';

void main() {
  late Directory dir;
  setUp(() => dir = Directory.systemTemp.createTempSync('ritem_enc_'));
  tearDown(() => dir.deleteSync(recursive: true));

  test('generated key is 64 lowercase hex chars and random', () {
    final a = DbKeyStore.generateKeyHex();
    final b = DbKeyStore.generateKeyHex();
    expect(a, matches(RegExp(r'^[0-9a-f]{64}$')));
    expect(a, isNot(b));
  });

  test('rejects malformed key', () {
    expect(
      () => encryptedExecutor(File('${dir.path}/x.db'), "abc'; DROP"),
      throwsArgumentError,
    );
  });

  test('database file is encrypted and needs the right key', () async {
    final file = File('${dir.path}/ritem.db');
    final key = DbKeyStore.generateKeyHex();
    final db = AppDatabase(encryptedExecutor(file, key));
    await db
        .into(db.prefs)
        .insert(PrefsCompanion.insert(key: 'name', value: 'secret-marker'));
    await db.close();

    final bytes = file.readAsBytesSync();
    expect(String.fromCharCodes(bytes.take(15)), isNot('SQLite format 3'));
    expect(String.fromCharCodes(bytes).contains('secret-marker'), isFalse);

    final again = AppDatabase(encryptedExecutor(file, key));
    expect(
      (await again.select(again.prefs).get()).single.value,
      'secret-marker',
    );
    await again.close();

    final wrong = AppDatabase(
      encryptedExecutor(file, DbKeyStore.generateKeyHex()),
    );
    await expectLater(wrong.select(wrong.prefs).get(), throwsA(anything));
    await wrong.close();
  });
}
