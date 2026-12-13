import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/clock.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/theme/theme.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/features/insights/cycle_bars.dart';
import 'package:ritem/features/insights/insights_math.dart';
import 'package:ritem/features/insights/insights_providers.dart';
import 'package:ritem/l10n/app_localizations.dart';
import 'package:ritem/l10n/date_format.dart';

import '../../helpers.dart';
import '../calendar/calendar_test_utils.dart';

final starts = [
  const Day(2026, 3, 1),
  const Day(2026, 8, 1),
  const Day(2026, 8, 29),
  const Day(2026, 9, 27),
  const Day(2026, 10, 25),
  const Day(2026, 11, 22),
];

/// Zapiše vnose enega za drugim. Vsako pisanje posebej v `runAsync` in nato
/// `settle`: drift ob živih tokovih ponovi poizvedbe v lažnem času, zato bi
/// naslednje pisanje v istem `runAsync` čakalo na zaklep baze.
Future<void> addLogs(
  WidgetTester t,
  TestHarness h,
  List<(Day, LogCategory, String)> logs,
) async {
  for (final (d, c, v) in logs) {
    await t.runAsync(() => h.logs.toggle(d, c, v));
    await settle(t);
  }
}

Future<void> scrollTo(WidgetTester t, Finder f) async {
  await t.scrollUntilVisible(f, 200, scrollable: find.byType(Scrollable).last);
  await t.pumpAndSettle();
}

void main() {
  test('short cycle start date: year only outside the current year', () async {
    await initializeDateFormatting('sl');
    await initializeDateFormatting('en');
    const today = Day(2026, 12, 9);
    expect(formatShortDate(const Day(2026, 3, 1), 'sl', today: today), '1. 3.');
    expect(
      formatShortDate(const Day(2025, 12, 1), 'sl', today: today),
      '1. 12. 2025',
    );
    expect(formatShortDate(const Day(2026, 3, 1), 'en', today: today), 'Mar 1');
    expect(
      formatShortDate(const Day(2025, 12, 1), 'en', today: today),
      'Dec 1, 2025',
    );
  });

  testWidgets('insights show averages, cycles and symptoms', (t) async {
    final h = await pumpTestApp(
      t,
      settings: done.copyWith(fertileDisclaimerSeen: true),
      periods: closed(starts),
    );
    await addLogs(t, h, [
      (const Day(2026, 8, 1), LogCategory.pain, 'cramps'),
      (const Day(2026, 8, 29), LogCategory.pain, 'cramps'),
    ]);
    await t.tap(find.text('Vpogledi'));
    await settle(t);
    expect(find.text('Povprečen cikel'), findsOneWidget);
    expect(find.text('28 dni'), findsWidgets);
    expect(find.text('5 dni'), findsWidgets); // povprečna menstruacija
    expect(find.text('Najkrajši cikel'), findsOneWidget);
    expect(find.text('Najdaljši cikel'), findsOneWidget);
    expect(find.text('Razlika med najkrajšim in najdaljšim'), findsOneWidget);
    expect(find.text('1 dan'), findsOneWidget); // razlika 28–29

    await scrollTo(t, find.text('ni upoštevano v povprečju'));
    expect(find.text('ni upoštevano v povprečju'), findsOneWidget); // 153 dni
    expect(find.text('153 dni'), findsOneWidget);
    expect(find.text('1. 3.'), findsOneWidget);

    await scrollTo(t, find.text('Krči · 2×'));
    expect(find.text('Krči · 2×'), findsOneWidget);
    expect(find.text('Menstruacija'), findsOneWidget);
    expect(find.text('Faze so ocena iz datumov menstruacij.'), findsOneWidget);
  });

  testWidgets('one start shows the friendly empty state', (t) async {
    await pumpTestApp(
      t,
      settings: done,
      periods: closed([const Day(2026, 11, 22)]),
    );
    await t.tap(find.text('Vpogledi'));
    await settle(t);
    expect(
      find.text(
        'Vpogledi se pokažejo, ko zabeležiš vsaj dva začetka menstruacije.',
      ),
      findsOneWidget,
    );
    expect(find.text('Povprečen cikel'), findsNothing);
  });

  testWidgets('entries load error shows errLoad, not a blank screen', (
    t,
  ) async {
    await pumpTestApp(
      t,
      settings: done,
      periods: closed(starts),
      overrides: (_) => [
        allEntriesProvider.overrideWith(
          (ref) => Stream.error(StateError('boom')),
        ),
      ],
    );
    await t.tap(find.text('Vpogledi'));
    await settle(t);
    expect(find.text('Podatkov ni bilo mogoče naložiti.'), findsOneWidget);
  });

  testWidgets('large text does not overflow', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.resetPhysicalSize);
    addTearDown(t.view.resetDevicePixelRatio);
    t.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    final h = await pumpTestApp(
      t,
      settings: done.copyWith(fertileDisclaimerSeen: true),
      periods: closed([const Day(2025, 12, 1), ...starts]),
    );
    await addLogs(t, h, [
      (const Day(2026, 8, 1), LogCategory.pain, 'cramps'),
      (const Day(2026, 9, 20), LogCategory.mood, 'irritable'),
    ]);
    await t.tap(find.text('Vpogledi'));
    await settle(t);
    expect(t.takeException(), isNull);
    expect(find.text('Povprečen cikel'), findsOneWidget);
    // Ena ploščica na vrsto: ploščici sta druga pod drugo.
    final a = t.getTopLeft(find.text('Povprečen cikel'));
    final b = t.getTopLeft(find.text('Povprečna menstruacija'));
    expect(b.dy, greaterThan(a.dy));
    expect(b.dx, a.dx);
    await scrollTo(t, find.text('1. 12. 2025'));
    expect(t.takeException(), isNull);
    await scrollTo(t, find.text('Krči · 1×'));
    expect(t.takeException(), isNull);
  });

  testWidgets('cycle bars: widths, outlier cap and semantics', (t) async {
    final handle = t.ensureSemantics();
    const cycles = [
      CycleRecord(
        start: Day(2026, 10, 25),
        length: 28,
        periodLength: 5,
        counted: true,
      ),
      CycleRecord(
        start: Day(2026, 9, 1),
        length: 14,
        periodLength: 4,
        counted: true,
      ),
      CycleRecord(
        start: Day(2026, 3, 1),
        length: 153,
        periodLength: 5,
        counted: false,
      ),
    ];
    await t.runAsync(() => initializeDateFormatting('sl'));
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          clockProvider.overrideWithValue(FakeClock(DateTime(2026, 12, 9, 20))),
        ],
        child: MaterialApp(
          theme: buildTheme(Brightness.dark),
          locale: const Locale('sl'),
          supportedLocales: const [Locale('sl'), Locale('en')],
          localizationsDelegates: [
            AppLocalizations.delegate,
            ...GlobalMaterialLocalizations.delegates,
          ],
          home: const Scaffold(
            body: SingleChildScrollView(child: CycleBars(cycles: cycles)),
          ),
        ),
      ),
    );
    await t.pumpAndSettle();
    double w(String k) => t.getSize(find.byKey(Key(k))).width;
    expect(w('bar-2026-10-25'), closeTo(w('bar-2026-03-01'), 0.01));
    expect(w('bar-2026-09-01'), closeTo(w('bar-2026-10-25') / 2, 0.01));
    expect(find.text('153 dni'), findsOneWidget);
    // Preostanek cikla (vijolični del) mora biti viden v polni višini stolpca.
    final rest = find.descendant(
      of: find.byKey(const Key('bar-2026-10-25')),
      matching: find.byType(ColoredBox),
    );
    expect(t.getSize(rest.last).height, 10);
    expect(t.getSize(rest.last).width, greaterThan(w('bar-2026-10-25') / 2));
    expect(
      find.bySemanticsLabel('Cikel od 25. 10., 28 dni, menstruacija 5 dni'),
      findsOneWidget,
    );
    handle.dispose();
  });
}
