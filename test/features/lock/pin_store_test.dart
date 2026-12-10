import 'package:flutter_secure_storage/flutter_secure_storage.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/features/lock/pin_store.dart';

void main() {
  group('pbkdf2Sha256', () {
    final salt = List<int>.generate(16, (i) => i);

    test('is deterministic and 64 hex chars', () {
      final a = pbkdf2Sha256('1234', salt, iterations: 1);
      final b = pbkdf2Sha256('1234', salt, iterations: 1);
      expect(a, b);
      expect(a, matches(RegExp(r'^[0-9a-f]{64}$')));
      expect(pbkdf2Sha256('1235', salt, iterations: 1), isNot(a));
    });

    test('matches known PBKDF2-HMAC-SHA256 vectors', () {
      final s = 'salt'.codeUnits;
      expect(
        pbkdf2Sha256('password', s, iterations: 1),
        '120fb6cffcf8b32c43e7225256c4f837a86548c92ccc35480805987cb70be17b',
      );
      expect(
        pbkdf2Sha256('password', s, iterations: 2),
        'ae4d0c95af6b46d32d0adff928f06dd02a303f8ef3c251dfd6e2d85a95474c43',
      );
    });
  });

  group('SecurePinStore', () {
    setUp(() => FlutterSecureStorage.setMockInitialValues({}));

    test(
      'sets, verifies and clears a PIN without storing it in clear',
      () async {
        final store = SecurePinStore();
        expect(await store.hasPin(), isFalse);
        expect(await store.verify('2580'), isFalse);

        await store.setPin('2580');
        expect(await store.hasPin(), isTrue);
        expect(await store.verify('2580'), isTrue);
        expect(await store.verify('0000'), isFalse);

        final raw = await const FlutterSecureStorage().read(key: 'pin_v1');
        expect(raw, isNotNull);
        expect(raw, isNot(contains('2580')));
        final parts = raw!.split(':');
        expect(parts, hasLength(2));

        await store.clear();
        expect(await store.hasPin(), isFalse);
        expect(await store.verify('2580'), isFalse);
      },
    );

    test('uses a fresh salt for every PIN', () async {
      final store = SecurePinStore();
      await store.setPin('2580');
      final first = await const FlutterSecureStorage().read(key: 'pin_v1');
      await store.setPin('2580');
      final second = await const FlutterSecureStorage().read(key: 'pin_v1');
      expect(second, isNot(first));
      expect(await store.verify('2580'), isTrue);
    });

    test('verify returns false when secure storage fails', () async {
      final store = SecurePinStore(storage: _ThrowingStorage());
      expect(await store.verify('2580'), isFalse);
    });
  });
}

class _ThrowingStorage extends Fake implements FlutterSecureStorage {
  @override
  Future<String?> read({
    required String key,
    AppleOptions? iOptions,
    AndroidOptions? aOptions,
    LinuxOptions? lOptions,
    WebOptions? webOptions,
    AppleOptions? mOptions,
    WindowsOptions? wOptions,
  }) async => throw StateError('keystore unavailable');
}
