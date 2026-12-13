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
class AppLockState {
  const AppLockState({
    this.locked = false,
    this.failedAttempts = 0,
    this.lockedOutUntil,
  });

  final bool locked;
  final int failedAttempts;
  final DateTime? lockedOutUntil;

  @override
  bool operator ==(Object other) =>
      other is AppLockState &&
      other.locked == locked &&
      other.failedAttempts == failedAttempts &&
      other.lockedOutUntil == lockedOutUntil;

  @override
  int get hashCode => Object.hash(locked, failedAttempts, lockedOutUntil);
}

/// Stanje zaklepa aplikacije. Zaklep ščiti samo vmesnik; podatki se nikoli
/// ne brišejo.
class LockController extends Notifier<AppLockState> {
  int _unguarded = 0;
  AppLifecycleState? _lastLifecycle;

  /// Prehod v ozadje je prišel med [runUnguarded] in ni zaklenil.
  bool _suppressedBackground = false;
  bool _decided = false;
  bool _resetVerified = false;

  @override
  AppLockState build() {
    ref.listen<AsyncValue<UserSettings>>(settingsProvider, (_, next) {
      final s = next.value;
      if (s == null) return;
      if (!_decided) {
        _decided = true;
        state = AppLockState(locked: s.lockEnabled);
      } else if (!s.lockEnabled && state != const AppLockState()) {
        state = const AppLockState();
      }
    });
    final s = ref.read(settingsProvider).value;
    if (s == null) return const AppLockState();
    _decided = true;
    return AppLockState(locked: s.lockEnabled);
  }

  /// Ali trenutno teče [runUnguarded] (lasten sistemski pogovor).
  bool get isUnguarded => _unguarded > 0;

  bool get _lockEnabled =>
      ref.read(settingsProvider).value?.lockEnabled ?? false;

  static bool _isBackground(AppLifecycleState? s) =>
      s == AppLifecycleState.hidden || s == AppLifecycleState.paused;

  /// Ob prehodu v ozadje (`hidden`/`paused`) zaklene, če je zaklep vklopljen
  /// in ne teče [runUnguarded]. `inactive` ne zaklene.
  ///
  /// Prehod v ozadje med [runUnguarded] se zapomni: če se zaščiteni klic konča,
  /// ko je aplikacija še v ozadju, ali če se aplikacija vrne (`resumed`) po
  /// koncu zaščitenega klica, se zaklene.
  void onLifecycle(AppLifecycleState s) {
    _lastLifecycle = s;
    if (_isBackground(s)) {
      if (_unguarded > 0) {
        _suppressedBackground = true;
      } else {
        _lock();
      }
    } else if (s == AppLifecycleState.resumed) {
      final suppressed = _suppressedBackground;
      _suppressedBackground = false;
      if (suppressed && _unguarded == 0) _lock();
    }
  }

  void _lock() {
    if (!_lockEnabled || state.locked) return;
    _resetVerified = false;
    state = AppLockState(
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
      if (_unguarded == 0 &&
          _suppressedBackground &&
          _isBackground(_lastLifecycle) &&
          ref.mounted) {
        _suppressedBackground = false;
        _lock();
      }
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
      state = const AppLockState();
      return true;
    }
    final failed = state.failedAttempts + 1;
    state = failed >= kMaxPinAttempts
        ? AppLockState(
            locked: state.locked,
            lockedOutUntil: clock.now().add(kPinLockout),
          )
        : AppLockState(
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
  Future<bool> unlockWithBiometrics(AuthStrings strings) async {
    if (!await biometricsAvailable()) return false;
    if (!ref.mounted) return false;
    final auth = ref.read(authenticatorProvider);
    final ok = await runUnguarded(
      () => auth.authenticate(strings: strings, biometricOnly: true),
    );
    // Če je aplikacija medtem v ozadju, ostane zaklenjena.
    if (!ok || !ref.mounted || _isBackground(_lastLifecycle)) return false;
    state = const AppLockState();
    return true;
  }

  /// Za pozabljen PIN: preverjanje s kodo naprave (ali biometrijo). Ob uspehu
  /// [completeReset] po nastavitvi novega PIN-a odklene.
  Future<bool> verifyDeviceForReset(AuthStrings strings) async {
    final auth = ref.read(authenticatorProvider);
    final ok = await runUnguarded(
      () => auth.authenticate(strings: strings, biometricOnly: false),
    );
    if (ref.mounted) _resetVerified = ok;
    return ok;
  }

  /// Odklene po uspešnem [verifyDeviceForReset] in nastavitvi novega PIN-a.
  void completeReset() {
    if (!_resetVerified) return;
    _resetVerified = false;
    state = const AppLockState();
  }
}

final lockControllerProvider = NotifierProvider<LockController, AppLockState>(
  LockController.new,
);
