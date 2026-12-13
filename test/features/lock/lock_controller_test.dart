import 'dart:async';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/clock.dart';
import 'package:ritem/core/db/providers.dart';
import 'package:ritem/core/model/user_settings.dart';
import 'package:ritem/features/lock/authenticator.dart';
import 'package:ritem/features/lock/lock_controller.dart';
import 'package:ritem/features/lock/pin_store.dart';

import '../../helpers.dart';

const _on = UserSettings(onboardingDone: true, lockEnabled: true);

const AuthStrings _strings = (reason: 'r', title: 't', hint: 'h', cancel: 'c');

void main() {
  late StreamController<UserSettings> settings;
  late FakeClock clock;
  late FakePinStore pins;
  late FakeAuthenticator auth;
  late ProviderContainer container;

  LockController ctrl() => container.read(lockControllerProvider.notifier);
  AppLockState state() => container.read(lockControllerProvider);

  Future<void> emit(UserSettings s) async {
    settings.add(s);
    await container.read(settingsProvider.future);
    await Future<void>.delayed(Duration.zero);
  }

  setUp(() {
    settings = StreamController<UserSettings>.broadcast();
    clock = FakeClock(DateTime(2026, 12, 9, 20));
    pins = FakePinStore()..pin = '2580';
    auth = FakeAuthenticator();
    container = ProviderContainer(
      overrides: [
        settingsProvider.overrideWith((ref) => settings.stream),
        clockProvider.overrideWithValue(clock),
        pinStoreProvider.overrideWithValue(pins),
        authenticatorProvider.overrideWithValue(auth),
      ],
    );
    container.listen(lockControllerProvider, (_, _) {});
    addTearDown(container.dispose);
    addTearDown(settings.close);
  });

  test(
    'starts unlocked until settings load, then follows lockEnabled',
    () async {
      expect(state().locked, isFalse);
      await emit(_on);
      expect(state().locked, isTrue);
    },
  );

  test('stays unlocked when the lock is off', () async {
    await emit(const UserSettings(onboardingDone: true));
    expect(state().locked, isFalse);
    ctrl().onLifecycle(AppLifecycleState.paused);
    expect(state().locked, isFalse);
  });

  test('inactive does not lock; hidden and paused do', () async {
    await emit(_on);
    expect(await ctrl().unlockWithPin('2580'), isTrue);
    ctrl().onLifecycle(AppLifecycleState.inactive);
    expect(state().locked, isFalse);
    ctrl().onLifecycle(AppLifecycleState.hidden);
    expect(state().locked, isTrue);

    expect(await ctrl().unlockWithPin('2580'), isTrue);
    ctrl().onLifecycle(AppLifecycleState.paused);
    expect(state().locked, isTrue);
  });

  void lifecycle(List<AppLifecycleState> states) {
    for (final s in states) {
      ctrl().onLifecycle(s);
    }
  }

  const away = [
    AppLifecycleState.inactive,
    AppLifecycleState.hidden,
    AppLifecycleState.paused,
  ];
  const back = [
    AppLifecycleState.hidden,
    AppLifecycleState.inactive,
    AppLifecycleState.resumed,
  ];

  test('runUnguarded: a round trip inside the guard stays unlocked', () async {
    await emit(_on);
    await ctrl().unlockWithPin('2580');
    final gate = Completer<void>();
    final run = ctrl().runUnguarded(() => gate.future);
    lifecycle([...away, ...back]);
    expect(state().locked, isFalse);
    gate.complete();
    await run;
    expect(state().locked, isFalse);

    ctrl().onLifecycle(AppLifecycleState.inactive);
    ctrl().onLifecycle(AppLifecycleState.hidden);
    expect(state().locked, isTrue);
  });

  test('guard ends while still in the background: locks', () async {
    await emit(_on);
    await ctrl().unlockWithPin('2580');
    final gate = Completer<void>();
    final run = ctrl().runUnguarded(() => gate.future);
    lifecycle(away);
    expect(state().locked, isFalse);
    gate.complete();
    await run;
    expect(state().locked, isTrue);
  });

  test('resumed after the guard ended: locks', () async {
    await emit(_on);
    await ctrl().unlockWithPin('2580');
    final gate = Completer<void>();
    final run = ctrl().runUnguarded(() => gate.future);
    lifecycle([...away, AppLifecycleState.hidden, AppLifecycleState.inactive]);
    gate.complete();
    await run;
    expect(state().locked, isFalse);
    ctrl().onLifecycle(AppLifecycleState.resumed);
    expect(state().locked, isTrue);
  });

  test('biometric success while backgrounded does not unlock', () async {
    await emit(_on.copyWith(biometricUnlock: true));
    final gate = Completer<bool>();
    final gated = _GatedAuth(gate.future);
    final c = ProviderContainer(
      overrides: [
        settingsProvider.overrideWith(
          (ref) => Stream.value(_on.copyWith(biometricUnlock: true)),
        ),
        clockProvider.overrideWithValue(clock),
        pinStoreProvider.overrideWithValue(pins),
        authenticatorProvider.overrideWithValue(gated),
      ],
    );
    addTearDown(c.dispose);
    c.listen(lockControllerProvider, (_, _) {});
    await c.read(settingsProvider.future);
    await Future<void>.delayed(Duration.zero);
    final ctl = c.read(lockControllerProvider.notifier);
    expect(c.read(lockControllerProvider).locked, isTrue);
    final run = ctl.unlockWithBiometrics(_strings);
    await Future<void>.delayed(Duration.zero);
    for (final s in away) {
      ctl.onLifecycle(s);
    }
    gate.complete(true);
    expect(await run, isFalse);
    expect(c.read(lockControllerProvider).locked, isTrue);
  });

  test('five wrong PINs lock out for 30 s by the clock', () async {
    await emit(_on);
    for (var i = 0; i < 4; i++) {
      expect(await ctrl().unlockWithPin('0000'), isFalse);
    }
    expect(state().failedAttempts, 4);
    expect(state().lockedOutUntil, isNull);
    expect(await ctrl().unlockWithPin('0000'), isFalse);
    expect(state().lockedOutUntil, DateTime(2026, 12, 9, 20, 0, 30));

    // Med zaporo se PIN ne preverja.
    expect(await ctrl().unlockWithPin('2580'), isFalse);
    expect(state().locked, isTrue);

    clock.time = clock.time.add(const Duration(seconds: 30));
    expect(await ctrl().unlockWithPin('2580'), isTrue);
    expect(state(), const AppLockState());
  });

  test('biometrics only when enabled and available', () async {
    await emit(_on);
    auth.biometrics = true;
    expect(await ctrl().unlockWithBiometrics(_strings), isFalse);
    expect(auth.calls, 0);

    await emit(_on.copyWith(biometricUnlock: true));
    auth.biometrics = false;
    expect(await ctrl().unlockWithBiometrics(_strings), isFalse);
    expect(auth.calls, 0);

    auth.biometrics = true;
    expect(await ctrl().unlockWithBiometrics(_strings), isTrue);
    expect(auth.calls, 1);
    expect(auth.lastBiometricOnly, isTrue);
    expect(state().locked, isFalse);
  });

  test('reset needs device verification before it unlocks', () async {
    await emit(_on);
    ctrl().completeReset();
    expect(state().locked, isTrue);

    auth.nextResult = false;
    expect(await ctrl().verifyDeviceForReset(_strings), isFalse);
    ctrl().completeReset();
    expect(state().locked, isTrue);

    auth.nextResult = true;
    expect(await ctrl().verifyDeviceForReset(_strings), isTrue);
    expect(auth.lastBiometricOnly, isFalse);
    ctrl().completeReset();
    expect(state().locked, isFalse);
  });

  test('turning the lock off unlocks', () async {
    await emit(_on);
    expect(state().locked, isTrue);
    await emit(_on.copyWith(lockEnabled: false));
    expect(state().locked, isFalse);
  });
}

class _GatedAuth implements Authenticator {
  _GatedAuth(this.result);
  final Future<bool> result;

  @override
  Future<bool> isDeviceSecure() async => true;

  @override
  Future<bool> canUseBiometrics() async => true;

  @override
  Future<bool> authenticate({
    required AuthStrings strings,
    required bool biometricOnly,
  }) => result;
}
