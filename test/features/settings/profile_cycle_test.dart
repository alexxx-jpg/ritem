import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/core/model/user_settings.dart';

import '../../helpers.dart';
import '../calendar/calendar_test_utils.dart' show closed;

const _done = UserSettings(onboardingDone: true, regularity: Regularity.mostly);

/// Odpre Nastavitve → Ime in cikel.
Future<TestHarness> openProfile(
  WidgetTester t, {
  UserSettings settings = _done,
  List<Period> periods = const [],
}) async {
  t.view.physicalSize = const Size(1080, 3600);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  final h = await pumpTestApp(t, settings: settings, periods: periods);
  await t.tap(find.text('Nastavitve'));
  await settle(t);
  await t.tap(find.byKey(const Key('set-profile')));
  await settle(t);
  return h;
}

Future<UserSettings> current(WidgetTester t, TestHarness h) async =>
    (await t.runAsync(() => h.settings.load()))!;

Future<void> chooseMode(WidgetTester t, String label) async {
  await t.tap(find.byKey(const Key('set-mode')));
  await t.pumpAndSettle();
  await t.tap(find.text(label).last);
  await settle(t);
}

Future<void> goTab(WidgetTester t, String label) async {
  await t.tap(find.text(label));
  await settle(t);
}

void main() {
  testWidgets('longer cycle length moves the Today prediction', (t) async {
    final h = await openProfile(t, periods: closed([const Day(2026, 11, 22)]));
    final plus = find.descendant(
      of: find.byKey(const Key('set-cycle-length')),
      matching: find.byIcon(Icons.add),
    );
    expect(find.text('28 dni'), findsOneWidget);
    await t.tap(plus);
    await settle(t);
    await t.tap(plus);
    await settle(t);
    expect(find.text('30 dni'), findsOneWidget);
    expect((await current(t, h)).cycleLength, 30);

    await goTab(t, 'Danes');
    expect(find.textContaining('Menstruacija čez 13 dni'), findsOneWidget);
  });

  testWidgets('two fast + taps on cycle length both count', (t) async {
    final h = await openProfile(t);
    final plus = find.descendant(
      of: find.byKey(const Key('set-cycle-length')),
      matching: find.byIcon(Icons.add),
    );
    await t.tap(plus);
    await t.tap(plus);
    await settle(t);
    expect((await current(t, h)).cycleLength, 30);
    expect(find.text('30 dni'), findsOneWidget);
  });

  testWidgets('period length stepper saves', (t) async {
    final h = await openProfile(t);
    await t.tap(
      find.descendant(
        of: find.byKey(const Key('set-period-length')),
        matching: find.byIcon(Icons.remove),
      ),
    );
    await settle(t);
    expect((await current(t, h)).periodLength, 4);
  });

  testWidgets('regularity choice saves', (t) async {
    final h = await openProfile(t);
    await t.tap(find.text('Ne'));
    await settle(t);
    expect((await current(t, h)).regularity, Regularity.no);
  });

  testWidgets('postpartum mode keeps categories and stops predictions', (
    t,
  ) async {
    const cats = {
      LogCategory.flow,
      LogCategory.pain,
      LogCategory.mood,
      LogCategory.skin,
    };
    final h = await openProfile(
      t,
      settings: _done.copyWith(categories: cats, fertileDisclaimerSeen: true),
      periods: closed([const Day(2026, 11, 22)]),
    );
    expect(find.byKey(const Key('set-birth')), findsNothing);
    await chooseMode(t, 'Po porodu ali dojim');
    final s = await current(t, h);
    expect(s.mode, LifeMode.postpartum);
    expect(s.categories, cats);
    expect(find.byKey(const Key('set-birth')), findsOneWidget);

    await goTab(t, 'Danes');
    expect(find.text('Beleži, ko se menstruacija vrne'), findsOneWidget);

    await goTab(t, 'Koledar');
    expect(find.text('Napovedana menstruacija'), findsNothing);
    expect(
      find.bySemanticsLabel(RegExp('napovedana menstruacija')),
      findsNothing,
    );
  });

  testWidgets('perimenopause mode adds its default categories', (t) async {
    final h = await openProfile(t);
    await chooseMode(t, 'Perimenopavza');
    final s = await current(t, h);
    expect(s.mode, LifeMode.perimenopause);
    expect(
      s.categories,
      containsAll([
        LogCategory.flow,
        LogCategory.pain,
        LogCategory.mood,
        LogCategory.hotFlashes,
        LogCategory.nightSweats,
        LogCategory.sleep,
      ]),
    );
    expect(s.categories, isNot(contains(LogCategory.sex)));
  });

  testWidgets('turning predictions off leaves Today without a prediction', (
    t,
  ) async {
    final h = await openProfile(t, periods: closed([const Day(2026, 11, 22)]));
    await t.tap(find.byKey(const Key('set-predictions')));
    await settle(t);
    expect((await current(t, h)).showPredictions, isFalse);

    await goTab(t, 'Danes');
    expect(find.textContaining('Menstruacija čez'), findsNothing);
    expect(find.text('18'), findsOneWidget); // dan cikla ostane
  });

  testWidgets('blank name is saved as null on submit', (t) async {
    final h = await openProfile(t, settings: _done.copyWith(name: 'Ana'));
    await t.enterText(find.byKey(const Key('set-name')), '  ');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect((await current(t, h)).name, isNull);

    await goTab(t, 'Danes');
    expect(find.text('Dober večer'), findsOneWidget);
  });

  testWidgets('pending name edit is saved when navigating back', (t) async {
    final h = await openProfile(t);
    await t.enterText(find.byKey(const Key('set-name')), ' Maja ');
    await t.tap(find.byType(BackButton)); // pageBack išče angleški tooltip
    await settle(t);
    expect((await current(t, h)).name, 'Maja');
    expect(find.text('Maja · Spremljam svoj cikel'), findsOneWidget);
  });

  testWidgets('name is saved when the field loses focus', (t) async {
    final h = await openProfile(t);
    await t.enterText(find.byKey(const Key('set-name')), 'Eva');
    await t.tap(find.byKey(const Key('set-predictions')));
    await settle(t);
    final s = await current(t, h);
    expect(s.name, 'Eva');
    expect(s.showPredictions, isFalse);
  });

  testWidgets('birth date can be picked and removed', (t) async {
    final h = await openProfile(
      t,
      settings: _done.copyWith(mode: LifeMode.postpartum),
    );
    expect(find.text('Neobvezno'), findsOneWidget);
    await t.tap(find.byKey(const Key('set-birth')));
    await t.pumpAndSettle();
    await t.tap(find.byKey(const Key('day-2026-12-03')));
    await settle(t);
    expect((await current(t, h)).birthDate, const Day(2026, 12, 3));
    expect(find.text('3. 12.'), findsOneWidget);

    await t.tap(find.byKey(const Key('set-birth')));
    await t.pumpAndSettle();
    await t.tap(find.text('Odstrani datum'));
    await settle(t);
    expect((await current(t, h)).birthDate, isNull);
    expect(find.text('Neobvezno'), findsOneWidget);
  });

  testWidgets('large text does not overflow at phone width', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    t.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(t.view.reset);
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpTestApp(t, settings: _done.copyWith(mode: LifeMode.postpartum));
    await t.tap(find.text('Nastavitve'));
    await settle(t);
    await t.tap(find.byKey(const Key('set-profile')));
    await settle(t);
    expect(t.takeException(), isNull);
    await t.drag(find.byType(ListView), const Offset(0, -3000));
    await t.pumpAndSettle();
    expect(find.byKey(const Key('set-predictions')), findsOneWidget);
    expect(t.takeException(), isNull);
  });
}
