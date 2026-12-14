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
}) {
  reduceMotion(t);
  return pumpTestApp(
    t,
    settings: _settings(categories),
    periods: periods,
    overrides: (_) => [
      raccoonFramesProvider.overrideWithValue(FakeRaccoonFrames()),
    ],
  );
}

Finder _quick(String label) =>
    find.descendant(of: find.byType(QuickActions), matching: find.text(label));

Finder _semantics(String label) =>
    find.bySemanticsLabel(RegExp('^${RegExp.escape(label)}\$'));

/// Zabeleži vsak gib, ki ga kdorkoli zahteva od krmilnika.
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

void main() {
  testWidgets('shows period, symptoms, sex, mood when sex and mood tracked', (
    t,
  ) async {
    await _pumpFun(t);
    expect(find.byType(QuickActions), findsOneWidget);
    for (final label in ['Menstruacija', 'Simptomi', 'Spolnost', 'Počutje']) {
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
    expect(_semantics('Spolnost'), findsNothing);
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
    expect(_semantics('Počutje'), findsNothing);
    expect(_quick('Spolnost'), findsOneWidget);
    sem.dispose();
  });

  testWidgets('period button runs startOrEnd', (t) async {
    final sem = t.ensureSemantics();
    await _pumpFun(t);
    expect(_semantics('Menstruacija se je začela'), findsOneWidget);
    await t.tap(_quick('Menstruacija'));
    await settle(t);
    expect(find.text('1. dan'), findsOneWidget);
    expect(_semantics('Menstruacija se je končala'), findsOneWidget);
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
      t.getSemantics(_semantics('Menstruacija se je začela')),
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
    final seen = _record(c);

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
      (const <Period>[], ['Menstruacija', 'Simptomi', 'Spolnost', 'Počutje']),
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

  testWidgets('semantics: every quick action is a labelled button', (t) async {
    final sem = t.ensureSemantics();
    await _pumpFun(t);
    for (final label in [
      'Menstruacija se je začela',
      'Simptomi',
      'Spolnost',
      'Počutje',
    ]) {
      expect(
        t.getSemantics(_semantics(label)),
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
    expect(_quick('Menstruacija'), findsNothing);
    expect(_semantics('Menstruacija se je končala'), findsOneWidget);
    await t.pumpWidget(const SizedBox.shrink());
    await _pumpFun(t);
    expect(_quick('Menstruacija'), findsOneWidget);
    expect(_quick('Konec menstruacije'), findsNothing);
    sem.dispose();
  });

  test('period end label in sl and en', () {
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
