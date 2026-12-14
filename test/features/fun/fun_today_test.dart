import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/core/model/user_settings.dart';
import 'package:ritem/core/theme/colors.dart';
import 'package:ritem/features/fun/fun_today.dart';
import 'package:ritem/features/fun/raccoon/raccoon_frames.dart';
import 'package:ritem/features/fun/raccoon/raccoon_motion.dart';
import 'package:ritem/features/fun/raccoon/raccoon_sprite.dart';
import 'package:ritem/features/fun/scene/fun_scene.dart';
import 'package:ritem/features/fun/scene/scene_rules.dart';
import 'package:ritem/features/log/log_sheet.dart';
import 'package:ritem/features/today/cycle_ring.dart';
import 'package:ritem/l10n/app_localizations.dart';

import '../../fakes/fake_raccoon_frames.dart';
import '../../helpers.dart';

const _fun = UserSettings(onboardingDone: true, style: VisualStyle.fun);
const _seen = UserSettings(
  onboardingDone: true,
  style: VisualStyle.fun,
  fertileDisclaimerSeen: true,
);
const _disclaimer = 'Ocena plodnih dni ni metoda preprečevanja nosečnosti.';
const _known = [Period(start: Day(2026, 11, 28), end: Day(2026, 12, 2))];

/// Brez »zmanjšaj gibanje« sneg in zanka rakunčka tečeta ves čas, zato se
/// `pumpAndSettle` nikoli ne konča. Večina testov zato gibanje izklopi.
void _reduceMotion(WidgetTester t) {
  t.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

Future<TestHarness> _pumpFun(
  WidgetTester t, {
  UserSettings settings = _seen,
  List<Period> periods = const [],
  DateTime? now,
}) {
  _reduceMotion(t);
  return pumpTestApp(
    t,
    settings: settings,
    periods: periods,
    now: now,
    overrides: (_) => [
      raccoonFramesProvider.overrideWithValue(FakeRaccoonFrames()),
    ],
  );
}

/// Celotna oznaka, ne le začetek.
Finder _semantics(String label) =>
    find.bySemanticsLabel(RegExp('^${RegExp.escape(label)}\$'));

void main() {
  testWidgets('Fun Today shows the same information and actions as Classic', (
    t,
  ) async {
    final sem = t.ensureSemantics();
    final cases =
        <
          ({
            UserSettings settings,
            List<Period> periods,
            String headline,
            String? accent,
            String? chip,
            List<String> extra,
            String button,
          })
        >[
          // Ena znana menstruacija: ocena ovulacije, poudarek »17 dni«.
          (
            settings: _seen.copyWith(
              name: 'Ana',
              regularity: Regularity.mostly,
            ),
            periods: _known,
            headline: 'Menstruacija čez 17 dni, dan cikla 12',
            accent: '17 dni',
            chip: 'Ocena ovulacije',
            extra: const ['sreda, 9. december · Dober večer, Ana'],
            button: 'Menstruacija se je začela',
          ),
          // InPeriod: dan cikla je že v napisu.
          (
            settings: _seen,
            periods: const [Period(start: Day(2026, 12, 6))],
            headline: '4. dan menstruacije',
            accent: '4. dan',
            chip: 'Menstruacija',
            extra: const ['menstruacije'],
            button: 'Menstruacija se je končala',
          ),
          // Late.
          (
            settings: _seen.copyWith(regularity: Regularity.mostly),
            periods: const [
              Period(start: Day(2026, 11, 1), end: Day(2026, 11, 5)),
            ],
            headline: 'Menstruacija zamuja 10 dni, dan cikla 39',
            accent: null,
            chip: null,
            extra: const [],
            button: 'Menstruacija se je začela',
          ),
          // Perimenopavza.
          (
            settings: _seen.copyWith(mode: LifeMode.perimenopause),
            periods: _known,
            headline:
                'Menstruacija pričakovana med 19. 12. in 2. 1. · groba ocena, '
                'dan cikla 12',
            accent: null,
            chip: null,
            extra: const ['11 dni od zadnje menstruacije'],
            button: 'Menstruacija se je začela',
          ),
          // Zanositev in ocena ovulacije: izjava o oceni.
          (
            settings: _seen.copyWith(
              mode: LifeMode.conceiving,
              regularity: Regularity.mostly,
            ),
            periods: _known,
            headline: 'Menstruacija čez 17 dni, dan cikla 12',
            accent: '17 dni',
            chip: 'Ocena ovulacije',
            extra: const [_disclaimer],
            button: 'Menstruacija se je začela',
          ),
        ];
    for (final c in cases) {
      await _pumpFun(t, settings: c.settings, periods: c.periods);
      expect(find.byType(FunTodayBody), findsOneWidget, reason: c.headline);
      expect(find.byType(CycleRing), findsNothing, reason: c.headline);
      // Dan cikla je vidna vrstica pod napisom, ne pripona oznake.
      final parts = c.headline.split(', dan cikla ');
      expect(_semantics(parts.first), findsOneWidget, reason: c.headline);
      if (parts.length == 2) {
        final day = 'dan cikla ${parts.last}';
        expect(find.text(day), findsOneWidget, reason: c.headline);
        expect(_semantics(day), findsOneWidget, reason: c.headline);
      } else {
        expect(find.textContaining('dan cikla'), findsNothing);
      }
      if (c.accent case final a?) {
        expect(find.text(a), findsOneWidget, reason: c.headline);
      } else {
        expect(
          find.text(c.headline.split(', dan cikla').first),
          findsOneWidget,
          reason: c.headline,
        );
      }
      if (c.chip case final chip?) {
        expect(find.text(chip), findsOneWidget, reason: c.headline);
      }
      for (final e in c.extra) {
        expect(find.text(e), findsOneWidget, reason: e);
      }
      expect(find.text('Zabeleži dan'), findsOneWidget);
      expect(find.text(c.button), findsOneWidget, reason: c.headline);
      await t.pumpWidget(const SizedBox.shrink());
    }
    sem.dispose();
  });

  testWidgets('predictions off: cycle day is the main visible line', (t) async {
    final sem = t.ensureSemantics();
    await _pumpFun(
      t,
      settings: _seen.copyWith(showPredictions: false),
      periods: _known,
    );
    expect(find.text('dan cikla 12'), findsOneWidget);
    expect(_semantics('dan cikla 12'), findsOneWidget);
    sem.dispose();
  });

  testWidgets('suffix accent: the rest reads above the big accent', (t) async {
    await _pumpFun(
      t,
      settings: _seen.copyWith(regularity: Regularity.mostly),
      periods: _known,
    );
    final rest = t.getTopLeft(find.text('Menstruacija čez')).dy;
    final accent = t.getTopLeft(find.text('17 dni')).dy;
    final day = t.getTopLeft(find.text('dan cikla 12')).dy;
    final chip = t.getTopLeft(find.text('Ocena ovulacije')).dy;
    expect(rest, lessThan(accent));
    expect(accent, lessThan(day));
    expect(day, lessThan(chip));
  });

  test('splitFunHeadline keeps a prefix accent first', () {
    expect(splitFunHeadline('Period in 6 days', '6 days'), (
      accent: '6 days',
      rest: 'Period in',
      accentFirst: false,
    ));
    expect(splitFunHeadline('6 days to go', '6 days'), (
      accent: '6 days',
      rest: 'to go',
      accentFirst: true,
    ));
    expect(splitFunHeadline('Late by 3 days', null), (
      accent: null,
      rest: 'Late by 3 days',
      accentFirst: true,
    ));
  });

  testWidgets('Fun Today asks for light status bar icons', (t) async {
    await _pumpFun(t);
    final region = t.widget<AnnotatedRegion<SystemUiOverlayStyle>>(
      find
          .descendant(
            of: find.byType(FunTodayBody),
            matching: find.byType(AnnotatedRegion<SystemUiOverlayStyle>),
          )
          .first,
    );
    expect(region.value, SystemUiOverlayStyle.light);
  });

  testWidgets('Fun shows the fertile disclaimer sheet once, like Classic', (
    t,
  ) async {
    await _pumpFun(
      t,
      settings: _fun.copyWith(regularity: Regularity.mostly),
      periods: _known,
    );
    expect(find.byType(FunTodayBody), findsOneWidget);
    expect(find.text(_disclaimer), findsOneWidget);
    expect(find.text('Razumem'), findsOneWidget);
  });

  testWidgets('Fun start/end button toggles a period', (t) async {
    final sem = t.ensureSemantics();
    await _pumpFun(t);
    await t.tap(find.text('Menstruacija se je začela'));
    await settle(t);
    expect(find.text('1. dan'), findsOneWidget);
    expect(find.text('menstruacije'), findsOneWidget);
    expect(_semantics('1. dan menstruacije'), findsOneWidget);
    sem.dispose();
    expect(find.text('Menstruacija se je končala'), findsOneWidget);
  });

  testWidgets('classic style still renders the ring', (t) async {
    await pumpTestApp(
      t,
      settings: const UserSettings(onboardingDone: true),
      periods: _known,
    );
    expect(find.byType(CycleRing), findsOneWidget);
    expect(find.byType(FunTodayBody), findsNothing);
  });

  testWidgets('large text: no overflow on Fun Today', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await _pumpFun(
      t,
      settings: _seen.copyWith(
        name: 'Ana',
        mode: LifeMode.conceiving,
        regularity: Regularity.mostly,
      ),
      periods: _known,
    );
    expect(t.takeException(), isNull);
    await t.scrollUntilVisible(
      find.text('Zabeleži dan'),
      100,
      scrollable: find
          .descendant(
            of: find.byType(FunTodayBody),
            matching: find.byType(Scrollable),
          )
          .first,
    );
    expect(find.text('Zabeleži dan').hitTestable(), findsOneWidget);
    expect(t.takeException(), isNull);
  });

  testWidgets('season switches at midnight without restart', (t) async {
    final h = await _pumpFun(t, now: DateTime(2027, 2, 28, 23, 59, 58));
    expect(
      t.widget<FunSceneBackground>(find.byType(FunSceneBackground)).season,
      Season.winter,
    );
    expect(t.widget<RaccoonSprite>(find.byType(RaccoonSprite)).outfit, isTrue);
    h.clock.time = DateTime(2027, 3, 1, 0, 0, 1);
    await t.pump(const Duration(seconds: 3));
    await t.pump();
    expect(
      t.widget<FunSceneBackground>(find.byType(FunSceneBackground)).season,
      Season.neutral,
    );
    expect(t.widget<RaccoonSprite>(find.byType(RaccoonSprite)).outfit, isFalse);
  });

  testWidgets('scene follows status: Late shows bedIdle loop', (t) async {
    await _pumpFun(
      t,
      settings: _seen.copyWith(regularity: Regularity.mostly),
      periods: const [Period(start: Day(2026, 11, 1), end: Day(2026, 11, 5))],
    );
    final sprite = t.widget<RaccoonSprite>(find.byType(RaccoonSprite));
    expect(sprite.loop, RaccoonMotion.bedIdle);
    expect(sprite.outfit, isFalse);
    expect(sprite.width, 145);
    expect(
      t.widget<FunSceneBackground>(find.byType(FunSceneBackground)).scene,
      RaccoonScene.homeCalm,
    );
  });

  testWidgets('scene sky follows the clock hour', (t) async {
    await _pumpFun(t, now: DateTime(2026, 12, 9, 7));
    expect(
      t.widget<FunSceneBackground>(find.byType(FunSceneBackground)).sky,
      SkyTone.morning,
    );
  });

  testWidgets('week strip tap opens the log sheet for that day', (t) async {
    await _pumpFun(t);
    await t.tap(find.byKey(const Key('week-2026-12-08')));
    await t.pumpAndSettle();
    expect(find.byType(LogSheet), findsOneWidget);
    expect(
      t.widget<LogSheet>(find.byType(LogSheet)).day,
      const Day(2026, 12, 8),
    );
  });

  testWidgets('log button opens the log sheet for today', (t) async {
    await _pumpFun(t);
    await t.tap(find.text('Zabeleži dan'));
    await t.pumpAndSettle();
    expect(
      t.widget<LogSheet>(find.byType(LogSheet)).day,
      const Day(2026, 12, 9),
    );
  });

  testWidgets('reduce motion: Fun Today settles', (t) async {
    await _pumpFun(t, periods: _known);
    expect(find.byType(FunTodayBody), findsOneWidget);
    // Zima in zunaj: brez »zmanjšaj gibanje« bi sneg in zanka tekla.
    expect(
      t.widget<FunSceneBackground>(find.byType(FunSceneBackground)).season,
      Season.winter,
    );
    await t.pumpAndSettle();
    expect(t.binding.hasScheduledFrame, isFalse);
  });

  testWidgets('Fun headline contrast is AA', (t) async {
    for (final (pref, colors) in [
      (ThemePref.dark, RitemColors.dark),
      (ThemePref.light, RitemColors.light),
    ]) {
      // Poudarek (accentText) in podnapis.
      await _pumpFun(
        t,
        settings: _seen.copyWith(theme: pref, regularity: Regularity.mostly),
        periods: _known,
      );
      final accent = t.widget<Text>(find.text('17 dni')).style!;
      expect(accent.color, colors.accentText);
      expect(accent.fontSize, 28);
      expect(accent.fontWeight, FontWeight.w800);
      expect(
        contrastRatio(accent.color!, colors.background),
        greaterThanOrEqualTo(4.5),
      );
      final sub = t.widget<Text>(find.text('Menstruacija čez')).style!;
      expect(sub.color, colors.textSecondary);
      expect(sub.fontSize, 14);
      expect(
        contrastRatio(sub.color!, colors.background),
        greaterThanOrEqualTo(4.5),
      );
      await t.pumpWidget(const SizedBox.shrink());

      // Menstruacija (samo Fun): »4. dan« velik, »menstruacije« podnapis.
      await _pumpFun(
        t,
        settings: _seen.copyWith(theme: pref),
        periods: const [Period(start: Day(2026, 12, 6))],
      );
      final day = t.widget<Text>(find.text('4. dan')).style!;
      expect(day.color, colors.accentText);
      expect(day.fontSize, 28);
      expect(day.fontWeight, FontWeight.w800);
      final ofPeriod = t.widget<Text>(find.text('menstruacije')).style!;
      expect(ofPeriod.color, colors.textSecondary);
      expect(ofPeriod.fontSize, 14);
      expect(find.text('4. dan menstruacije'), findsNothing);
      await t.pumpWidget(const SizedBox.shrink());

      // Brez poudarka: celoten napis v barvi text.
      await _pumpFun(
        t,
        settings: _seen.copyWith(theme: pref, regularity: Regularity.mostly),
        periods: const [Period(start: Day(2026, 11, 1), end: Day(2026, 11, 5))],
      );
      final plain = t
          .widget<Text>(find.text('Menstruacija zamuja 10 dni'))
          .style!;
      expect(plain.color, colors.text);
      expect(plain.fontSize, 20);
      expect(plain.fontWeight, FontWeight.w700);
      expect(
        contrastRatio(plain.color!, colors.background),
        greaterThanOrEqualTo(4.5),
      );
      await t.pumpWidget(const SizedBox.shrink());
    }
  });

  test('period day accent and subtitle read naturally in sl and en', () {
    final sl = lookupAppLocalizations(const Locale('sl'));
    final en = lookupAppLocalizations(const Locale('en'));
    expect('${sl.periodDayAccent(4)} ${sl.periodDaySubtitle}', sl.periodDay(4));
    expect('${en.periodDayAccent(4)} ${en.periodDaySubtitle}', en.periodDay(4));
  });
}
