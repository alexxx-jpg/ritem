import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/clock.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/db/database.dart';
import 'package:ritem/core/db/period_repository.dart';
import 'package:ritem/core/db/providers.dart';
import 'package:ritem/core/db/settings_repository.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/core/theme/colors.dart';
import 'package:ritem/features/calendar/calendar_day_cell.dart';
import 'package:ritem/features/calendar/calendar_screen.dart';
import 'package:ritem/features/log/log_sheet.dart';

import '../../helpers.dart';
import 'calendar_test_utils.dart';

final seen = done.copyWith(fertileDisclaimerSeen: true);

Future<List<Period>> stored(WidgetTester t, TestHarness h) async =>
    (await t.runAsync(() => h.periods.watchAll().first))!;

Future<void> tapKey(WidgetTester t, String key) async {
  await t.tap(find.byKey(Key(key)));
  await settle(t);
}

/// Shramba, katere `replaceAllFromDays` vrže [error].
class _FailingRepo extends PeriodRepository {
  _FailingRepo(AppDatabase db, this.error) : super(db, SettingsRepository(db));
  final Object error;
  @override
  Future<void> replaceAllFromDays(Set<Day> days, {required Day today}) async =>
      throw error;
}

void main() {
  for (final (error, message) in [
    (
      const Overlaps(Period(start: Day(2026, 11, 1))),
      'To se prekriva z drugo menstruacijo.',
    ),
    (StateError('disk'), 'Nekaj ni uspelo. Poskusi znova.'),
  ]) {
    testWidgets('a failed save shows "$message" and keeps the draft', (
      t,
    ) async {
      await openCalendar(
        t,
        settings: seen,
        overrides: (db) => [
          periodRepositoryProvider.overrideWithValue(_FailingRepo(db, error)),
        ],
      );
      await tapKey(t, 'cal-edit');
      await tapDay(t, const Day(2026, 12, 3));
      await tapKey(t, 'cal-save');
      expect(find.text(message), findsOneWidget);
      expect(find.byKey(const Key('cal-save')), findsOneWidget);
      final cell = t.widget<CalendarDayCell>(
        find.byKey(const Key('cal-day-2026-12-03')),
      );
      expect(cell.selected, isTrue);
    });
  }

  testWidgets('editing across the month boundary saves one period', (t) async {
    final h = await openCalendar(t, settings: seen);
    await tapKey(t, 'cal-edit');
    await tapKey(t, 'cal-prev');
    await tapDay(t, const Day(2026, 11, 29));
    await tapDay(t, const Day(2026, 11, 30));
    await tapKey(t, 'cal-next');
    await tapDay(t, const Day(2026, 12, 1));
    await tapDay(t, const Day(2026, 12, 2));
    await tapKey(t, 'cal-save');
    final p = (await stored(t, h)).single;
    expect((p.start, p.end), (const Day(2026, 11, 29), const Day(2026, 12, 2)));
    expect(find.byKey(const Key('cal-save')), findsNothing);
  });

  testWidgets('unmarking every day removes the period but keeps logs', (
    t,
  ) async {
    final h = await openCalendar(
      t,
      settings: seen,
      periods: [const Period(start: Day(2026, 11, 22), end: Day(2026, 11, 26))],
    );
    await t.runAsync(
      () => h.logs.toggle(const Day(2026, 11, 23), LogCategory.pain, 'cramps'),
    );
    await settle(t);
    await tapKey(t, 'cal-edit');
    await tapKey(t, 'cal-prev');
    for (var d = 22; d <= 26; d++) {
      await tapDay(t, Day(2026, 11, d));
    }
    await tapKey(t, 'cal-save');
    expect(await stored(t, h), isEmpty);
    final logs = await t.runAsync(
      () => h.logs.watchDay(const Day(2026, 11, 23)).first,
    );
    expect(logs![LogCategory.pain], ['cramps']);
  });

  testWidgets('shortening a period moves its end', (t) async {
    final h = await openCalendar(
      t,
      settings: seen,
      periods: [const Period(start: Day(2026, 11, 22), end: Day(2026, 11, 26))],
    );
    await tapKey(t, 'cal-edit');
    await tapKey(t, 'cal-prev');
    await tapDay(t, const Day(2026, 11, 26));
    await tapKey(t, 'cal-save');
    final p = (await stored(t, h)).single;
    expect(
      (p.start, p.end),
      (const Day(2026, 11, 22), const Day(2026, 11, 25)),
    );
  });

  testWidgets('an ongoing period stays ongoing after editing', (t) async {
    final h = await openCalendar(
      t,
      settings: seen,
      periods: [const Period(start: Day(2026, 12, 7))],
    );
    await tapKey(t, 'cal-edit');
    await tapDay(t, const Day(2026, 12, 6));
    await tapKey(t, 'cal-save');
    final p = (await stored(t, h)).single;
    expect((p.start, p.isOpen), (const Day(2026, 12, 6), true));
    await t.tap(find.text('Danes'));
    await settle(t);
    expect(find.text('Menstruacija se je končala'), findsOneWidget);
  });

  testWidgets('a new run ending today is saved as ongoing', (t) async {
    final h = await openCalendar(t, settings: seen);
    await tapKey(t, 'cal-edit');
    for (var i = 7; i <= 9; i++) {
      await tapDay(t, Day(2026, 12, i));
    }
    await tapKey(t, 'cal-save');
    final p = (await stored(t, h)).single;
    expect((p.start, p.isOpen), (const Day(2026, 12, 7), true));
    await t.tap(find.text('Danes'));
    await settle(t);
    expect(find.text('Menstruacija se je končala'), findsOneWidget);
  });

  testWidgets('cancel discards the draft', (t) async {
    final h = await openCalendar(
      t,
      settings: seen,
      periods: [const Period(start: Day(2026, 11, 22), end: Day(2026, 11, 26))],
    );
    await tapKey(t, 'cal-edit');
    expect(
      find.text('Tapni dneve menstruacije. Shrani, ko končaš.'),
      findsOneWidget,
    );
    await tapDay(t, const Day(2026, 12, 1));
    await tapKey(t, 'cal-cancel');
    expect(find.byKey(const Key('cal-save')), findsNothing);
    expect(find.byKey(const Key('cal-cancel')), findsNothing);
    expect(
      find.text('Tapni dneve menstruacije. Shrani, ko končaš.'),
      findsNothing,
    );
    expect(await stored(t, h), [
      isA<Period>()
          .having((p) => p.start, 'start', const Day(2026, 11, 22))
          .having((p) => p.end, 'end', const Day(2026, 11, 26)),
    ]);
    // Ponovni začetek ne nosi starega osnutka.
    await tapKey(t, 'cal-edit');
    final cell = t.widget<CalendarDayCell>(
      find.byKey(const Key('cal-day-2026-12-01')),
    );
    expect(cell.selected, isFalse);
  });

  testWidgets('future days cannot be toggled', (t) async {
    final h = await openCalendar(t, settings: seen);
    await tapKey(t, 'cal-edit');
    final cell = t.widget<CalendarDayCell>(
      find.byKey(const Key('cal-day-2026-12-12')),
    );
    expect(cell.onTap, isNull);
    await tapDay(t, const Day(2026, 12, 12));
    await tapKey(t, 'cal-save');
    expect(await stored(t, h), isEmpty);
  });

  testWidgets('tap in edit mode does not open the log sheet', (t) async {
    await openCalendar(t, settings: seen);
    await tapKey(t, 'cal-edit');
    await tapDay(t, const Day(2026, 12, 3));
    expect(find.byType(LogSheet), findsNothing);
    expect(find.text('3. december 2026'), findsNothing);
  });

  testWidgets('edit mode shows selectors instead of predictions', (t) async {
    await openCalendar(
      t,
      settings: seen.copyWith(regularity: Regularity.mostly),
      periods: closed(const [
        Day(2026, 8, 1),
        Day(2026, 8, 29),
        Day(2026, 9, 27),
        Day(2026, 10, 25),
        Day(2026, 11, 22),
      ]),
    );
    expect(find.text('Ocena plodnih dni'), findsOneWidget);
    await tapKey(t, 'cal-edit');
    final c = Theme.of(t.element(find.byKey(const Key('cal-day-2026-12-06'))))
        .extension<RitemColors>()!;

    // Legenda in opozorilo brez napovedi in plodnih dni.
    expect(find.text('Ocena plodnih dni'), findsNothing);
    expect(
      find.text('Ocena plodnih dni ni metoda preprečevanja nosečnosti.'),
      findsNothing,
    );
    // Gumb za urejanje je med urejanjem skrit.
    expect(find.byKey(const Key('cal-edit')), findsNothing);

    Finder inCell(String iso, Finder f) =>
        find.descendant(of: find.byKey(Key('cal-day-$iso')), matching: f);
    List<BoxDecoration> circles(String iso) => t
        .widgetList<DecoratedBox>(inCell(iso, find.byType(DecoratedBox)))
        .map((b) => b.decoration as BoxDecoration)
        .where((d) => d.shape == BoxShape.circle)
        .toList();

    // 6. 12. je ocena plodnih dni: med urejanjem neizbran, obroba `border`.
    final unselected = circles('2026-12-06').single;
    expect(unselected.color, isNull);
    expect((unselected.border! as Border).top.color, c.border);
    expect(inCell('2026-12-06', find.byIcon(Icons.check)), findsNothing);
    expect(
      t
          .widgetList<DecoratedBox>(
            inCell('2026-12-06', find.byType(DecoratedBox)),
          )
          .map((b) => (b.decoration as BoxDecoration).color)
          .whereType<Color>(),
      isEmpty,
    );

    // Pretekla menstruacija (22. 11.) je izbrana: poln `accent` s kljukico.
    await tapKey(t, 'cal-prev');
    final selected = circles('2026-11-22').single;
    expect(selected.color, c.accent);
    expect(inCell('2026-11-22', find.byIcon(Icons.check)), findsOneWidget);
    expect(
      t.getSemantics(find.byKey(const Key('cal-day-2026-11-22'))),
      isSemantics(
        isSelected: true,
        isButton: true,
        hasTapAction: true,
        label: '22. november 2026',
      ),
    );

    // Dotik odznači dan.
    await tapDay(t, const Day(2026, 11, 22));
    expect(inCell('2026-11-22', find.byIcon(Icons.check)), findsNothing);
    expect(circles('2026-11-22').single.color, isNull);

    // Prihodnji dnevi (20. 12. napovedana) so onemogočeni, brez obroča.
    await tapKey(t, 'cal-next');
    await tapKey(t, 'cal-next');
    expect(find.text('Januar 2027'), findsOneWidget);
    await tapKey(t, 'cal-prev');
    final future = circles('2026-12-20').single;
    expect(future.border, isNull);
    expect(future.color, isNull);
  });

  testWidgets('a period change made meanwhile is not overwritten', (t) async {
    final h = await openCalendar(t, settings: seen);
    await tapKey(t, 'cal-edit');
    await t.runAsync(
      () => h.periods.startPeriod(const Day(2026, 12, 5), today: h.today),
    );
    await settle(t);
    await tapDay(t, const Day(2026, 12, 1));
    await tapKey(t, 'cal-save');
    final p = (await stored(t, h)).single;
    expect(p.start, const Day(2026, 12, 5));
    expect(
      find.text('Menstruacije so se medtem spremenile. Uredi jih znova.'),
      findsOneWidget,
    );
    expect(find.byKey(const Key('cal-save')), findsNothing);
    expect(find.byKey(const Key('cal-edit')), findsOneWidget);
  });

  testWidgets('save uses the day editing began on after midnight passes', (
    t,
  ) async {
    final h = await openCalendar(
      t,
      settings: seen,
      periods: [const Period(start: Day(2026, 12, 7))],
    );
    await tapKey(t, 'cal-edit');
    h.clock.time = DateTime(2026, 12, 10, 0, 5);
    ProviderScope.containerOf(t.element(find.byType(CalendarScreen)))
        .read(todayProvider.notifier)
        .refresh();
    await settle(t);
    // 10. 12. je za osnutek še vedno prihodnost.
    final cell = t.widget<CalendarDayCell>(
      find.byKey(const Key('cal-day-2026-12-10')),
    );
    expect(cell.onTap, isNull);
    await tapDay(t, const Day(2026, 12, 6));
    await tapKey(t, 'cal-save');
    final p = (await stored(t, h)).single;
    expect((p.start, p.isOpen), (const Day(2026, 12, 6), true));
  });

  testWidgets('saving an unchanged draft writes nothing', (t) async {
    const periods = [
      Period(start: Day(2026, 10, 10), end: Day(2026, 10, 14)),
      Period(start: Day(2026, 10, 15), end: Day(2026, 10, 17)),
      Period(start: Day(2026, 11, 20)),
    ];
    final h = await openCalendar(t, settings: seen, periods: periods);
    final before = await stored(t, h);
    expect(before.map((p) => (p.start, p.end)), [
      for (final p in periods) (p.start, p.end),
    ]);
    await tapKey(t, 'cal-edit');
    await tapKey(t, 'cal-prev');
    await tapDay(t, const Day(2026, 11, 21));
    await tapDay(t, const Day(2026, 11, 21));
    await tapKey(t, 'cal-save');
    expect(find.byKey(const Key('cal-save')), findsNothing);
    expect(await stored(t, h), before);
  });
}
