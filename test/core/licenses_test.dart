import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/licenses.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('registerNativeLicenses adds SQLCipher, OpenSSL and Manrope', () async {
    registerNativeLicenses();
    final entries = await LicenseRegistry.licenses.toList();
    final packages = {for (final e in entries) ...e.packages};
    expect(packages, containsAll(['SQLCipher', 'OpenSSL', 'Manrope']));
    for (final name in ['SQLCipher', 'OpenSSL', 'Manrope']) {
      final e = entries.firstWhere((e) => e.packages.contains(name));
      final text = e.paragraphs.map((p) => p.text).join('\n');
      expect(text.length, greaterThan(500), reason: name);
    }
  });
}
