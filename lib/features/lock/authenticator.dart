import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';

/// Preverjanje identitete na napravi (biometrija ali koda naprave).
abstract interface class Authenticator {
  /// Ali ima naprava nastavljeno kodo za odklep (ali drug zaklep zaslona).
  Future<bool> isDeviceSecure();

  /// Ali naprava podpira biometrijo in je ta vpisana.
  Future<bool> canUseBiometrics();

  /// Sistemski pogovor za preverjanje. Napake vrnejo `false`.
  Future<bool> authenticate({
    required String reason,
    required bool biometricOnly,
  });
}

/// [Authenticator] prek `local_auth`. Vse izjeme se prevedejo v `false`.
class LocalAuthAuthenticator implements Authenticator {
  LocalAuthAuthenticator({LocalAuthentication? auth})
    : _auth = auth ?? LocalAuthentication();

  final LocalAuthentication _auth;

  @override
  Future<bool> isDeviceSecure() async {
    try {
      return await _auth.isDeviceSupported();
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> canUseBiometrics() async {
    try {
      if (!await _auth.canCheckBiometrics) return false;
      return (await _auth.getAvailableBiometrics()).isNotEmpty;
    } catch (_) {
      return false;
    }
  }

  @override
  Future<bool> authenticate({
    required String reason,
    required bool biometricOnly,
  }) async {
    try {
      return await _auth.authenticate(
        localizedReason: reason,
        biometricOnly: biometricOnly,
      );
    } catch (_) {
      return false;
    }
  }
}

final authenticatorProvider = Provider<Authenticator>(
  (ref) => LocalAuthAuthenticator(),
);
