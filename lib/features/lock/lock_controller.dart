import 'package:flutter/foundation.dart' show immutable;
import 'package:flutter/widgets.dart' show AppLifecycleState;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/db/providers.dart';
import '../../core/model/user_settings.dart';
import 'authenticator.dart';
import 'pin_store.dart';

/// Število zaporednih napačnih PIN-ov, po katerem sledi zapora.
const kMaxPinAttempts = 5;

/// Trajanje zapore po [kMaxPinAttempts] napačnih PIN-ih.
const kPinLockout = Duration(seconds: 30);

@immutable
class LockState {
  const LockState({
    this.locked = false,
    this.failedAttempts = 0,
    this.lockedOutUntil,
  });

  final bool locked;
  final int failedAttempts;
  final DateTime? lockedOutUntil;

  @override
  bool operator ==(Object other) =>
      other is LockState &&
      other.locked == locked &&
      other.failedAttempts == failedAttempts &&
      other.lockedOutUntil == lockedOutUntil;

  @override
  int get hashCode => Object.hash(locked, failedAttempts, lockedOutUntil);
}

/// Stanje zaklepa aplikacije. Zaklep ščiti samo vmesnik; podatki se nikoli
/// ne brišejo.
class LockController extends Notifier<LockState> {
  int _unguarded = 0;
  bool _decided = false;
  bool _resetVerified = false;

  @override
  LockState build() {
    ref.listen<AsyncValue<UserSettings>>(settingsProvider, (_, next) {
      final s = next.value;
      if (s == null) return;
      if (!_decided) {
        _decided = true;
        state = LockState(locked: s.lockEnabled);
      } else if (!s.lockEnabled && state != const LockState()) {
        state = const LockState();
      }
    });
    final s = ref.read(settingsProvider).value;
    if (s == null) return const LockState();
    _decided = true;
    return LockState(locked: s.lockEnabled);
  }

  bool get _lockEnabled =>
      ref.read(settingsProvider).value?.lockEnabled ?? false;

  /// Ob prehodu v ozadje (`hidden`/`paused`) zaklene, če je zaklep vklopljen
  /// in ne teče [runUnguarded]. `inactive` ne zaklene.
  void onLifecycle(AppLifecycleState s) {
    if (s != AppLifecycleState.hidden && s != AppLifecycleState.paused) return;
    if (_unguarded > 0 || !_lockEnabled || state.locked) return;
    _resetVerified = false;
    state = LockState(
      locked: true,
      failedAttempts: state.failedAttempts,
      lockedOutUntil: state.lockedOutUntil,
    );
  }

  /// Izvede [f] (lasten sistemski pogovor), med katerim prehod v ozadje ne
  /// zaklene.
  Future<T> runUnguarded<T>(Future<T> Function() f) async {
    _unguarded++;
    try {
      return await f();
    } finally {
      _unguarded--;
    }
  }

  /// Preveri PIN. Po [kMaxPinAttempts] zaporednih napakah sledi zapora
  /// [kPinLockout]; med zaporo vrne `false` brez preverjanja.
  Future<bool> unlockWithPin(String pin) async {
    final clock = ref.read(clockProvider);
    final until = state.lockedOutUntil;
    if (until != null && clock.now().isBefore(until)) return false;
    final ok = await ref.read(pinStoreProvider).verify(pin);
    if (!ref.mounted) return ok;
    if (ok) {
      state = const LockState();
      return true;
    }
    final failed = state.failedAttempts + 1;
    state = failed >= kMaxPinAttempts
        ? LockState(
            locked: state.locked,
            lockedOutUntil: clock.now().add(kPinLockout),
          )
        : LockState(
            locked: state.locked,
            failedAttempts: failed,
            lockedOutUntil: state.lockedOutUntil,
          );
    return false;
  }

  /// Ali je odklep z biometrijo vklopljen in na voljo.
  Future<bool> biometricsAvailable() async {
    final s = ref.read(settingsProvider).value;
    if (s == null || !s.biometricUnlock) return false;
    return ref.read(authenticatorProvider).canUseBiometrics();
  }

  /// Odklep z biometrijo (samo če je vklopljen in na voljo).
  Future<bool> unlockWithBiometrics(String reason) async {
    if (!await biometricsAvailable()) return false;
    if (!ref.mounted) return false;
    final auth = ref.read(authenticatorProvider);
    final ok = await runUnguarded(
      () => auth.authenticate(reason: reason, biometricOnly: true),
    );
    if (ok && ref.mounted) state = const LockState();
    return ok;
  }

  /// Za pozabljen PIN: preverjanje s kodo naprave (ali biometrijo). Ob uspehu
  /// [completeReset] po nastavitvi novega PIN-a odklene.
  Future<bool> verifyDeviceForReset(String reason) async {
    final auth = ref.read(authenticatorProvider);
    final ok = await runUnguarded(
      () => auth.authenticate(reason: reason, biometricOnly: false),
    );
    if (ref.mounted) _resetVerified = ok;
    return ok;
  }

  /// Odklene po uspešnem [verifyDeviceForReset] in nastavitvi novega PIN-a.
  void completeReset() {
    if (!_resetVerified) return;
    _resetVerified = false;
    state = const LockState();
  }
}

final lockControllerProvider = NotifierProvider<LockController, LockState>(
  LockController.new,
);
