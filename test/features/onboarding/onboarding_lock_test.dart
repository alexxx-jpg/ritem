import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/features/lock/lock_controller.dart';
import 'package:ritem/features/lock/lock_gate.dart';
import 'package:ritem/features/lock/lock_screen.dart';

import '../../helpers.dart';
import 'reduce_motion.dart';

const _needsDeviceLock =
    'Za zaklep najprej nastavi kodo za odklep telefona. '
    'Tako lahko pozabljen PIN vedno ponastaviš.';

Future<void> tapText(WidgetTester t, String text) async {
  await t.ensureVisible(find.text(text));
  await t.pumpAndSettle();
  await t.tap(find.text(text));
  await t.pumpAndSettle();
}

Future<void> enterPin(WidgetTester t, String pin, String prefix) async {
  for (final d in pin.split('')) {
    await t.tap(find.byKey(Key('$prefix-$d')));
    await t.pump();
  }
  await t.tap(find.byKey(Key('$prefix-ok')));
  await settle(t);
}

Future<TestHarness> toLastStep(
  WidgetTester t, {
  bool deviceSecure = true,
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
    auth: FakeAuthenticator()..deviceSecure = deviceSecure,
  );
  await tapText(t, 'Classic');
  await tapText(t, 'Začni');
  for (var i = 0; i < 5; i++) {
    await tapText(t, 'Preskoči');
  }
  return h;
}

bool lockSwitch(WidgetTester t) => t
    .widget<Switch>(
      find.descendant(
        of: find.byKey(const Key('ob-lock')),
        matching: find.byType(Switch),
      ),
    )
    .value;

void main() {
  reduceMotionForWizardTests();

  testWidgets('step 7 lock: PIN, finish, locked on the next start', (t) async {
    final h = await toLastStep(t);
    expect(find.text('Zakleni s PIN-om'), findsOneWidget);
    expect(lockSwitch(t), isFalse);
    await t.tap(find.byKey(const Key('ob-lock')));
    await settle(t);
    await enterPin(t, '2580', 'pin-setup');
    await enterPin(t, '2580', 'pin-setup');
    expect(lockSwitch(t), isTrue);
    expect(await t.runAsync(() => h.pins.verify('2580')), isTrue);

    await tapText(t, 'Pripravljeno');
    await settle(t);
    final s = (await t.runAsync(h.settings.load))!;
    expect(s.onboardingDone, isTrue);
    expect(s.lockEnabled, isTrue);
    // Ob zaključku čarovnika se aplikacija ne zaklene takoj.
    expect(find.byType(LockScreen), findsNothing);

    // »Naslednji zagon«: LockController se ustvari znova.
    ProviderScope.containerOf(t.element(find.byType(LockGate)))
        .invalidate(lockControllerProvider);
    await t.pumpAndSettle();
    expect(find.byType(LockScreen), findsOneWidget);
    await enterPin(t, '2580', 'pin');
    expect(find.byType(LockScreen), findsNothing);
  });

  testWidgets('step 7 lock without a device lock explains and stays off', (
    t,
  ) async {
    final h = await toLastStep(t, deviceSecure: false);
    await t.tap(find.byKey(const Key('ob-lock')));
    await settle(t);
    expect(find.text(_needsDeviceLock), findsOneWidget);
    await tapText(t, 'Razumem');
    expect(lockSwitch(t), isFalse);
    await tapText(t, 'Pripravljeno');
    await settle(t);
    final s = (await t.runAsync(h.settings.load))!;
    expect(s.lockEnabled, isFalse);
    expect(await t.runAsync(h.pins.hasPin), isFalse);
  });

  testWidgets('step 7 lock: turning it off again clears the PIN', (t) async {
    final h = await toLastStep(t);
    await t.tap(find.byKey(const Key('ob-lock')));
    await settle(t);
    await enterPin(t, '2580', 'pin-setup');
    await enterPin(t, '2580', 'pin-setup');
    await t.tap(find.byKey(const Key('ob-lock')));
    await settle(t);
    expect(lockSwitch(t), isFalse);
    expect(await t.runAsync(h.pins.hasPin), isFalse);
    await tapText(t, 'Pripravljeno');
    await settle(t);
    expect((await t.runAsync(h.settings.load))!.lockEnabled, isFalse);
  });

  testWidgets('step 7 at large text has no overflow', (t) async {
    await toLastStep(t, textScale: 2);
    await t.ensureVisible(find.byKey(const Key('ob-lock')));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
    await t.tap(find.byKey(const Key('ob-lock')));
    await settle(t);
    expect(t.takeException(), isNull);
    expect(find.byKey(const Key('pin-setup-1')), findsOneWidget);
  });
}
