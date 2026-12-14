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

  group('motion on', () {
    Future<TestHarness> pumpLive(
      WidgetTester t, {
      FakeRaccoonFrames? frames,
    }) async {
      final h = await pumpTestApp(
        t,
        settleAfterPump: false,
        overrides: (_) => [
          raccoonFramesProvider.overrideWithValue(
            frames ?? FakeRaccoonFrames(),
          ),
        ],
      );
      await t.pump(const Duration(milliseconds: 300));
      return h;
    }

    Future<void> tapLive(WidgetTester t, Finder f) async {
      await t.tap(f);
      await t.pump(const Duration(milliseconds: 300));
    }

    testWidgets('step 1 sprite ticker stops after leaving step 1', (t) async {
      await pumpLive(t);
      await tapLive(t, find.byKey(const Key('style-fun')));
      await tapLive(t, find.text('Začni'));
      expect(find.text('Kako ti je ime?'), findsOneWidget);
      // Polje za ime ima utripajoč kurzor, zato gremo še en korak naprej.
      await tapLive(t, find.text('Preskoči'));
      expect(find.byType(RaccoonSprite), findsNothing);
      await t.pump(const Duration(seconds: 3));
      expect(t.binding.hasScheduledFrame, isFalse);
    });

    testWidgets('Fun hops first, then finishes', (t) async {
      final h = await pumpLive(t);
      await tapLive(t, find.byKey(const Key('style-fun')));
      await tapLive(t, find.text('Začni'));
      for (var i = 0; i < 5; i++) {
        await tapLive(t, find.text('Preskoči'));
      }
      final c = _controller(t);
      await t.tap(find.text('Pripravljeno'));
      await t.pump(const Duration(milliseconds: 50));
      expect(c.lastRequested, RaccoonMotion.hop);
      var s = (await t.runAsync(h.settings.load))!;
      expect(s.onboardingDone, isFalse, reason: 'hop plays before finish');
      await t.pump(const Duration(milliseconds: 700));
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await t.pump(const Duration(milliseconds: 100));
      s = (await t.runAsync(h.settings.load))!;
      expect(s.onboardingDone, isTrue);
    });

    testWidgets('last step decodes the hop before Done is tapped', (t) async {
      final frames = FakeRaccoonFrames();
      await pumpLive(t, frames: frames);
      await tapLive(t, find.byKey(const Key('style-fun')));
      await tapLive(t, find.text('Začni'));
      for (var i = 0; i < 5; i++) {
        await tapLive(t, find.text('Preskoči'));
      }
      expect(frames.requested.any((r) => r.startsWith('hop/')), isTrue);
      await t.pumpWidget(const SizedBox.shrink());
    });

    testWidgets('a full 1.2 s hop is not cut short', (t) async {
      final h = await pumpLive(
        t,
        frames: FakeRaccoonFrames(frameCounts: {RaccoonMotion.hop: 18}),
      );
      await tapLive(t, find.byKey(const Key('style-fun')));
      await tapLive(t, find.text('Začni'));
      for (var i = 0; i < 5; i++) {
        await tapLive(t, find.text('Preskoči'));
      }
      await t.tap(find.text('Pripravljeno'));
      for (var i = 0; i < 18; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await t.pump(const Duration(milliseconds: 50));
      var s = (await t.runAsync(h.settings.load))!;
      expect(s.onboardingDone, isFalse, reason: 'still hopping at 0.9 s');
      for (var i = 0; i < 10; i++) {
        await t.pump(const Duration(milliseconds: 50));
      }
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 100)),
      );
      await t.pump(const Duration(milliseconds: 100));
      s = (await t.runAsync(h.settings.load))!;
      expect(s.onboardingDone, isTrue);
    });

    testWidgets('leaving mid-hop leaves no pending timer', (t) async {
      await pumpLive(t);
      await tapLive(t, find.byKey(const Key('style-fun')));
      await tapLive(t, find.text('Začni'));
      for (var i = 0; i < 5; i++) {
        await tapLive(t, find.text('Preskoči'));
      }
      await t.tap(find.text('Pripravljeno'));
      await t.pump(const Duration(milliseconds: 50));
      await t.pumpWidget(const SizedBox.shrink());
      // Test se konča brez "Timer is still pending".
    });
  });

  testWidgets('reduce motion: Fun finishes at once, no pending timer', (
    t,
  ) async {
    final h = await _pump(t);
    await _tap(t, find.byKey(const Key('style-fun')));
    await _toEnd(t);
    await t.tap(find.text('Pripravljeno'));
    await t.pump();
    await settle(t);
    final s = (await t.runAsync(h.settings.load))!;
    expect(s.onboardingDone, isTrue);
  });
}
