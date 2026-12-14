import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/app.dart';
import 'package:ritem/core/clock.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/db/log_repository.dart';
import 'package:ritem/core/db/providers.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/core/model/user_settings.dart';
import 'package:ritem/features/fun/raccoon/raccoon_frames.dart';
import 'package:ritem/features/reminders/reminder_scheduler.dart';
import 'package:ritem/features/today/today_screen.dart';

import '../../fakes/fake_raccoon_frames.dart';
import '../../helpers.dart';

const done = UserSettings(onboardingDone: true);
const disclaimer = 'Ocena plodnih dni ni metoda preprečevanja nosečnosti.';

/// Šteje poizvedbe `watchDay`, ki jih sproži posnetek za odziv rakunčka.
class _CountingLogs extends LogRepository {
  _CountingLogs(super.db);
  int snapshots = 0;

  @override
  Stream<Map<LogCategory, List<String>>> watchDay(Day day) {
    if (StackTrace.current.toString().contains('_snapshot')) snapshots++;
    return super.watchDay(day);
  }
}

void main() {
  for (final style in VisualStyle.values) {
    testWidgets('closing the log sheet snapshots logs only in Fun ($style)', (
      t,
    ) async {
      reduceMotion(t);
      late _CountingLogs logs;
      await pumpTestApp(
        t,
        settings: UserSettings(onboardingDone: true, style: style),
        overrides: (db) => [
          logRepositoryProvider.overrideWith((ref) => logs = _CountingLogs(db)),
          raccoonFramesProvider.overrideWithValue(FakeRaccoonFrames()),
        ],
      );
      // Fun ima namesto »Zabeleži dan« okrogel gumb »Simptomi«.
      await t.tap(
        find.text(style == VisualStyle.fun ? 'Simptomi' : 'Zabeleži dan'),
      );
      await settle(t);
      await t.tapAt(const Offset(20, 20));
      await settle(t);
      expect(logs.snapshots, style == VisualStyle.fun ? 2 : 0);
    });
  }

  testWidgets('Today shows mock-up state for one known start', (t) async {
    await pumpTestApp(
      t,
      settings: done.copyWith(name: 'Ana', regularity: Regularity.mostly),
      periods: [const Period(start: Day(2026, 11, 28), end: Day(2026, 12, 2))],
    );
    await t.pumpAndSettle();
    expect(find.text('sreda, 9. december'), findsOneWidget);
    expect(find.text('Dober večer, Ana'), findsOneWidget);
    expect(find.text('12'), findsOneWidget);
    expect(find.textContaining('Menstruacija čez 17 dni'), findsOneWidget);
    expect(find.text('Zabeleži dan'), findsOneWidget);
    expect(find.text('Menstruacija se je začela'), findsOneWidget);
  });

  testWidgets('greeting depends on hour and name', (t) async {
    await pumpTestApp(t, settings: done, now: DateTime(2026, 12, 9, 7));
    expect(find.text('Dobro jutro'), findsOneWidget);
    expect(find.text('Zabeleži, ko se menstruacija začne'), findsOneWidget);
    expect(find.text('12'), findsNothing);
  });

  testWidgets('first ovulation-estimate display shows disclaimer once', (
    t,
  ) async {
    final h = await pumpTestApp(
      t,
      settings: done.copyWith(regularity: Regularity.mostly),
      periods: [const Period(start: Day(2026, 11, 28), end: Day(2026, 12, 2))],
    );
    expect(find.text('Ocena ovulacije'), findsOneWidget);
    expect(find.text(disclaimer), findsOneWidget);
    await t.tap(find.text('Razumem'));
    await settle(t);
    expect(find.text(disclaimer), findsNothing);
    final saved = await t.runAsync(h.settings.load);
    expect(saved!.fertileDisclaimerSeen, isTrue);

    // Drugi zagon na isti bazi: lista ni več.
    await t.pumpWidget(const SizedBox.shrink());
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          databaseProvider.overrideWithValue(h.db),
          clockProvider.overrideWithValue(h.clock),
          reminderSchedulerProvider.overrideWithValue(h.reminders),
        ],
        child: const RitemApp(),
      ),
    );
    await settle(t);
    expect(find.text('Ocena ovulacije'), findsOneWidget);
    expect(find.text(disclaimer), findsNothing);
  });

  testWidgets('failed disclaimer save does not crash', (t) async {
    await pumpTestApp(
      t,
      settings: done.copyWith(regularity: Regularity.mostly),
      periods: [const Period(start: Day(2026, 11, 28), end: Day(2026, 12, 2))],
      overrides: (db) => [
        settingsRepositoryProvider.overrideWithValue(
          FailingSettingsRepository(db),
        ),
      ],
    );
    expect(find.text(disclaimer), findsOneWidget);
    await t.tap(find.text('Razumem'));
    await settle(t);
    expect(t.takeException(), isNull);
    expect(find.text(disclaimer), findsNothing);
    expect(find.text('Ocena ovulacije'), findsOneWidget);
  });

  testWidgets(
    'conceiving mode always shows disclaimer line in ovulation phase',
    (t) async {
      await pumpTestApp(
        t,
        settings: done.copyWith(
          mode: LifeMode.conceiving,
          regularity: Regularity.mostly,
          fertileDisclaimerSeen: true,
        ),
        periods: [
          const Period(start: Day(2026, 11, 28), end: Day(2026, 12, 2)),
        ],
      );
      expect(find.text('Ocena ovulacije'), findsOneWidget);
      expect(find.text(disclaimer), findsOneWidget);
      expect(find.text('Razumem'), findsNothing);
    },
  );

  testWidgets('start/end period buttons toggle and persist', (t) async {
    final h = await pumpTestApp(t, settings: done);
    expect(find.text('Zabeleži, ko se menstruacija začne'), findsOneWidget);
    await t.tap(find.text('Menstruacija se je začela'));
    await settle(t);
    expect(find.text('1. dan menstruacije'), findsOneWidget);
    expect(find.text('Menstruacija'), findsOneWidget); // čip faze
    expect(find.text('Menstruacija se je začela'), findsNothing);
    var periods = await t.runAsync(() => h.periods.watchAll().first);
    expect(periods!.single.start, const Day(2026, 12, 9));
    expect(periods.single.isOpen, isTrue);

    await t.tap(find.text('Menstruacija se je končala'));
    await settle(t);
    periods = await t.runAsync(() => h.periods.watchAll().first);
    expect(periods!.single.end, const Day(2026, 12, 9));
    expect(find.text('Menstruacija se je končala'), findsNothing);
    expect(find.text('Menstruacija se je začela'), findsOneWidget);

    // Danes je že pokrit z zaključeno menstruacijo -> napaka v SnackBar.
    await t.tap(find.text('Menstruacija se je začela'));
    await settle(t);
    expect(find.text('To se prekriva z drugo menstruacijo.'), findsOneWidget);
    periods = await t.runAsync(() => h.periods.watchAll().first);
    expect(periods, hasLength(1));
  });

  testWidgets('Today updates after midnight resume', (t) async {
    final h = await pumpTestApp(
      t,
      settings: done,
      periods: [const Period(start: Day(2026, 11, 28), end: Day(2026, 12, 2))],
      now: DateTime(2026, 12, 9, 23, 58),
    );
    expect(find.text('12'), findsOneWidget);
    expect(find.bySemanticsLabel('dan cikla 12'), findsOneWidget);
    expect(find.text('sreda, 9. december'), findsOneWidget);
    h.clock.time = DateTime(2026, 12, 10, 0, 5);
    final container = ProviderScope.containerOf(
      t.element(find.byType(TodayScreen)),
    );
    container.read(todayProvider.notifier).refresh();
    await settle(t);
    expect(find.text('13'), findsOneWidget);
    expect(find.text('četrtek, 10. december'), findsOneWidget);
  });

  testWidgets('perimenopause shows days since last period', (t) async {
    await pumpTestApp(
      t,
      settings: done.copyWith(mode: LifeMode.perimenopause),
      periods: [const Period(start: Day(2026, 11, 28), end: Day(2026, 12, 2))],
    );
    expect(find.text('11 dni od zadnje menstruacije'), findsOneWidget);
  });

  testWidgets('summary of today logs', (t) async {
    final h = await pumpTestApp(t, settings: done);
    // Drift poizvedbe aplikacije tečejo v lažnem času, zato med pisanji
    // počakamo, da se pomirijo (sicer transakcija čaka na zaklep).
    await t.runAsync(() => h.logs.toggle(h.today, LogCategory.pain, 'cramps'));
    await settle(t);
    await t.runAsync(() => h.logs.toggle(h.today, LogCategory.flow, 'medium'));
    await settle(t);
    await t.runAsync(() => h.logs.setTemperature(h.today, 36.55));
    await settle(t);
    await t.runAsync(() => h.logs.setNote(h.today, 'zasebno'));
    await settle(t);
    expect(find.text('Srednji · Krči · 36,55 °C'), findsOneWidget);
    expect(find.textContaining('zasebno'), findsNothing);
  });

  testWidgets('large text scale does not overflow', (t) async {
    t.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await pumpTestApp(
      t,
      settings: done.copyWith(name: 'Ana', mode: LifeMode.perimenopause),
      periods: [const Period(start: Day(2026, 11, 28), end: Day(2026, 12, 2))],
    );
    expect(t.takeException(), isNull);
    expect(find.text('Zabeleži dan'), findsOneWidget);
  });
}
