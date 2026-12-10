import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/db/providers.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/features/log/log_sheet.dart';

import '../../helpers.dart';
import 'calendar_test_utils.dart';

const a = [
  Day(2026, 8, 1),
  Day(2026, 8, 29),
  Day(2026, 9, 27),
  Day(2026, 10, 25),
  Day(2026, 11, 22),
];

void main() {
  testWidgets('shows period, prediction and fertile estimate with semantics', (
    t,
  ) async {
    await openCalendar(
      t,
      settings: done.copyWith(
        regularity: Regularity.mostly,
        fertileDisclaimerSeen: true,
      ),
      periods: closed(a),
    );
    expect(find.text('December 2026'), findsOneWidget);
    expect(
      find.bySemanticsLabel(
        RegExp(r'^20\. december 2026, napovedana menstruacija'),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(
        RegExp(r'^6\. december 2026, ocena plodnih dni, ocena ovulacije'),
      ),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp(r'^9\. december 2026, danes')),
      findsOneWidget,
    );
    expect(find.text('Ocena plodnih dni'), findsOneWidget); // legenda
    expect(
      find.text('Ocena plodnih dni ni metoda preprečevanja nosečnosti.'),
      findsOneWidget,
    );
  });

  testWidgets('past period days are labelled and shown in the legend', (
    t,
  ) async {
    await openCalendar(
      t,
      settings: done.copyWith(
        regularity: Regularity.mostly,
        fertileDisclaimerSeen: true,
      ),
      periods: closed(a),
    );
    await t.tap(find.byKey(const Key('cal-prev')));
    await settle(t);
    expect(
      find.bySemanticsLabel(RegExp(r'^22\. november 2026, menstruacija$')),
      findsOneWidget,
    );
    expect(find.text('Menstruacija'), findsOneWidget); // legenda
    expect(find.text('Napovedana menstruacija'), findsNothing);
  });

  testWidgets('fertile disclaimer sheet appears once from calendar', (t) async {
    final h = await openCalendar(t, periods: closed(a));
    expect(find.text('Razumem'), findsOneWidget);
    await t.tap(find.text('Razumem'));
    await settle(t);
    expect((await t.runAsync(h.settings.load))!.fertileDisclaimerSeen, isTrue);
    await t.tap(find.text('Danes'));
    await settle(t);
    await t.tap(find.text('Koledar'));
    await settle(t);
    expect(find.text('Razumem'), findsNothing);
  });

  testWidgets('tap on a past day opens the log sheet for that day', (t) async {
    await openCalendar(t, settings: done.copyWith(fertileDisclaimerSeen: true));
    await t.tap(find.byKey(const Key('cal-prev')));
    await settle(t);
    await t.tap(find.byKey(const Key('cal-day-2026-11-20')));
    await settle(t);
    expect(find.text('petek, 20. november'), findsOneWidget);
  });

  testWidgets('marking a past day as period start creates a closed period', (
    t,
  ) async {
    final h = await openCalendar(
      t,
      settings: done.copyWith(fertileDisclaimerSeen: true),
    );
    await t.tap(find.byKey(const Key('cal-prev')));
    await settle(t);
    await t.tap(find.byKey(const Key('cal-day-2026-11-20')));
    await settle(t);
    await t.tap(find.text('Močan'));
    await settle(t);
    await t.tap(find.byKey(const Key('mark-period-start')));
    await settle(t);
    expect(await t.runAsync(() => h.periods.watchAll().first), [
      const Period(id: 1, start: Day(2026, 11, 20), end: Day(2026, 11, 24)),
    ]);
  });

  testWidgets('marking a day just before a later period clamps the end', (
    t,
  ) async {
    final h = await openCalendar(
      t,
      settings: done.copyWith(fertileDisclaimerSeen: true),
      periods: [const Period(start: Day(2026, 11, 22), end: Day(2026, 11, 26))],
    );
    await t.tap(find.byKey(const Key('cal-prev')));
    await settle(t);
    await t.tap(find.byKey(const Key('cal-day-2026-11-19')));
    await settle(t);
    await t.tap(find.text('Močan'));
    await settle(t);
    await t.tap(find.byKey(const Key('mark-period-start')));
    await settle(t);
    expect(find.text('To se prekriva z drugo menstruacijo.'), findsNothing);
    final periods = await t.runAsync(() => h.periods.watchAll().first);
    expect(periods!.first.end, const Day(2026, 11, 21));
  });

  testWidgets('sex marker only when the category is tracked', (t) async {
    final h = await openCalendar(
      t,
      settings: done.copyWith(
        fertileDisclaimerSeen: true,
        categories: {
          LogCategory.flow,
          LogCategory.pain,
          LogCategory.mood,
          LogCategory.sex,
        },
      ),
    );
    await t.runAsync(
      () => h.logs.toggle(const Day(2026, 12, 3), LogCategory.sex, 'protected'),
    );
    await settle(t);
    expect(
      find.bySemanticsLabel(RegExp(r'^3\. december 2026.*spolni odnos')),
      findsOneWidget,
    );
    expect(find.text('Spolni odnos'), findsOneWidget); // legenda
  });

  testWidgets('no sex marker when the category is not tracked', (t) async {
    final h = await openCalendar(
      t,
      settings: done.copyWith(
        fertileDisclaimerSeen: true,
        categories: {LogCategory.flow, LogCategory.pain, LogCategory.mood},
      ),
    );
    await t.runAsync(
      () => h.logs.toggle(const Day(2026, 12, 3), LogCategory.sex, 'protected'),
    );
    await settle(t);
    expect(
      find.bySemanticsLabel(RegExp(r'^3\. december 2026, zapis$')),
      findsOneWidget,
    );
    expect(find.bySemanticsLabel(RegExp('spolni odnos')), findsNothing);
    expect(find.text('Spolni odnos'), findsNothing);
    expect(find.text('Zapis'), findsOneWidget); // legenda
  });

  testWidgets('future days do not open the sheet; next is disabled after 12 '
      'months', (t) async {
    await openCalendar(t, settings: done.copyWith(fertileDisclaimerSeen: true));
    await t.tap(find.byKey(const Key('cal-day-2026-12-15')));
    await settle(t);
    expect(find.byType(LogSheet), findsNothing);

    IconButton button(String key) => t.widget<IconButton>(find.byKey(Key(key)));
    for (var i = 0; i < 12; i++) {
      expect(button('cal-next').onPressed, isNotNull);
      await t.tap(find.byKey(const Key('cal-next')));
      await t.pump();
    }
    expect(find.text('December 2027'), findsOneWidget);
    expect(button('cal-next').onPressed, isNull);
  });

  testWidgets('prev is disabled 120 months back', (t) async {
    await openCalendar(t, settings: done.copyWith(fertileDisclaimerSeen: true));
    IconButton button(String key) => t.widget<IconButton>(find.byKey(Key(key)));
    for (var i = 0; i < 120; i++) {
      expect(button('cal-prev').onPressed, isNotNull);
      await t.tap(find.byKey(const Key('cal-prev')));
      await t.pump();
    }
    expect(find.text('December 2016'), findsOneWidget);
    expect(button('cal-prev').onPressed, isNull);
  });

  testWidgets('large text does not overflow at phone width', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await openCalendar(
      t,
      settings: done.copyWith(
        regularity: Regularity.mostly,
        fertileDisclaimerSeen: true,
      ),
      periods: closed(a),
    );
    expect(t.takeException(), isNull);
    expect(find.text('December 2026'), findsOneWidget);
  });

  testWidgets('large text in edit mode does not overflow at phone width', (
    t,
  ) async {
    t.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    await openCalendar(
      t,
      settings: done.copyWith(
        regularity: Regularity.mostly,
        fertileDisclaimerSeen: true,
      ),
      periods: closed(a),
    );
    await t.tap(find.byKey(const Key('cal-edit')));
    await settle(t);
    expect(t.takeException(), isNull);
    expect(find.byKey(const Key('cal-save')), findsOneWidget);
  });

  testWidgets('a load error shows a message instead of an empty month', (
    t,
  ) async {
    await openCalendar(
      t,
      settings: done.copyWith(fertileDisclaimerSeen: true),
      overrides: (db) => [
        periodsProvider.overrideWith(
          (ref) => Stream<List<Period>>.error(StateError('disk')),
        ),
      ],
    );
    expect(find.text('Podatkov ni bilo mogoče naložiti.'), findsOneWidget);
    expect(find.byKey(const Key('cal-edit')), findsNothing);
  });

  for (final (day, offered) in [
    (const Day(2026, 11, 27), false),
    (const Day(2026, 11, 28), true),
  ]) {
    testWidgets('flow on ${day.toIso()} right after a period '
        '${offered ? 'offers' : 'does not offer'} a new start', (t) async {
      await openCalendar(
        t,
        settings: done.copyWith(fertileDisclaimerSeen: true),
        periods: [
          const Period(start: Day(2026, 11, 22), end: Day(2026, 11, 26)),
        ],
      );
      await t.tap(find.byKey(const Key('cal-prev')));
      await settle(t);
      await tapDay(t, day);
      await t.tap(find.text('Šibek'));
      await settle(t);
      expect(
        find.byKey(const Key('mark-period-start')),
        offered ? findsOneWidget : findsNothing,
      );
    });
  }
}
