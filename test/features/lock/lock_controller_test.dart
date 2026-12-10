import 'dart:async';

import 'package:flutter/widgets.dart' show AppLifecycleState;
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

void main() {
  late StreamController<UserSettings> settings;
  late FakeClock clock;
  late FakePinStore pins;
  late FakeAuthenticator auth;
  late ProviderContainer container;

  LockController ctrl() => container.read(lockControllerProvider.notifier);
  LockState state() => container.read(lockControllerProvider);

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

  test('runUnguarded suppresses locking while in progress', () async {
    await emit(_on);
    await ctrl().unlockWithPin('2580');
    final gate = Completer<void>();
    final run = ctrl().runUnguarded(() => gate.future);
    ctrl().onLifecycle(AppLifecycleState.hidden);
    ctrl().onLifecycle(AppLifecycleState.paused);
    expect(state().locked, isFalse);
    gate.complete();
    await run;
    ctrl().onLifecycle(AppLifecycleState.paused);
    expect(state().locked, isTrue);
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
    expect(state(), const LockState());
  });

  test('biometrics only when enabled and available', () async {
    await emit(_on);
    auth.biometrics = true;
    expect(await ctrl().unlockWithBiometrics('r'), isFalse);
    expect(auth.calls, 0);

    await emit(_on.copyWith(biometricUnlock: true));
    auth.biometrics = false;
    expect(await ctrl().unlockWithBiometrics('r'), isFalse);
    expect(auth.calls, 0);

    auth.biometrics = true;
    expect(await ctrl().unlockWithBiometrics('r'), isTrue);
    expect(auth.calls, 1);
    expect(auth.lastBiometricOnly, isTrue);
    expect(state().locked, isFalse);
  });

  test('reset needs device verification before it unlocks', () async {
    await emit(_on);
    ctrl().completeReset();
    expect(state().locked, isTrue);

    auth.nextResult = false;
    expect(await ctrl().verifyDeviceForReset('r'), isFalse);
    ctrl().completeReset();
    expect(state().locked, isTrue);

    auth.nextResult = true;
    expect(await ctrl().verifyDeviceForReset('r'), isTrue);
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
