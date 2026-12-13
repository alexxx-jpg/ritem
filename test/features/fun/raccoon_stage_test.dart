import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/core/model/user_settings.dart';
import 'package:ritem/features/fun/raccoon/raccoon_frames.dart';
import 'package:ritem/features/fun/raccoon/raccoon_lines.dart';
import 'package:ritem/features/fun/raccoon/raccoon_motion.dart';
import 'package:ritem/features/fun/raccoon/raccoon_sprite.dart';
import 'package:ritem/features/fun/raccoon/raccoon_stage.dart';
import 'package:ritem/features/fun/scene/scene_rules.dart';
import 'package:ritem/l10n/app_localizations.dart';

import '../../fakes/fake_raccoon_frames.dart';
import '../../helpers.dart';

final _sl = lookupAppLocalizations(const Locale('sl'));

List<String> _lines(RaccoonReaction r, {bool outfit = true}) =>
    raccoonLines(_sl, r, outfit: outfit);

/// Vsi stavki rakunčka v slovenščini.
final _allLines = {
  for (final outfit in [true, false])
    for (final r in RaccoonReaction.values) ..._lines(r, outfit: outfit),
};

/// Najde enega od [lines] na zaslonu.
Finder _anyOf(Iterable<String> lines) => find.byWidgetPredicate(
  (w) => w is Text && lines.contains(w.data),
  description: 'one of $lines',
);

/// Zabeleži vsak gib, ki ga kdorkoli zahteva od krmilnika (tudi takrat, ko
/// ga »zmanjšaj gibanje« takoj zaključi).
List<RaccoonMotion> _record(RaccoonSpriteController c) {
  final seen = <RaccoonMotion>[];
  var handled = c.requests;
  c.addListener(() {
    if (c.requests == handled) return;
    handled = c.requests;
    seen.add(c.lastRequested!);
  });
  return seen;
}

Widget _host({
  required RaccoonScene scene,
  Season season = Season.winter,
  required RaccoonSpriteController controller,
  bool reduce = false,
}) {
  return ProviderScope(
    overrides: [raccoonFramesProvider.overrideWithValue(FakeRaccoonFrames())],
    child: MaterialApp(
      locale: const Locale('sl'),
      localizationsDelegates: const [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      supportedLocales: AppLocalizations.supportedLocales,
      home: Builder(
        builder: (context) => MediaQuery(
          data: MediaQuery.of(context).copyWith(disableAnimations: reduce),
          child: Scaffold(
            body: Align(
              alignment: Alignment.bottomCenter,
              child: Padding(
                padding: const EdgeInsets.only(bottom: 40),
                child: RaccoonStage(
                  scene: scene,
                  season: season,
                  controller: controller,
                ),
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

Future<void> _run(WidgetTester t, int ms) async {
  for (var i = 0; i < ms ~/ 50; i++) {
    await t.pump(const Duration(milliseconds: 50));
  }
}

/// Točka [nx], [ny] (0..1) na sličici rakunčka.
Offset _at(WidgetTester t, double nx, double ny) {
  final r = t.getRect(find.byType(RaccoonSprite));
  return Offset(r.left + nx * r.width, r.top + ny * r.height);
}

Offset _nose(WidgetTester t) => _at(t, 0.4315, 0.6205);
Offset _body(WidgetTester t) => _at(t, 0.45, 0.5);

void _reduceMotion(WidgetTester t) {
  t.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

const _seen = UserSettings(
  onboardingDone: true,
  style: VisualStyle.fun,
  fertileDisclaimerSeen: true,
);

Future<TestHarness> _pumpFun(
  WidgetTester t, {
  List<Period> periods = const [],
  UserSettings settings = _seen,
}) {
  _reduceMotion(t);
  return pumpTestApp(
    t,
    settings: settings,
    periods: periods,
    overrides: (_) => [
      raccoonFramesProvider.overrideWithValue(FakeRaccoonFrames()),
    ],
  );
}

RaccoonSpriteController _controllerOf(WidgetTester t) =>
    t.widget<RaccoonStage>(find.byType(RaccoonStage)).controller;

void main() {
  testWidgets('outdoor: tapping nose plays nose and shows a line', (t) async {
    final c = RaccoonSpriteController();
    addTearDown(c.dispose);
    await t.pumpWidget(_host(scene: RaccoonScene.outdoor, controller: c));
    await _run(t, 200);
    await t.tapAt(_nose(t));
    await t.pump();
    expect(c.playing, RaccoonMotion.nose);
    expect(_anyOf(_lines(RaccoonReaction.nose)), findsOneWidget);
    final said = t.takeAnnouncements().map((a) => a.message).toList();
    expect(said, hasLength(1));
    expect(_lines(RaccoonReaction.nose), contains(said.single));
    // Oblaček izgine po 1,8 s.
    await _run(t, 1700);
    expect(_anyOf(_allLines), findsOneWidget);
    await _run(t, 200);
    expect(_anyOf(_allLines), findsNothing);
  });

  testWidgets('outdoor: zones map to motions; outside zones is head', (
    t,
  ) async {
    final c = RaccoonSpriteController();
    addTearDown(c.dispose);
    final seen = _record(c);
    await t.pumpWidget(
      _host(scene: RaccoonScene.outdoor, season: Season.neutral, controller: c),
    );
    await _run(t, 200);
    // trebušček, rep, glava, izven con (spodnji levi kot)
    for (final (p, m, r) in [
      ((0.44, 0.85), RaccoonMotion.belly, RaccoonReaction.belly),
      ((0.70, 0.50), RaccoonMotion.tail, RaccoonReaction.tail),
      ((0.45, 0.30), RaccoonMotion.head, RaccoonReaction.head),
      ((0.05, 0.95), RaccoonMotion.head, RaccoonReaction.head),
    ]) {
      await t.tapAt(_at(t, p.$1, p.$2));
      await t.pump();
      expect(seen.last, m, reason: '$p');
      expect(_anyOf(_lines(r, outfit: false)), findsOneWidget, reason: '$p');
      // Nov oblaček zamenja starega: vedno le en.
      expect(_anyOf(_allLines), findsOneWidget, reason: '$p');
      await _run(t, 600);
    }
    await _run(t, 2000);
  });

  testWidgets('outdoor winter has snowball; neutral does not', (t) async {
    final sem = t.ensureSemantics();
    final c = RaccoonSpriteController();
    addTearDown(c.dispose);
    await t.pumpWidget(
      _host(scene: RaccoonScene.outdoor, season: Season.neutral, controller: c),
    );
    await _run(t, 200);
    expect(find.bySemanticsLabel('Vrzi kepo'), findsNothing);

    await t.pumpWidget(_host(scene: RaccoonScene.outdoor, controller: c));
    await _run(t, 200);
    expect(find.bySemanticsLabel('Vrzi kepo'), findsOneWidget);
    sem.dispose();
  });

  testWidgets('snowball flies, then hit and a snowball line', (t) async {
    final c = RaccoonSpriteController();
    addTearDown(c.dispose);
    final seen = _record(c);
    await t.pumpWidget(_host(scene: RaccoonScene.outdoor, controller: c));
    await _run(t, 200);
    await t.tap(find.byKey(const Key('snowball-button')));
    await t.pump();
    expect(find.byKey(const Key('snowball-flight')), findsOneWidget);
    expect(seen, isEmpty);
    expect(_anyOf(_allLines), findsNothing);
    await _run(t, 500);
    expect(find.byKey(const Key('snowball-flight')), findsNothing);
    expect(seen, [RaccoonMotion.hit]);
    expect(_anyOf(_lines(RaccoonReaction.snowball)), findsOneWidget);
    await _run(t, 2000);
  });

  testWidgets('reduce motion: line shows at once, snowball does not fly', (
    t,
  ) async {
    final c = RaccoonSpriteController();
    addTearDown(c.dispose);
    await t.pumpWidget(
      _host(scene: RaccoonScene.outdoor, controller: c, reduce: true),
    );
    await t.pumpAndSettle();
    await t.tapAt(_nose(t));
    await t.pump();
    expect(_anyOf(_lines(RaccoonReaction.nose)), findsOneWidget);
    expect(t.takeAnnouncements(), hasLength(1));
    await t.tap(find.byKey(const Key('snowball-button')));
    await t.pump();
    expect(find.byKey(const Key('snowball-flight')), findsNothing);
    expect(_anyOf(_lines(RaccoonReaction.snowball)), findsOneWidget);
    expect(t.takeAnnouncements(), hasLength(1));
    await t.pumpAndSettle();
    expect(t.binding.hasScheduledFrame, isFalse);
    await t.pump(const Duration(seconds: 2));
    expect(_anyOf(_allLines), findsNothing);
  });

  testWidgets('homeCalm: tap only sips, no bubble, no snowball', (t) async {
    final sem = t.ensureSemantics();
    final c = RaccoonSpriteController();
    addTearDown(c.dispose);
    final seen = _record(c);
    await t.pumpWidget(_host(scene: RaccoonScene.homeCalm, controller: c));
    await _run(t, 200);
    expect(find.bySemanticsLabel('Vrzi kepo'), findsNothing);
    for (final p in [_nose(t), _body(t), _at(t, 0.7, 0.5)]) {
      await t.tapAt(p);
      await t.pump();
      expect(c.playing, RaccoonMotion.bedSip);
      expect(_anyOf(_allLines), findsNothing);
      await _run(t, 600);
    }
    c.celebrate();
    await t.pump();
    expect(_anyOf(_allLines), findsNothing);
    expect(seen.toSet(), {RaccoonMotion.bedSip});
    expect(t.takeAnnouncements(), isEmpty);
    sem.dispose();
    await _run(t, 600);
  });

  testWidgets('homeCozy: taps alternate sip and wave with calm lines', (
    t,
  ) async {
    final sem = t.ensureSemantics();
    final c = RaccoonSpriteController();
    addTearDown(c.dispose);
    final seen = _record(c);
    await t.pumpWidget(_host(scene: RaccoonScene.homeCozy, controller: c));
    await _run(t, 200);
    expect(find.bySemanticsLabel('Vrzi kepo'), findsNothing);
    for (var i = 0; i < 4; i++) {
      await t.tapAt(_body(t));
      await t.pump();
      expect(_anyOf(_lines(RaccoonReaction.cozyTap)), findsOneWidget);
      await _run(t, 600);
    }
    expect(seen, [
      RaccoonMotion.cozySip,
      RaccoonMotion.cozyWave,
      RaccoonMotion.cozySip,
      RaccoonMotion.cozyWave,
    ]);
    seen.clear();
    c.celebrate();
    await t.pump();
    expect(seen, [RaccoonMotion.cozySip]);
    expect(_anyOf(_lines(RaccoonReaction.cozyLogged)), findsOneWidget);
    sem.dispose();
    await _run(t, 2000);
  });

  testWidgets('outdoor celebrate hops with a logged line', (t) async {
    final c = RaccoonSpriteController();
    addTearDown(c.dispose);
    await t.pumpWidget(_host(scene: RaccoonScene.outdoor, controller: c));
    await _run(t, 200);
    c.celebrate();
    await t.pump();
    expect(c.playing, RaccoonMotion.hop);
    expect(_anyOf(_lines(RaccoonReaction.logged)), findsOneWidget);
    await _run(t, 2000);
  });

  testWidgets('a celebration from before the stage existed is not replayed', (
    t,
  ) async {
    final c = RaccoonSpriteController()..celebrate();
    addTearDown(c.dispose);
    await t.pumpWidget(_host(scene: RaccoonScene.outdoor, controller: c));
    await _run(t, 200);
    expect(c.playing, isNull);
    expect(_anyOf(_allLines), findsNothing);
  });

  testWidgets('raccoon semantics: label and pet action', (t) async {
    final sem = t.ensureSemantics();
    final c = RaccoonSpriteController();
    addTearDown(c.dispose);
    await t.pumpWidget(
      _host(scene: RaccoonScene.outdoor, season: Season.neutral, controller: c),
    );
    await _run(t, 200);
    expect(
      t.getSemantics(find.bySemanticsLabel('Rakunček')),
      isSemantics(
        label: 'Rakunček',
        isButton: true,
        hasTapAction: true,
        onTapHint: 'Pobožaj',
      ),
    );
    t.semantics.tap(find.semantics.byLabel('Rakunček'));
    await t.pump();
    expect(c.playing, RaccoonMotion.head);
    expect(_anyOf(_lines(RaccoonReaction.head, outfit: false)), findsOneWidget);
    sem.dispose();
    await _run(t, 2000);
  });

  testWidgets('Late on Today: tap gives no line', (t) async {
    await _pumpFun(
      t,
      settings: _seen.copyWith(regularity: Regularity.mostly),
      periods: const [Period(start: Day(2026, 11, 1), end: Day(2026, 11, 5))],
    );
    final seen = _record(_controllerOf(t));
    await t.tapAt(_body(t));
    await t.pumpAndSettle();
    expect(seen, [RaccoonMotion.bedSip]);
    expect(_anyOf(_allLines), findsNothing);
  });

  testWidgets(
    'saving an entry from Today celebrates; closing without changes does not',
    (t) async {
      await _pumpFun(t);
      final seen = _record(_controllerOf(t));

      await t.tap(find.text('Zabeleži dan'));
      await settle(t);
      await t.tapAt(const Offset(20, 20));
      await settle(t);
      expect(seen, isEmpty);
      expect(_anyOf(_allLines), findsNothing);

      await t.tap(find.text('Zabeleži dan'));
      await settle(t);
      await t.tap(find.text('Krči'));
      await settle(t);
      expect(seen, isEmpty, reason: 'only after the sheet closes');
      await t.tapAt(const Offset(20, 20));
      await settle(t);
      expect(seen, [RaccoonMotion.hop]);
      expect(_anyOf(_lines(RaccoonReaction.logged)), findsOneWidget);
    },
  );

  testWidgets('homeCozy saving an entry sips, never hops', (t) async {
    await _pumpFun(t, periods: const [Period(start: Day(2026, 12, 6))]);
    final seen = _record(_controllerOf(t));
    await t.tap(find.text('Zabeleži dan'));
    await settle(t);
    await t.tap(find.text('Krči'));
    await settle(t);
    await t.tapAt(const Offset(20, 20));
    await settle(t);
    expect(seen, [RaccoonMotion.cozySip]);
    expect(_anyOf(_lines(RaccoonReaction.cozyLogged)), findsOneWidget);
  });

  testWidgets('Fun Today: raccoon semantics are reachable and Pobožaj works', (
    t,
  ) async {
    final sem = t.ensureSemantics();
    await _pumpFun(t);
    expect(find.bySemanticsLabel('Rakunček'), findsOneWidget);
    expect(
      t.getSemantics(find.bySemanticsLabel('Rakunček')),
      isSemantics(isButton: true, hasTapAction: true, onTapHint: 'Pobožaj'),
    );
    final seen = _record(_controllerOf(t));
    t.semantics.tap(find.semantics.byLabel('Rakunček'));
    await t.pump();
    expect(seen, [RaccoonMotion.head]);
    expect(_anyOf(_lines(RaccoonReaction.head)), findsOneWidget);
    sem.dispose();
  });

  testWidgets('logging a sad mood turns calm: sip only, no line, no hop', (
    t,
  ) async {
    await _pumpFun(t);
    final seen = _record(_controllerOf(t));
    await t.tap(find.text('Zabeleži dan'));
    await settle(t);
    await t.ensureVisible(find.text('Žalostno'));
    await settle(t);
    await t.tap(find.text('Žalostno'));
    await settle(t);
    t.takeAnnouncements();
    await t.tapAt(const Offset(20, 20));
    await settle(t);
    expect(seen, [RaccoonMotion.bedSip]);
    expect(_anyOf(_allLines), findsNothing);
    expect(t.takeAnnouncements(), isEmpty);
  });

  testWidgets('bubble text scaling is capped at 1.5', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final c = RaccoonSpriteController();
    addTearDown(c.dispose);
    await t.pumpWidget(_host(scene: RaccoonScene.outdoor, controller: c));
    await _run(t, 200);
    await t.tapAt(_nose(t));
    await t.pump();
    final text = find.descendant(
      of: find.byType(RaccoonStage),
      matching: _anyOf(_allLines),
    );
    expect(text, findsOneWidget);
    expect(MediaQuery.textScalerOf(t.element(text)).scale(10), 15);
    expect(t.takeAnnouncements().single.message, t.widget<Text>(text).data);
    await _run(t, 2000);
  });
}
