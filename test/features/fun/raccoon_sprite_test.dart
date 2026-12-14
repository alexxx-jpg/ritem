import 'dart:async';
import 'dart:convert';
import 'dart:io';
import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/features/fun/raccoon/raccoon_frames.dart';
import 'package:ritem/features/fun/raccoon/raccoon_motion.dart';
import 'package:ritem/features/fun/raccoon/raccoon_sprite.dart';

import '../../fakes/fake_raccoon_frames.dart';

Widget host(
  FakeRaccoonFrames fake, {
  RaccoonMotion loop = RaccoonMotion.idle,
  bool outfit = true,
  required RaccoonSpriteController controller,
  void Function(RaccoonZone?)? onTapZone,
  void Function(RaccoonMotion)? onMotionEnd,
  bool reduce = false,
  bool tickers = true,
  Random? random,
  double dpr = 1,
  double width = 145,
  RaccoonMotion? preload,
}) {
  return ProviderScope(
    overrides: [raccoonFramesProvider.overrideWithValue(fake)],
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: MediaQuery(
        data: MediaQueryData(disableAnimations: reduce, devicePixelRatio: dpr),
        child: TickerMode(
          enabled: tickers,
          child: Align(
            alignment: Alignment.topLeft,
            child: RaccoonSprite(
              loop: loop,
              outfit: outfit,
              controller: controller,
              onTapZone: onTapZone,
              onMotionEnd: onMotionEnd,
              random: random,
              width: width,
              preload: preload,
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> run(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

void main() {
  testWidgets('plays the loop and returns to it after a played motion', (
    t,
  ) async {
    final fake = FakeRaccoonFrames();
    final c = RaccoonSpriteController();
    final ended = <RaccoonMotion>[];
    await t.pumpWidget(host(fake, controller: c, onMotionEnd: ended.add));
    await run(t, 200);
    c.play(RaccoonMotion.head);
    expect(c.playing, RaccoonMotion.head);
    await run(t, 600);
    expect(ended, [RaccoonMotion.head]);
    expect(c.playing, isNull);
    expect(t.takeException(), isNull);
  });

  testWidgets('tap maps to zones; nose wins over head', (t) async {
    final fake = FakeRaccoonFrames();
    final c = RaccoonSpriteController();
    final zones = <RaccoonZone?>[];
    await t.pumpWidget(host(fake, controller: c, onTapZone: zones.add));
    await run(t, 200);
    const w = 145.0;
    await t.tapAt(const Offset(0.4315 * w, 0.6205 * w));
    await t.tapAt(const Offset(0.02 * w, 0.02 * w));
    await t.tapAt(const Offset(0.3 * w, 0.3 * w));
    expect(zones, [RaccoonZone.nose, null, RaccoonZone.head]);
  });

  testWidgets('reduce motion: still frame, no ticker, motion ends at once', (
    t,
  ) async {
    final fake = FakeRaccoonFrames();
    final c = RaccoonSpriteController();
    final ended = <RaccoonMotion>[];
    await t.pumpWidget(
      host(fake, controller: c, reduce: true, onMotionEnd: ended.add),
    );
    await t.pumpAndSettle();
    expect(find.byType(RawImage), findsWidgets);
    c.play(RaccoonMotion.head);
    expect(ended, [RaccoonMotion.head]);
    expect(c.playing, isNull);
    await t.pump();
    expect(t.binding.transientCallbackCount, 0);
  });

  testWidgets('hidden tab (TickerMode false) stops frame changes', (t) async {
    final fake = FakeRaccoonFrames();
    final c = RaccoonSpriteController();
    await t.pumpWidget(host(fake, controller: c, tickers: false));
    await run(t, 200);
    final before = fake.loads;
    await t.pump(const Duration(seconds: 2));
    expect(fake.loads, before);
    expect(t.binding.transientCallbackCount, 0);
  });

  testWidgets('broken manifest renders an empty box without throwing', (
    t,
  ) async {
    final fake = FakeRaccoonFrames(failManifest: true);
    await t.pumpWidget(host(fake, controller: RaccoonSpriteController()));
    await run(t, 200);
    expect(t.takeException(), isNull);
    expect(find.byType(RawImage), findsNothing);
    expect(t.getSize(find.byType(RaccoonSprite)), const Size(145, 145));
  });

  testWidgets('outfit layer only when requested; loop swap does not throw', (
    t,
  ) async {
    final fake = FakeRaccoonFrames();
    final c = RaccoonSpriteController();
    await t.pumpWidget(host(fake, controller: c, outfit: false));
    await run(t, 200);
    expect(fake.requested.any((r) => r.endsWith('/outfit')), isFalse);
    await t.pumpWidget(host(fake, controller: c, outfit: true));
    await run(t, 200);
    expect(fake.requested.any((r) => r.endsWith('/outfit')), isTrue);
    await t.pumpWidget(
      host(fake, controller: c, outfit: true, loop: RaccoonMotion.bedIdle),
    );
    await run(t, 200);
    expect(t.takeException(), isNull);
    expect(fake.requested.last, startsWith('bedIdle/'));
  });

  testWidgets('idle blinks on its own within 3-6 s', (t) async {
    final fake = FakeRaccoonFrames();
    final ended = <RaccoonMotion>[];
    await t.pumpWidget(
      host(
        fake,
        controller: RaccoonSpriteController(),
        onMotionEnd: ended.add,
        random: Random(1),
      ),
    );
    await run(t, 2800);
    expect(fake.requested.any((r) => r.startsWith('blink/')), isFalse);
    await run(t, 3400);
    expect(fake.requested.any((r) => r.startsWith('blink/')), isTrue);
    expect(ended, isEmpty);
    expect(t.takeException(), isNull);
  });

  testWidgets('second blink reuses the cached extra motion', (t) async {
    final fake = FakeRaccoonFrames();
    await t.pumpWidget(
      host(fake, controller: RaccoonSpriteController(), random: Random(1)),
    );
    await run(t, 6200);
    final blinkLoads = fake.requested.where((r) => r.startsWith('blink/'));
    expect(blinkLoads, isNotEmpty);
    final n = blinkLoads.length;
    final loads = fake.loads;
    await run(t, 7000);
    expect(fake.loads, loads);
    expect(fake.requested.where((r) => r.startsWith('blink/')).length, n);
  });

  testWidgets('outfit change mid-motion clears playing and ends it', (t) async {
    final fake = FakeRaccoonFrames();
    final c = RaccoonSpriteController();
    final ended = <RaccoonMotion>[];
    await t.pumpWidget(host(fake, controller: c, onMotionEnd: ended.add));
    await run(t, 200);
    c.play(RaccoonMotion.head);
    await t.pumpWidget(
      host(fake, controller: c, outfit: false, onMotionEnd: ended.add),
    );
    await run(t, 300);
    expect(c.playing, isNull);
    expect(ended, [RaccoonMotion.head]);
    expect(t.takeException(), isNull);
  });

  testWidgets('cacheWidth is display width x dpr, capped at manifest size', (
    t,
  ) async {
    final fake = FakeRaccoonFrames();
    await t.pumpWidget(
      host(fake, controller: RaccoonSpriteController(), dpr: 2, width: 100),
    );
    await run(t, 200);
    expect(fake.cacheWidths.toSet(), {200});
    await t.pumpWidget(const SizedBox());

    final big = FakeRaccoonFrames();
    await t.pumpWidget(
      host(big, controller: RaccoonSpriteController(), dpr: 4, width: 145),
    );
    await run(t, 200);
    expect(big.cacheWidths, isNotEmpty);
    expect(big.cacheWidths.toSet(), {440});
  });

  testWidgets('body and outfit are flattened into one painted image', (
    t,
  ) async {
    final fake = FakeRaccoonFrames();
    await t.pumpWidget(host(fake, controller: RaccoonSpriteController()));
    await run(t, 200);
    expect(fake.requested.any((r) => r.endsWith('/outfit')), isTrue);
    expect(find.byType(RawImage), findsOneWidget);
    expect(
      find.ancestor(
        of: find.byType(RawImage),
        matching: find.byType(RepaintBoundary),
      ),
      findsWidgets,
    );
  });

  testWidgets('reduce motion decodes only the first loop frame', (t) async {
    final fake = FakeRaccoonFrames();
    final c = RaccoonSpriteController();
    await t.pumpWidget(host(fake, controller: c, reduce: true));
    await t.pumpAndSettle();
    expect(fake.indexed.toSet(), {'idle/body/0', 'idle/outfit/0'});
    // Ko se gibanje spet vklopi, se naloži cela zanka.
    await t.pumpWidget(host(fake, controller: c));
    await run(t, 300);
    expect(fake.indexed, contains('idle/body/2'));
    expect(t.takeException(), isNull);
  });

  testWidgets('blink does not evict the last user motion', (t) async {
    final fake = FakeRaccoonFrames();
    final c = RaccoonSpriteController();
    await t.pumpWidget(host(fake, controller: c, random: Random(1)));
    await run(t, 200);
    c.play(RaccoonMotion.head);
    await run(t, 600);
    expect(c.playing, isNull);
    await run(t, 7000);
    expect(fake.requested.any((r) => r.startsWith('blink/')), isTrue);
    final headLoads = fake.requested.where((r) => r.startsWith('head/')).length;
    c.play(RaccoonMotion.head);
    await run(t, 600);
    expect(
      fake.requested.where((r) => r.startsWith('head/')).length,
      headLoads,
    );
  });

  testWidgets('play() before the manifest loads plays once it is loaded', (
    t,
  ) async {
    final gate = Completer<void>();
    final fake = FakeRaccoonFrames(manifestGate: gate);
    final c = RaccoonSpriteController();
    final ended = <RaccoonMotion>[];
    await t.pumpWidget(host(fake, controller: c, onMotionEnd: ended.add));
    await t.pump();
    c.play(RaccoonMotion.head);
    gate.complete();
    await run(t, 800);
    expect(fake.requested.any((r) => r.startsWith('head/')), isTrue);
    expect(ended, [RaccoonMotion.head]);
    expect(c.playing, isNull);
  });

  testWidgets('preload decodes a motion ahead of play', (t) async {
    final fake = FakeRaccoonFrames();
    final c = RaccoonSpriteController();
    await t.pumpWidget(host(fake, controller: c, preload: RaccoonMotion.hop));
    await run(t, 200);
    expect(fake.requested.any((r) => r.startsWith('hop/')), isTrue);
    final loads = fake.loads;
    c.play(RaccoonMotion.hop);
    await run(t, 400);
    expect(fake.loads, loads);
  });

  group('manifest', () {
    test('parses the real asset file', () {
      final json = jsonDecode(
        File('assets/raccoon/manifest.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final m = RaccoonManifest.fromJson(json);
      expect(m.motions.keys.toSet(), RaccoonMotion.values.toSet());
      expect(m.fps, 15);
      expect(m.motions[RaccoonMotion.idle]!.hasOutfit, isTrue);
      expect(m.motions[RaccoonMotion.bedIdle]!.hasOutfit, isFalse);
      expect(m.motions[RaccoonMotion.idle]!.pingPong, isTrue);
      expect(m.hitboxes.keys.toSet(), RaccoonZone.values.toSet());
    });

    test('zoneAt tests nose, belly, tail, head in that order', () {
      final json = jsonDecode(
        File('assets/raccoon/manifest.json').readAsStringSync(),
      ) as Map<String, dynamic>;
      final m = RaccoonManifest.fromJson(json);
      // nos leži znotraj glave
      expect(m.zoneAt(const Offset(0.43, 0.62)), RaccoonZone.nose);
      // trebuh in rep se prekrivata: trebuh prej
      expect(m.zoneAt(const Offset(0.53, 0.8)), RaccoonZone.belly);
      // rep in glava se prekrivata: rep prej
      expect(m.zoneAt(const Offset(0.7, 0.5)), RaccoonZone.tail);
      expect(m.zoneAt(const Offset(0.3, 0.3)), RaccoonZone.head);
      expect(m.zoneAt(const Offset(0.01, 0.01)), isNull);
    });
  });
}
