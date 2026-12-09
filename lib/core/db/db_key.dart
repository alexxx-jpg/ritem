import 'dart:math';

import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Ključ za šifriranje baze (32 naključnih bajtov kot hex), shranjen v
/// varni shrambi (Keychain / Android Keystore).
class DbKeyStore {
  DbKeyStore({FlutterSecureStorage? storage})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          );

  static const storageKey = 'db_key';

  final FlutterSecureStorage _storage;

  /// Vrne obstoječi ključ ali ustvari, shrani in vrne novega.
  Future<String> readOrCreate() async {
    final existing = await _storage.read(key: storageKey);
    if (existing != null && existing.isNotEmpty) return existing;
    final key = generateKeyHex();
    await _storage.write(key: storageKey, value: key);
    return key;
  }

  /// 32 bajtov iz [Random.secure] kot 64 malih hex znakov.
  static String generateKeyHex([Random? random]) {
    final rnd = random ?? Random.secure();
    final sb = StringBuffer();
    for (var i = 0; i < 32; i++) {
      sb.write(rnd.nextInt(256).toRadixString(16).padLeft(2, '0'));
    }
    return sb.toString();
  }
}
