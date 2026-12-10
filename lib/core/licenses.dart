import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

/// Registrira licence izvornih (nativnih) komponent, ki jih Flutter sam ne
/// pozna: SQLCipher, OpenSSL (samo Android, a se doda vedno) in pisava Manrope.
void registerNativeLicenses() {
  _register('SQLCipher', 'assets/licenses/sqlcipher.txt');
  _register('OpenSSL', 'assets/licenses/openssl.txt');
  _register('Manrope', 'assets/licenses/manrope_ofl.txt');
}

void _register(String package, String asset) {
  LicenseRegistry.addLicense(() async* {
    final text = await rootBundle.loadString(asset);
    yield LicenseEntryWithLineBreaks([package], text);
  });
}
