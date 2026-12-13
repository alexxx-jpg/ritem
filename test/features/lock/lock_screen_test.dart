import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/db/providers.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/core/model/user_settings.dart';
import 'package:ritem/features/lock/lock_controller.dart';
import 'package:ritem/features/lock/lock_gate.dart';
import 'package:ritem/features/lock/lock_screen.dart';

import '../../helpers.dart';

const _locked = UserSettings(onboardingDone: true, lockEnabled: true);

FakePinStore _pin([String pin = '2580']) => FakePinStore()..pin = pin;

Future<void> enterPin(
  WidgetTester t,
  String pin, {
  String prefix = 'pin',
}) async {
  for (final d in pin.split('')) {
    await t.tap(find.byKey(Key('$prefix-$d')));
    await t.pump();
  }
  await t.tap(find.byKey(Key('$prefix-ok')));
  await settle(t);
}

void lifecycle(WidgetTester t, List<AppLifecycleState> states) {
  for (final s in states) {
    t.binding.handleAppLifecycleStateChanged(s);
  }
}

void main() {
  testWidgets('locked at start: content built but hidden until correct PIN', (
    t,
  ) async {
    final semantics = t.ensureSemantics();
    await pumpTestApp(t, settings: _locked, pins: _pin());
    expect(find.byType(LockScreen), findsOneWidget);
    expect(find.text('Vpiši PIN'), findsOneWidget);
    expect(find.text('Danes', skipOffstage: false), findsWidgets);
    expect(find.semantics.byLabel(RegExp('Danes')), findsNothing);
    expect(find.semantics.byLabel('Vpiši PIN'), findsOneWidget);

    await enterPin(t, '2580');
    expect(find.byType(LockScreen), findsNothing);
    expect(find.semantics.byLabel(RegExp('Danes')), findsWidgets);
    semantics.dispose();
  });

  testWidgets('wrong PIN shows a message and clears the digits', (t) async {
    await pumpTestApp(t, settings: _locked, pins: _pin());
    await enterPin(t, '1111');
    expect(find.text('Napačen PIN.'), findsOneWidget);
    expect(find.byType(LockScreen), findsOneWidget);
    // Števke so pobrisane: potrditev ni mogoča brez novega vnosa.
    final ok = t.widget<InkWell>(find.byKey(const Key('pin-ok')));
    expect(ok.onTap, isNull);
  });

  testWidgets('inactive keeps it unlocked; hidden/paused lock it', (t) async {
    await pumpTestApp(t, settings: _locked, pins: _pin());
    await enterPin(t, '2580');
    expect(find.byType(LockScreen), findsNothing);

    lifecycle(t, [AppLifecycleState.inactive]);
    await t.pumpAndSettle();
    expect(find.byType(LockScreen), findsNothing);

    lifecycle(t, [
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    await t.pumpAndSettle();
    expect(find.byType(LockScreen), findsOneWidget);
  });

  testWidgets('system back while locked does not reach the app', (t) async {
    t.view.physicalSize = const Size(1080, 3600);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await pumpTestApp(t, settings: _locked, pins: _pin());
    await enterPin(t, '2580');
    await t.tap(find.text('Nastavitve'));
    await settle(t);
    await t.tap(find.byKey(const Key('set-profile')));
    await settle(t);
    expect(find.byType(BackButton), findsOneWidget);

    lifecycle(t, [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    await t.pumpAndSettle();
    expect(find.byType(LockScreen), findsOneWidget);

    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.byType(LockScreen), findsOneWidget);
    await enterPin(t, '2580');
    expect(find.byType(BackButton), findsOneWidget);
  });

  testWidgets('system back cannot dismiss the forced PIN sheet', (t) async {
    await pumpTestApp(t, settings: _locked, pins: _pin());
    await t.tap(find.byKey(const Key('pin-forgot')));
    await settle(t);
    await t.binding.handlePopRoute();
    await t.pumpAndSettle();
    expect(find.text('Izberi PIN (4–8 številk)'), findsOneWidget);
    expect(find.byType(LockScreen), findsOneWidget);
  });

  testWidgets('runUnguarded keeps it unlocked through paused', (t) async {
    await pumpTestApp(t, settings: _locked, pins: _pin());
    await enterPin(t, '2580');
    final container = ProviderScope.containerOf(
      t.element(find.byType(LockGate)),
    );
    final dialog = Completer<void>();
    final run = container
        .read(lockControllerProvider.notifier)
        .runUnguarded(() => dialog.future);
    lifecycle(t, [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    dialog.complete();
    await run;
    await t.pumpAndSettle();
    expect(find.byType(LockScreen), findsNothing);
  });

  testWidgets('five wrong PINs lock out for 30 s', (t) async {
    final h = await pumpTestApp(t, settings: _locked, pins: _pin());
    for (var i = 0; i < 5; i++) {
      await enterPin(t, '0000');
    }
    expect(
      find.text('Preveč poskusov. Poskusi znova čez 30 s.'),
      findsOneWidget,
    );
    await enterPin(t, '2580');
    expect(find.byType(LockScreen), findsOneWidget);
    expect(find.textContaining('Preveč poskusov.'), findsOneWidget);

    h.clock.time = h.clock.time.add(const Duration(seconds: 30));
    await settle(t);
    await enterPin(t, '2580');
    expect(find.byType(LockScreen), findsNothing);
  });

  testWidgets('forgot PIN: device check, new PIN, data untouched', (t) async {
    final h = await pumpTestApp(
      t,
      settings: _locked,
      pins: _pin(),
      periods: [const Period(start: Day(2026, 11, 28), end: Day(2026, 12, 2))],
    );
    await t.runAsync(
      () => h.logs.toggle(const Day(2026, 12, 1), LogCategory.pain, 'cramps'),
    );
    await settle(t);
    Future<(List<Period>, int)> snapshot() async {
      late List<Period> periods;
      late int logs;
      await t.runAsync(() async {
        periods = await h.periods.watchAll().first;
        logs = (await h.logs.watchAll().first).length;
      });
      return (periods, logs);
    }

    final before = await snapshot();
    expect(before.$2, 1);

    await t.tap(find.byKey(const Key('pin-forgot')));
    await settle(t);
    expect(h.auth.calls, 1);
    expect(h.auth.lastBiometricOnly, isFalse);
    expect(
      h.auth.lastStrings?.reason,
      'Potrdi, da si lastnica telefona, in nastavi nov PIN.',
    );
    expect(h.auth.lastStrings?.title, 'Odklep Ritem');
    expect(find.text('Izberi PIN (4–8 številk)'), findsOneWidget);
    expect(find.text('Prekliči'), findsNothing);

    // Neujemanje vrne na prvi korak.
    await enterPin(t, '1111', prefix: 'pin-setup');
    expect(find.text('Ponovi PIN'), findsOneWidget);
    await enterPin(t, '2222', prefix: 'pin-setup');
    expect(find.text('PIN-a se ne ujemata.'), findsOneWidget);
    expect(find.text('Izberi PIN (4–8 številk)'), findsOneWidget);

    await enterPin(t, '1111', prefix: 'pin-setup');
    await enterPin(t, '1111', prefix: 'pin-setup');
    expect(find.byType(LockScreen), findsNothing);
    expect(await h.pins.verify('1111'), isTrue);
    expect(await h.pins.verify('2580'), isFalse);

    final after = await snapshot();
    expect(after.$1, before.$1);
    expect(after.$2, before.$2);
  });

  testWidgets('forgot PIN: failed device check stays locked', (t) async {
    final h = await pumpTestApp(t, settings: _locked, pins: _pin());
    h.auth.nextResult = false;
    await t.tap(find.byKey(const Key('pin-forgot')));
    await settle(t);
    expect(h.auth.calls, 1);
    expect(find.text('Izberi PIN (4–8 številk)'), findsNothing);
    expect(find.byType(LockScreen), findsOneWidget);
    expect(await h.pins.verify('2580'), isTrue);
  });

  testWidgets('biometrics are offered automatically and unlock', (t) async {
    final auth = FakeAuthenticator()
      ..biometrics = true
      ..nextResult = true;
    await pumpTestApp(
      t,
      settings: _locked.copyWith(biometricUnlock: true),
      pins: _pin(),
      auth: auth,
    );
    expect(auth.calls, 1);
    expect(auth.lastBiometricOnly, isTrue);
    expect(auth.lastStrings, (
      reason: 'Odkleni Ritem',
      title: 'Odklep Ritem',
      hint: 'Potrdi svojo identiteto',
      cancel: 'Prekliči',
    ));
    expect(find.byType(LockScreen), findsNothing);
  });

  testWidgets('failed automatic biometrics leave the button to retry', (
    t,
  ) async {
    final auth = FakeAuthenticator()
      ..biometrics = true
      ..nextResult = false;
    await pumpTestApp(
      t,
      settings: _locked.copyWith(biometricUnlock: true),
      pins: _pin(),
      auth: auth,
    );
    expect(auth.calls, 1);
    expect(find.byType(LockScreen), findsOneWidget);
    expect(find.byTooltip('Odkleni z biometrijo'), findsOneWidget);

    auth.nextResult = true;
    await t.tap(find.byKey(const Key('pin-bio')));
    await settle(t);
    expect(auth.calls, 2);
    expect(find.byType(LockScreen), findsNothing);
  });

  testWidgets('no biometric button when biometric unlock is off', (t) async {
    final auth = FakeAuthenticator()..biometrics = true;
    await pumpTestApp(t, settings: _locked, pins: _pin(), auth: auth);
    expect(find.byKey(const Key('pin-bio')), findsNothing);
    expect(auth.calls, 0);
  });

  testWidgets('keypad digits are labelled buttons', (t) async {
    final semantics = t.ensureSemantics();
    await pumpTestApp(t, settings: _locked, pins: _pin());
    expect(
      t.getSemantics(find.byKey(const Key('pin-7'))),
      isSemantics(
        label: '7',
        isButton: true,
        isEnabled: true,
        hasEnabledState: true,
        hasTapAction: true,
      ),
    );
    expect(find.semantics.byLabel('Izbriši števko'), findsOneWidget);
    expect(find.semantics.byLabel('Potrdi'), findsOneWidget);
    semantics.dispose();
  });

  testWidgets('no exceptions with textScaler 2.0 on a phone', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final auth = FakeAuthenticator()
      ..biometrics = true
      ..nextResult = false;
    await pumpTestApp(
      t,
      settings: _locked.copyWith(biometricUnlock: true),
      pins: _pin(),
      auth: auth,
    );
    expect(t.takeException(), isNull);
    await t.ensureVisible(find.byKey(const Key('pin-forgot')));
    await t.pumpAndSettle();
    await enterPin(t, '2580');
    expect(t.takeException(), isNull);
    expect(find.byType(LockScreen), findsNothing);
  });

  testWidgets('storage failure shows an error and keeps the screen usable', (
    t,
  ) async {
    final pins = _pin()..error = StateError('keystore unavailable');
    final h = await pumpTestApp(t, settings: _locked, pins: pins);
    await enterPin(t, '2580');
    expect(find.text('Nekaj ni uspelo. Poskusi znova.'), findsOneWidget);
    expect(find.byType(LockScreen), findsOneWidget);

    for (final d in '2580'.split('')) {
      await t.tap(find.byKey(Key('pin-$d')));
      await t.pump();
    }
    expect(t.widget<InkWell>(find.byKey(const Key('pin-ok'))).onTap, isNotNull);
    expect(
      t.widget<TextButton>(find.byKey(const Key('pin-forgot'))).onPressed,
      isNotNull,
    );

    pins.error = null;
    await t.tap(find.byKey(const Key('pin-ok')));
    await settle(t);
    expect(find.byType(LockScreen), findsNothing);
    expect(h.pins, same(pins));
  });

  testWidgets('content stays covered while settings are pending', (t) async {
    final semantics = t.ensureSemantics();
    final pending = StreamController<UserSettings>();
    addTearDown(pending.close);
    await pumpTestApp(
      t,
      settings: _locked,
      overrides: (_) => [
        settingsProvider.overrideWith((ref) => pending.stream),
      ],
    );
    final excluded = t.widget<ExcludeSemantics>(
      find
          .descendant(
            of: find.byType(LockGate),
            matching: find.byType(ExcludeSemantics),
          )
          .first,
    );
    expect(excluded.excluding, isTrue);
    expect(find.byType(LockScreen), findsNothing);
    expect(find.semantics.byLabel(RegExp('Danes')), findsNothing);

    pending.add(const UserSettings(onboardingDone: true));
    await settle(t);
    expect(find.byType(LockScreen), findsNothing);
    expect(find.semantics.byLabel(RegExp('Danes')), findsWidgets);
    semantics.dispose();
  });

  testWidgets('inactive paints a blank cover that does not lock', (t) async {
    final semantics = t.ensureSemantics();
    await pumpTestApp(t, settings: _locked, pins: _pin());
    await enterPin(t, '2580');
    expect(find.semantics.byLabel(RegExp('Danes')), findsWidgets);

    lifecycle(t, [AppLifecycleState.inactive]);
    await t.pump();
    expect(find.byKey(const Key('lock-inactive-cover')), findsOneWidget);
    expect(find.semantics.byLabel(RegExp('Danes')), findsNothing);
    expect(find.byType(LockScreen), findsNothing);

    lifecycle(t, [AppLifecycleState.resumed]);
    await t.pumpAndSettle();
    expect(find.byKey(const Key('lock-inactive-cover')), findsNothing);
    expect(find.semantics.byLabel(RegExp('Danes')), findsWidgets);
    expect(find.byType(LockScreen), findsNothing);

    lifecycle(t, [
      AppLifecycleState.inactive,
      AppLifecycleState.hidden,
      AppLifecycleState.paused,
    ]);
    await t.pump();
    expect(find.byType(LockScreen), findsOneWidget);
    lifecycle(t, [
      AppLifecycleState.hidden,
      AppLifecycleState.inactive,
      AppLifecycleState.resumed,
    ]);
    await t.pumpAndSettle();
    expect(find.byType(LockScreen), findsOneWidget);
    expect(find.byKey(const Key('lock-inactive-cover')), findsNothing);
    expect(find.semantics.byLabel(RegExp('Danes')), findsNothing);
    semantics.dispose();
  });

  testWidgets('with the lock off, inactive changes nothing', (t) async {
    final semantics = t.ensureSemantics();
    await pumpTestApp(t, settings: const UserSettings(onboardingDone: true));
    lifecycle(t, [AppLifecycleState.inactive]);
    await t.pump();
    expect(find.byKey(const Key('lock-inactive-cover')), findsNothing);
    expect(find.semantics.byLabel(RegExp('Danes')), findsWidgets);
    lifecycle(t, [AppLifecycleState.resumed]);
    await t.pumpAndSettle();
    semantics.dispose();
  });

  testWidgets('no cover on inactive during runUnguarded', (t) async {
    await pumpTestApp(t, settings: _locked, pins: _pin());
    await enterPin(t, '2580');
    final container = ProviderScope.containerOf(
      t.element(find.byType(LockGate)),
    );
    final dialog = Completer<void>();
    final run = container
        .read(lockControllerProvider.notifier)
        .runUnguarded(() => dialog.future);
    lifecycle(t, [AppLifecycleState.inactive]);
    await t.pump();
    expect(find.byKey(const Key('lock-inactive-cover')), findsNothing);
    lifecycle(t, [AppLifecycleState.resumed]);
    dialog.complete();
    await run;
    await t.pumpAndSettle();
  });

  testWidgets('PIN dots announce how many digits were entered', (t) async {
    final semantics = t.ensureSemantics();
    await pumpTestApp(t, settings: _locked, pins: _pin());
    expect(find.semantics.byLabel('Vnesenih 0 števk'), findsOneWidget);
    for (final (d, label) in [
      ('1', 'Vnesena 1 števka'),
      ('2', 'Vneseni 2 števki'),
      ('3', 'Vnesene 3 števke'),
      ('4', 'Vnesene 4 števke'),
      ('5', 'Vnesenih 5 števk'),
    ]) {
      await t.tap(find.byKey(Key('pin-$d')));
      await t.pump();
      expect(find.semantics.byLabel(label), findsOneWidget);
    }
    semantics.dispose();
  });

  testWidgets('English PIN dots label', (t) async {
    final semantics = t.ensureSemantics();
    await pumpTestApp(
      t,
      settings: _locked.copyWith(localeCode: 'en'),
      pins: _pin(),
    );
    expect(find.semantics.byLabel('0 digits entered'), findsOneWidget);
    await t.tap(find.byKey(const Key('pin-1')));
    await t.pump();
    expect(find.semantics.byLabel('1 digit entered'), findsOneWidget);
    semantics.dispose();
  });
}
