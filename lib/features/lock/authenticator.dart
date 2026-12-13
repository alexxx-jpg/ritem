import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:local_auth/local_auth.dart';
import 'package:local_auth_android/local_auth_android.dart';
import 'package:local_auth_darwin/local_auth_darwin.dart';

import '../../l10n/app_localizations.dart';

/// Lokalizirana besedila sistemskega pogovora za preverjanje.
///
/// [reason] je opis (Android) oz. razlog (iOS), [title] in [hint] sta naslov
/// in podnaslov pogovora na Androidu, [cancel] je gumb za preklic.
typedef AuthStrings = ({
  String reason,
  String title,
  String hint,
  String cancel,
});

/// [AuthStrings] iz [l] z danim razlogom [reason].
AuthStrings authStrings(AppLocalizations l, String reason) =>
    (reason: reason, title: l.authTitle, hint: l.authHint, cancel: l.cancel);

/// Preverjanje identitete na napravi (biometrija ali koda naprave).
abstract interface class Authenticator {
  /// Ali ima naprava nastavljeno kodo za odklep (ali drug zaklep zaslona).
  Future<bool> isDeviceSecure();

  /// Ali naprava podpira biometrijo in je ta vpisana.
  Future<bool> canUseBiometrics();

  /// Sistemski pogovor za preverjanje z besedili [strings]. Napake vrnejo
  /// `false`.
  Future<bool> authenticate({
    required AuthStrings strings,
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
    required AuthStrings strings,
    required bool biometricOnly,
  }) async {
    try {
      return await _auth.authenticate(
        localizedReason: strings.reason,
        biometricOnly: biometricOnly,
        authMessages: [
          AndroidAuthMessages(
            signInTitle: strings.title,
            signInHint: strings.hint,
            cancelButton: strings.cancel,
          ),
          IOSAuthMessages(cancelButton: strings.cancel),
        ],
      );
    } catch (_) {
      return false;
    }
  }
}

final authenticatorProvider = Provider<Authenticator>(
  (ref) => LocalAuthAuthenticator(),
);
