import 'dart:io';

import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:integration_test/integration_test.dart';
import 'package:path_provider/path_provider.dart';
import 'package:ritem/core/db/open_database.dart';

void main() {
  IntegrationTestWidgetsFlutterBinding.ensureInitialized();

  testWidgets('database is SQLCipher-encrypted and excluded from backup',
      (t) async {
    final db = await openEncryptedDatabase();
    final v = await db.customSelect('PRAGMA cipher_version').getSingle();
    expect(v.data.values.first.toString(), isNotEmpty);
    final dir = await getApplicationSupportDirectory();
    final header = File('${dir.path}/ritem.db').openSync().readSync(16);
    expect(String.fromCharCodes(header).startsWith('SQLite format 3'), isFalse);
    if (Platform.isIOS) {
      expect(
        await const MethodChannel('ritem/backup')
            .invokeMethod<bool>('isExcluded', '${dir.path}/ritem.db'),
        isTrue,
      );
    }
    await db.close();
  });
}
