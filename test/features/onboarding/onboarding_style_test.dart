import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/features/fun/raccoon/raccoon_frames.dart';
import 'package:ritem/features/fun/raccoon/raccoon_motion.dart';
import 'package:ritem/features/fun/raccoon/raccoon_sprite.dart';

import '../../fakes/fake_raccoon_frames.dart';
import '../../helpers.dart';

Future<TestHarness> _pump(WidgetTester t) {
  t.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
  return pumpTestApp(
    t,
    overrides: (_) => [
      raccoonFramesProvider.overrideWithValue(FakeRaccoonFrames()),
    ],
  );
}

Future<void> _tap(WidgetTester t, Finder f) async {
  await t.ensureVisible(f);
  await t.pumpAndSettle();
  await t.tap(f);
  await t.pumpAndSettle();
}

Future<void> _tapText(WidgetTester t, String text) =>
    _tap(t, find.text(text).first);

FilledButton _start(WidgetTester t) =>
    t.widget<FilledButton>(find.widgetWithText(FilledButton, 'Začni'));

RaccoonSpriteController _controller(WidgetTester t) =>
    t.widget<RaccoonSprite>(find.byType(RaccoonSprite)).controller;

Future<void> _toEnd(WidgetTester t) async {
  await _tapText(t, 'Začni');
  for (var i = 0; i < 5; i++) {
    await _tapText(t, 'Preskoči');
  }
}

void main() {
  testWidgets('Start is disabled until a style is chosen', (t) async {
    await _pump(t);
    expect(_start(t).onPressed, isNull);
    await _tap(t, find.byKey(const Key('style-fun')));
    expect(_start(t).onPressed, isNotNull);
  });

  testWidgets('choosing Fun waves and is saved on finish', (t) async {
    final h = await _pump(t);
    await _tap(t, find.byKey(const Key('style-fun')));
    expect(_controller(t).lastRequested, RaccoonMotion.wave);
    await _toEnd(t);
    await _tapText(t, 'Pripravljeno');
    await settle(t);
    final s = (await t.runAsync(h.settings.load))!;
    expect(s.onboardingDone, isTrue);
    expect(s.style, VisualStyle.fun);
  });

  testWidgets('choosing Classic is saved on finish', (t) async {
    final h = await _pump(t);
    await _tap(t, find.byKey(const Key('style-classic')));
    await _toEnd(t);
    await _tapText(t, 'Pripravljeno');
    await settle(t);
    final s = (await t.runAsync(h.settings.load))!;
    expect(s.style, VisualStyle.classic);
  });

  testWidgets('last step shows a hopping raccoon only for Fun', (t) async {
    await _pump(t);
    await _tap(t, find.byKey(const Key('style-fun')));
    await _toEnd(t);
    expect(find.byType(RaccoonSprite), findsOneWidget);
    final c = _controller(t);
    await _tapText(t, 'Pripravljeno');
    expect(c.lastRequested, RaccoonMotion.hop);
  });

  testWidgets('last step has no raccoon for Classic', (t) async {
    await _pump(t);
    await _tap(t, find.byKey(const Key('style-classic')));
    await _toEnd(t);
    expect(find.byType(RaccoonSprite), findsNothing);
  });

  testWidgets('cards are selectable buttons with state', (t) async {
    final sem = t.ensureSemantics();
    await _pump(t);
    await _tap(t, find.byKey(const Key('style-classic')));
    expect(
      t.getSemantics(find.byKey(const Key('style-classic'))),
      isSemantics(isButton: true, isSelected: true, hasSelectedState: true),
    );
    sem.dispose();
  });

  testWidgets('style step at large text has no overflow', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = 2;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await _pump(t);
    expect(t.takeException(), isNull);
  });
}
