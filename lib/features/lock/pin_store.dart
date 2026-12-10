import 'dart:convert';
import 'dart:isolate';
import 'dart:math';

import 'package:crypto/crypto.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_secure_storage/flutter_secure_storage.dart';

/// Shramba PIN-a za zaklep aplikacije. PIN se nikoli ne shrani v bazo.
abstract interface class PinStore {
  Future<bool> hasPin();
  Future<void> setPin(String pin);
  Future<bool> verify(String pin);
  Future<void> clear();
}

/// PBKDF2-HMAC-SHA256 z 32-bajtnim izhodom kot 64 malih hex znakov.
String pbkdf2Sha256(String pin, List<int> salt, {int iterations = 20000}) {
  final sb = StringBuffer();
  for (final b in _pbkdf2(pin, salt, iterations)) {
    sb.write(b.toRadixString(16).padLeft(2, '0'));
  }
  return sb.toString();
}

/// En blok PBKDF2 (dkLen = 32 = dolžina izhoda SHA-256).
Uint8List _pbkdf2(String pin, List<int> salt, int iterations) {
  assert(iterations >= 1);
  final hmac = Hmac(sha256, utf8.encode(pin));
  var u = hmac.convert([...salt, 0, 0, 0, 1]).bytes;
  final out = Uint8List.fromList(u);
  for (var i = 1; i < iterations; i++) {
    u = hmac.convert(u).bytes;
    for (var j = 0; j < out.length; j++) {
      out[j] ^= u[j];
    }
  }
  return out;
}

/// PBKDF2 z [SecurePinStore.iterations] ponovitvami v ločenem izolatu, da
/// ne zadrži vmesnika.
Future<Uint8List> _derive(String pin, List<int> salt) =>
    Isolate.run(() => _pbkdf2(pin, salt, SecurePinStore.iterations));

bool _constantTimeEquals(List<int> a, List<int> b) {
  var diff = a.length ^ b.length;
  for (var i = 0; i < a.length && i < b.length; i++) {
    diff |= a[i] ^ b[i];
  }
  return diff == 0;
}

/// [PinStore] v `flutter_secure_storage` (Keychain / Android Keystore).
///
/// Vrednost je `base64(sol):base64(hash)`, kjer je hash PBKDF2-HMAC-SHA256
/// z naključno 16-bajtno soljo in 20 000 ponovitvami.
class SecurePinStore implements PinStore {
  SecurePinStore({FlutterSecureStorage? storage, Random? random})
    : _storage =
          storage ??
          const FlutterSecureStorage(
            iOptions: IOSOptions(
              accessibility: KeychainAccessibility.first_unlock_this_device,
            ),
          ),
      _random = random ?? Random.secure();

  static const storageKey = 'pin_v1';
  static const iterations = 20000;

  final FlutterSecureStorage _storage;
  final Random _random;

  @override
  Future<bool> hasPin() async {
    final v = await _storage.read(key: storageKey);
    return v != null && v.isNotEmpty;
  }

  @override
  Future<void> setPin(String pin) async {
    final salt = List<int>.generate(16, (_) => _random.nextInt(256));
    final hash = await _derive(pin, salt);
    await _storage.write(
      key: storageKey,
      value: '${base64.encode(salt)}:${base64.encode(hash)}',
    );
  }

  /// Vsaka napaka (shramba, oblika vrednosti) vrne `false`.
  @override
  Future<bool> verify(String pin) async {
    try {
      final v = await _storage.read(key: storageKey);
      if (v == null) return false;
      final parts = v.split(':');
      if (parts.length != 2) return false;
      final salt = base64.decode(parts[0]);
      final expected = base64.decode(parts[1]);
      return _constantTimeEquals(await _derive(pin, salt), expected);
    } catch (e) {
      // Samo tip napake: nikoli PIN ali hash.
      if (kDebugMode) {
        debugPrint('SecurePinStore.verify failed: ${e.runtimeType}');
      }
      return false;
    }
  }

  @override
  Future<void> clear() => _storage.delete(key: storageKey);
}

final pinStoreProvider = Provider<PinStore>((ref) => SecurePinStore());
