import 'package:flutter/rendering.dart' show RenderParagraph;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/core/model/user_settings.dart';
import 'package:ritem/core/theme/colors.dart';
import 'package:ritem/core/theme/theme.dart';
import 'package:ritem/features/fun/fun_palette.dart';
import 'package:ritem/features/fun/fun_today.dart';
import 'package:ritem/features/fun/quick_actions.dart';
import 'package:ritem/features/fun/raccoon/raccoon_frames.dart';
import 'package:ritem/features/fun/raccoon/raccoon_motion.dart';
import 'package:ritem/features/fun/raccoon/raccoon_sprite.dart';
import 'package:ritem/features/fun/raccoon/raccoon_stage.dart';
import 'package:ritem/features/log/log_sheet.dart';
import 'package:ritem/l10n/app_localizations.dart';

import '../../fakes/fake_raccoon_frames.dart';
import '../../helpers.dart';
import 'fun_test_utils.dart';

const _all = {
  LogCategory.flow,
  LogCategory.pain,
  LogCategory.mood,
  LogCategory.sex,
};

UserSettings _settings(Set<LogCategory> categories) => UserSettings(
  onboardingDone: true,
  style: VisualStyle.fun,
  fertileDisclaimerSeen: true,
  categories: categories,
);

Future<TestHarness> _pumpFun(
  WidgetTester t, {
  Set<LogCategory> categories = _all,
  List<Period> periods = const [],
}) => pumpFun(t, settings: _settings(categories), periods: periods);

Finder _quick(String label) =>
    find.descendant(of: find.byType(QuickActions), matching: find.text(label));

void main() {
  testWidgets('shows period, symptoms, sex, mood when sex and mood tracked', (
    t,
  ) async {
    await _pumpFun(t);
    expect(find.byType(QuickActions), findsOneWidget);
    for (final label in [
      'Začetek menstruacije',
      'Simptomi',
      'Spolnost',
      'Počutje',
    ]) {
      expect(_quick(label), findsOneWidget, reason: label);
    }
    // Velika gumba iz Classic v Fun nista več prisotna.
    expect(find.text('Zabeleži dan'), findsNothing);
    expect(find.text('Menstruacija se je začela'), findsNothing);
    expect(find.byType(FilledButton), findsNothing);
    expect(find.byType(OutlinedButton), findsNothing);
  });

  testWidgets('hides sex when not tracked', (t) async {
    final sem = t.ensureSemantics();
    await _pumpFun(
      t,
      categories: {LogCategory.flow, LogCategory.pain, LogCategory.mood},
    );
    expect(_quick('Spolnost'), findsNothing);
    expect(semanticsExact('Spolnost'), findsNothing);
    expect(_quick('Počutje'), findsOneWidget);
    sem.dispose();
  });

  testWidgets('hides mood when not tracked', (t) async {
    final sem = t.ensureSemantics();
    await _pumpFun(
      t,
      categories: {LogCategory.flow, LogCategory.pain, LogCategory.sex},
    );
    expect(_quick('Počutje'), findsNothing);
    expect(semanticsExact('Počutje'), findsNothing);
    expect(_quick('Spolnost'), findsOneWidget);
    sem.dispose();
  });

  testWidgets('period button runs startOrEnd', (t) async {
    final sem = t.ensureSemantics();
    await _pumpFun(t);
    expect(semanticsExact('Začetek menstruacije'), findsOneWidget);
    await t.tap(_quick('Začetek menstruacije'));
    await settle(t);
    expect(find.text('1. dan'), findsOneWidget);
    expect(semanticsExact('Konec menstruacije'), findsOneWidget);
    sem.dispose();
  });

  testWidgets('period button is disabled when startOrEnd is null', (t) async {
    final sem = t.ensureSemantics();
    final actions = TodayActions(
      openLog: () {},
      openLogFor: (_) {},
      openLogAt: (_) {},
      startOrEnd: null,
      startOrEndLabel: 'Menstruacija se je začela',
      periodOpen: false,
      raccoon: RaccoonSpriteController(),
    );
    await t.pumpWidget(
      MaterialApp(
        locale: const Locale('sl'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: AppLocalizations.supportedLocales,
        theme: buildTheme(Brightness.light),
        home: Scaffold(
          body: QuickActions(actions: actions, categories: _all),
        ),
      ),
    );
    expect(
      t.getSemantics(semanticsExact('Začetek menstruacije')),
      isSemantics(isButton: true, hasEnabledState: true, isEnabled: false),
    );
    sem.dispose();
  });

  testWidgets('sex opens the log sheet at sex, mood at mood, symptoms plain', (
    t,
  ) async {
    await _pumpFun(t);
    for (final (label, focus) in [
      ('Spolnost', LogCategory.sex),
      ('Počutje', LogCategory.mood),
      ('Simptomi', null),
    ]) {
      await t.tap(_quick(label));
      await settle(t);
      final sheet = t.widget<LogSheet>(find.byType(LogSheet));
      expect(sheet.focus, focus, reason: label);
      expect(sheet.day, const Day(2026, 12, 9), reason: label);
      await t.tapAt(const Offset(20, 20));
      await settle(t);
      expect(find.byType(LogSheet), findsNothing);
    }
  });

  testWidgets('logging via a quick action still celebrates', (t) async {
    await _pumpFun(t);
    final c = t.widget<RaccoonStage>(find.byType(RaccoonStage)).controller;
    final seen = recordMotions(c);

    await t.tap(_quick('Simptomi'));
    await settle(t);
    await t.tapAt(const Offset(20, 20));
    await settle(t);
    expect(seen, isEmpty, reason: 'closing without changes');

    await t.tap(_quick('Simptomi'));
    await settle(t);
    await t.tap(find.text('Krči'));
    await settle(t);
    expect(seen, isEmpty, reason: 'only after the sheet closes');
    await t.tapAt(const Offset(20, 20));
    await settle(t);
    expect(seen, [RaccoonMotion.hop]);
  });

  testWidgets('text scale 2.0 no overflow', (t) async {
    // Telefon 360 × 800: stolpec je ožji od »Menstruacija« pri 2.0.
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    for (final (periods, labels) in [
      (
        const <Period>[],
        ['Začetek menstruacije', 'Simptomi', 'Spolnost', 'Počutje'],
      ),
      (const [Period(start: Day(2026, 12, 6))], ['Konec menstruacije']),
    ]) {
      await _pumpFun(t, periods: periods);
      expect(t.takeException(), isNull);
      final scrollable = find
          .descendant(
            of: find.byType(FunTodayBody),
            matching: find.byType(Scrollable),
          )
          .first;
      for (final label in labels) {
        await t.scrollUntilVisible(_quick(label), 100, scrollable: scrollable);
        expect(_quick(label).hitTestable(), findsOneWidget, reason: label);
        final text = t.widget<Text>(_quick(label));
        expect(
          text.overflow,
          anyOf(isNull, TextOverflow.visible),
          reason: label,
        );
        expect(text.maxLines, 2, reason: label);
        final column = find.ancestor(
          of: _quick(label),
          matching: find.byType(Expanded),
        );
        // Izrisana (pomanjšana) širina ne preseže stolpca.
        expect(
          t.getRect(_quick(label)).width,
          lessThanOrEqualTo(t.getRect(column).width + 0.01),
          reason: label,
        );
        // Beseda se ne prelomi sredi: enobesedna oznaka je ena vrstica.
        if (!label.contains(' ')) {
          expect(t.getSize(_quick(label)).height, lessThan(12.5 * 2 * 1.6));
        }
      }
      await t.pumpWidget(const SizedBox.shrink());
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('text scale 2.0: labels grow at least 1.5×, 2 × 2 grid', (
    t,
  ) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    const labels = ['Začetek menstruacije', 'Simptomi', 'Spolnost', 'Počutje'];
    final at1 = <String, double>{};
    for (final scale in [1.0, 2.0]) {
      t.platformDispatcher.textScaleFactorTestValue = scale;
      await _pumpFun(t);
      expect(t.takeException(), isNull);
      final tops = <double>{};
      for (final label in labels) {
        final size = renderedFontSize(t, _quick(label));
        if (scale == 1.0) {
          at1[label] = size;
        } else {
          expect(size, greaterThanOrEqualTo(1.5 * at1[label]!), reason: label);
        }
        tops.add(t.getRect(_quick(label)).top.roundToDouble());
        final paragraph = t.renderObject<RenderParagraph>(_quick(label));
        expect(paragraph.didExceedMaxLines, isFalse, reason: label);
      }
      // 1.0: ena vrstica; 2.0: dve vrstici po dva gumba.
      final rows = {
        for (final k in ['period', 'symptoms', 'sex', 'mood'])
          t.getRect(find.byKey(Key('quick-$k'))).top.roundToDouble(),
      };
      expect(rows, hasLength(scale == 1.0 ? 1 : 2), reason: '$scale');
      await t.pumpWidget(const SizedBox.shrink());
    }
    expect(t.takeException(), isNull);
  });

  testWidgets('2 × 2 grid keeps half-width columns with three buttons', (
    t,
  ) async {
    t.view.physicalSize = const Size(1080, 2400);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await _pumpFun(
      t,
      categories: {LogCategory.flow, LogCategory.pain, LogCategory.mood},
    );
    expect(t.takeException(), isNull);
    final period = t.getRect(find.byKey(const Key('quick-period')));
    final mood = t.getRect(find.byKey(const Key('quick-mood')));
    expect(mood.width, closeTo(period.width, 0.5));
    expect(mood.top, greaterThan(period.bottom));
  });

  testWidgets('semantics: every quick action is a labelled button', (t) async {
    final sem = t.ensureSemantics();
    await _pumpFun(t);
    for (final label in [
      'Začetek menstruacije',
      'Simptomi',
      'Spolnost',
      'Počutje',
    ]) {
      expect(
        t.getSemantics(semanticsExact(label)),
        isSemantics(
          isButton: true,
          hasTapAction: true,
          hasEnabledState: true,
          isEnabled: true,
        ),
        reason: label,
      );
    }
    sem.dispose();
  });

  testWidgets('circles are 58 px with a 48 px touch target', (t) async {
    await _pumpFun(t);
    for (final key in ['period', 'symptoms', 'sex', 'mood']) {
      final circle = find.byKey(Key('quick-$key-circle'));
      expect(t.getSize(circle), const Size(58, 58), reason: key);
      final button = find.byKey(Key('quick-$key'));
      final size = t.getSize(button);
      expect(size.height, greaterThanOrEqualTo(48), reason: key);
      expect(size.width, greaterThanOrEqualTo(48), reason: key);
    }
  });

  test('icons on circles are AA', () {
    for (final fill in [FunPalette.coral, FunPalette.snow]) {
      expect(
        contrastRatio(FunPalette.tileInk, fill),
        greaterThanOrEqualTo(4.5),
      );
    }
  });

  testWidgets('period in progress shows Konec menstruacije', (t) async {
    final sem = t.ensureSemantics();
    await _pumpFun(t, periods: const [Period(start: Day(2026, 12, 6))]);
    expect(_quick('Konec menstruacije'), findsOneWidget);
    expect(_quick('Začetek menstruacije'), findsNothing);
    expect(semanticsExact('Konec menstruacije'), findsOneWidget);
    // Oznaka za bralnik je vidna oznaka (label-in-name).
    expect(semanticsExact('Menstruacija se je končala'), findsNothing);
    await t.pumpWidget(const SizedBox.shrink());
    await _pumpFun(t);
    expect(_quick('Začetek menstruacije'), findsOneWidget);
    expect(_quick('Konec menstruacije'), findsNothing);
    sem.dispose();
  });

  test('period start and end labels in sl and en', () {
    final sl = lookupAppLocalizations(const Locale('sl'));
    final en = lookupAppLocalizations(const Locale('en'));
    expect(sl.quickPeriodStart, 'Začetek menstruacije');
    expect(en.quickPeriodStart, 'Start period');
    expect(
      lookupAppLocalizations(const Locale('sl')).quickPeriodEnd,
      'Konec menstruacije',
    );
    expect(
      lookupAppLocalizations(const Locale('en')).quickPeriodEnd,
      'Period ended',
    );
  });

  testWidgets('light circle border is 3:1 in light, unchanged in dark', (
    t,
  ) async {
    for (final (pref, colors) in [
      (ThemePref.light, RitemColors.light),
      (ThemePref.dark, RitemColors.dark),
    ]) {
      reduceMotion(t);
      await pumpTestApp(
        t,
        settings: _settings(_all).copyWith(theme: pref),
        overrides: (_) => [
          raccoonFramesProvider.overrideWithValue(FakeRaccoonFrames()),
        ],
      );
      final box = t.widget<Container>(
        find.byKey(const Key('quick-mood-circle')),
      );
      final border = (box.decoration! as BoxDecoration).border! as Border;
      final color = border.top.color;
      if (pref == ThemePref.light) {
        expect(color, colors.textMuted);
        expect(
          contrastRatio(color, colors.background),
          greaterThanOrEqualTo(3),
        );
      } else {
        expect(color, colors.border);
      }
      await t.pumpWidget(const SizedBox.shrink());
    }
  });
}
