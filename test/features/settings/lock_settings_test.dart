import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/model/user_settings.dart';
import 'package:ritem/features/lock/authenticator.dart';
import 'package:ritem/features/lock/lock_screen.dart';

import '../../helpers.dart';

const _done = UserSettings(onboardingDone: true);
const _locked = UserSettings(onboardingDone: true, lockEnabled: true);

const _explain =
    'Zaklep skrije vsebino aplikacije. Podatki so ves čas šifrirani. '
    'Če pozabiš PIN, ga ponastaviš s kodo telefona.';
const _needsDeviceLock =
    'Za zaklep najprej nastavi kodo za odklep telefona. '
    'Tako lahko pozabljen PIN vedno ponastaviš.';

/// Odpre nastavitve zaklepa. Pri [settings] z vklopljenim zaklepom aplikacija
/// začne zaklenjena, zato se najprej odklene s [pin].
Future<TestHarness> openLock(
  WidgetTester t, {
  UserSettings settings = _done,
  String? pin,
  FakePinStore? pins,
  FakeAuthenticator? auth,
  bool deviceSecure = true,
  bool biometrics = false,
  double textScale = 1,
}) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  if (textScale != 1) {
    t.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  }
  final h = await pumpTestApp(
    t,
    settings: settings,
    pins: (pins ?? FakePinStore())..pin = pin,
    auth: (auth ?? FakeAuthenticator())
      ..deviceSecure = deviceSecure
      ..biometrics = biometrics,
  );
  if (settings.lockEnabled) await enterPin(t, pin!, prefix: 'pin');
  await t.tap(find.text('Nastavitve'));
  await settle(t);
  await t.ensureVisible(find.byKey(const Key('set-lock'), skipOffstage: false));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('set-lock')));
  await settle(t);
  return h;
}

Future<void> enterPin(
  WidgetTester t,
  String pin, {
  required String prefix,
}) async {
  Future<void> tap(String id) async {
    final key = find.byKey(Key('$prefix-$id'));
    await t.ensureVisible(key);
    await t.pump();
    await t.tap(key);
    await t.pump();
  }

  for (final d in pin.split('')) {
    await tap(d);
  }
  await tap('ok');
  await settle(t);
}

Future<UserSettings> current(WidgetTester t, TestHarness h) async =>
    (await t.runAsync(() => h.settings.load()))!;

bool switchValue(WidgetTester t, String key) => t
    .widget<Switch>(
      find.descendant(of: find.byKey(Key(key)), matching: find.byType(Switch)),
    )
    .value;

void main() {
  testWidgets('settings row shows state and opens the lock screen', (t) async {
    await openLock(t);
    expect(find.text('Zakleni s PIN-om'), findsOneWidget);
    expect(find.text(_explain), findsOneWidget);
    expect(switchValue(t, 'lock-enable'), isFalse);
    expect(find.byKey(const Key('lock-change')), findsNothing);
    expect(find.byKey(const Key('lock-bio')), findsNothing);
  });

  testWidgets('enabling without a device lock explains and stays off', (
    t,
  ) async {
    final h = await openLock(t, deviceSecure: false);
    await t.tap(find.byKey(const Key('lock-enable')));
    await settle(t);
    expect(find.text(_needsDeviceLock), findsOneWidget);
    expect(find.byKey(const Key('pin-setup-1')), findsNothing);
    await t.tap(find.text('Razumem'));
    await settle(t);
    expect(find.text(_needsDeviceLock), findsNothing);
    expect((await current(t, h)).lockEnabled, isFalse);
    expect(await t.runAsync(h.pins.hasPin), isFalse);
    expect(switchValue(t, 'lock-enable'), isFalse);
  });

  testWidgets('enabling sets a PIN, turns the lock on, does not lock yet', (
    t,
  ) async {
    final h = await openLock(t);
    await t.tap(find.byKey(const Key('lock-enable')));
    await settle(t);
    await enterPin(t, '2580', prefix: 'pin-setup');
    await enterPin(t, '2580', prefix: 'pin-setup');
    expect((await current(t, h)).lockEnabled, isTrue);
    expect(await t.runAsync(() => h.pins.verify('2580')), isTrue);
    expect(switchValue(t, 'lock-enable'), isTrue);
    expect(find.byKey(const Key('lock-change')), findsOneWidget);
    // Zaklep se ne vklopi takoj, šele ob naslednjem prehodu v ozadje.
    expect(find.byType(LockScreen), findsNothing);
    for (final state in [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]) {
      t.binding.handleAppLifecycleStateChanged(state);
    }
    await t.pumpAndSettle();
    expect(find.byType(LockScreen), findsOneWidget);
  });

  testWidgets('cancelling PIN setup keeps the lock off', (t) async {
    final h = await openLock(t);
    await t.tap(find.byKey(const Key('lock-enable')));
    await settle(t);
    await t.tap(find.byKey(const Key('pin-setup-cancel')));
    await settle(t);
    expect((await current(t, h)).lockEnabled, isFalse);
    expect(switchValue(t, 'lock-enable'), isFalse);
  });

  testWidgets('disabling with a wrong PIN stays on; right PIN turns off', (
    t,
  ) async {
    final h = await openLock(
      t,
      settings: _locked.copyWith(biometricUnlock: true),
      pin: '2580',
    );
    await t.tap(find.byKey(const Key('lock-enable')));
    await settle(t);
    expect(find.text('Vpiši trenutni PIN'), findsOneWidget);
    await enterPin(t, '1111', prefix: 'pin-current');
    expect(find.text('Napačen PIN.'), findsOneWidget);
    expect(find.text('Vpiši trenutni PIN'), findsOneWidget);
    expect((await current(t, h)).lockEnabled, isTrue);

    await enterPin(t, '2580', prefix: 'pin-current');
    expect(find.text('Vpiši trenutni PIN'), findsNothing);
    final s = await current(t, h);
    expect(s.lockEnabled, isFalse);
    expect(s.biometricUnlock, isFalse);
    expect(await t.runAsync(h.pins.hasPin), isFalse);
    expect(switchValue(t, 'lock-enable'), isFalse);
    expect(find.byKey(const Key('lock-change')), findsNothing);
  });

  testWidgets('cancelling the current-PIN sheet keeps the lock on', (t) async {
    final h = await openLock(t, settings: _locked, pin: '2580');
    await t.tap(find.byKey(const Key('lock-enable')));
    await settle(t);
    await t.tap(find.byKey(const Key('pin-current-cancel')));
    await settle(t);
    expect((await current(t, h)).lockEnabled, isTrue);
    expect(await t.runAsync(h.pins.hasPin), isTrue);
  });

  testWidgets('disabling still turns the lock off when clearing fails', (
    t,
  ) async {
    final h = await openLock(
      t,
      settings: _locked.copyWith(biometricUnlock: true),
      pin: '2580',
      pins: _ClearFailsPinStore(),
    );
    await t.tap(find.byKey(const Key('lock-enable')));
    await settle(t);
    await enterPin(t, '2580', prefix: 'pin-current');
    final s = await current(t, h);
    expect(s.lockEnabled, isFalse);
    expect(s.biometricUnlock, isFalse);
    expect(find.text('Nekaj ni uspelo. Poskusi znova.'), findsNothing);
    expect(switchValue(t, 'lock-enable'), isFalse);
  });

  testWidgets('change PIN asks for the current PIN, then a new one', (t) async {
    final h = await openLock(t, settings: _locked, pin: '2580');
    await t.tap(find.byKey(const Key('lock-change')));
    await settle(t);
    await enterPin(t, '9999', prefix: 'pin-current');
    expect(find.text('Napačen PIN.'), findsOneWidget);
    expect(find.byKey(const Key('pin-setup-1')), findsNothing);
    await enterPin(t, '2580', prefix: 'pin-current');
    await enterPin(t, '1357', prefix: 'pin-setup');
    await enterPin(t, '1357', prefix: 'pin-setup');
    expect(await t.runAsync(() => h.pins.verify('1357')), isTrue);
    expect(await t.runAsync(() => h.pins.verify('2580')), isFalse);
    expect((await current(t, h)).lockEnabled, isTrue);
  });

  testWidgets('storage error in the current-PIN sheet shows errGeneric', (
    t,
  ) async {
    final h = await openLock(t, settings: _locked, pin: '2580');
    await t.tap(find.byKey(const Key('lock-change')));
    await settle(t);
    h.pins.error = StateError('keystore');
    await enterPin(t, '2580', prefix: 'pin-current');
    expect(find.text('Nekaj ni uspelo. Poskusi znova.'), findsOneWidget);
    expect(find.byKey(const Key('pin-setup-1')), findsNothing);
  });

  testWidgets('biometric toggle only with biometrics available', (t) async {
    await openLock(t, settings: _locked, pin: '2580');
    expect(find.byKey(const Key('lock-bio')), findsNothing);
  });

  testWidgets('enabling biometrics requires a successful biometric check', (
    t,
  ) async {
    final h = await openLock(
      t,
      settings: _locked,
      pin: '2580',
      biometrics: true,
    );
    expect(find.text('Odklep z biometrijo'), findsOneWidget);
    h.auth.nextResult = false;
    await t.tap(find.byKey(const Key('lock-bio')));
    await settle(t);
    expect(h.auth.calls, 1);
    expect(h.auth.lastBiometricOnly, isTrue);
    expect(h.auth.lastStrings?.title, 'Odklep Ritem');
    expect(h.auth.lastStrings?.cancel, 'Prekliči');
    expect((await current(t, h)).biometricUnlock, isFalse);
    expect(switchValue(t, 'lock-bio'), isFalse);

    h.auth.nextResult = true;
    await t.tap(find.byKey(const Key('lock-bio')));
    await settle(t);
    expect((await current(t, h)).biometricUnlock, isTrue);
    expect(switchValue(t, 'lock-bio'), isTrue);

    // Izklop brez potrditve.
    await t.tap(find.byKey(const Key('lock-bio')));
    await settle(t);
    expect(h.auth.calls, 2);
    expect((await current(t, h)).biometricUnlock, isFalse);
  });

  testWidgets('background during the biometric check does not lock', (t) async {
    final auth = _CallbackAuthenticator();
    final h = await openLock(
      t,
      settings: _locked,
      pin: '2580',
      auth: auth,
      biometrics: true,
    );
    auth.onAuthenticate = () {
      // Sistemski pogovor aplikacijo za hip pošlje v ozadje.
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
      t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    };
    await t.tap(find.byKey(const Key('lock-bio')));
    await settle(t);
    expect(h.auth.calls, 1);
    expect(find.byType(LockScreen), findsNothing);
    expect((await current(t, h)).biometricUnlock, isTrue);
  });

  testWidgets('settings row subtitle follows the lock state', (t) async {
    final h = await openLock(t);
    await t.tap(find.byKey(const Key('lock-enable')));
    await settle(t);
    await enterPin(t, '2580', prefix: 'pin-setup');
    await enterPin(t, '2580', prefix: 'pin-setup');
    expect((await current(t, h)).lockEnabled, isTrue);
    await t.tap(find.byType(BackButton));
    await settle(t);
    expect(
      find.descendant(
        of: find.byKey(const Key('set-lock')),
        matching: find.text('Vklopljen'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('large text: all rows fit without overflow', (t) async {
    await openLock(
      t,
      settings: _locked,
      pin: '2580',
      biometrics: true,
      textScale: 2,
    );
    expect(t.takeException(), isNull);
    expect(find.byKey(const Key('lock-bio')), findsOneWidget);
    await t.tap(find.byKey(const Key('lock-change')));
    await settle(t);
    expect(t.takeException(), isNull);
    expect(find.text('Vpiši trenutni PIN'), findsOneWidget);
  });
}

class _ClearFailsPinStore extends FakePinStore {
  @override
  Future<void> clear() async => throw StateError('keystore');
}

class _CallbackAuthenticator extends FakeAuthenticator {
  void Function()? onAuthenticate;

  @override
  Future<bool> authenticate({
    required AuthStrings strings,
    required bool biometricOnly,
  }) async {
    onAuthenticate?.call();
    return super.authenticate(strings: strings, biometricOnly: biometricOnly);
  }
}
