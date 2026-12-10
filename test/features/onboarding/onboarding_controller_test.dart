import 'package:drift/drift.dart' show driftRuntimeOptions;
import 'package:drift/native.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/clock.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/db/database.dart';
import 'package:ritem/core/db/period_repository.dart';
import 'package:ritem/core/db/providers.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/features/onboarding/onboarding_controller.dart';

import '../../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();
  late AppDatabase db;
  late ProviderContainer c;

  setUp(() {
    driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
    db = AppDatabase(NativeDatabase.memory());
    c = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(FakeClock(DateTime(2026, 12, 9, 20))),
      ],
    );
    c.listen(onboardingControllerProvider, (_, _) {});
  });

  tearDown(() async {
    c.dispose();
    await db.close();
  });

  OnboardingController ctrl() => c.read(onboardingControllerProvider.notifier);
  OnboardingDraft draft() => c.read(onboardingControllerProvider);

  test('defaults', () {
    final d = draft();
    expect(d.name, isNull);
    expect(d.mode, LifeMode.tracking);
    expect(d.cycleLength, 28);
    expect(d.periodLength, 5);
    expect(d.regularity, Regularity.unknown);
    expect(d.categories, defaultCategoriesFor(LifeMode.tracking));
    expect(d.periodReminder, isTrue);
    expect(d.lastStart, isNull);
  });

  test('mode change resets categories until chips are touched', () {
    ctrl().setMode(LifeMode.perimenopause);
    expect(draft().categories, defaultCategoriesFor(LifeMode.perimenopause));
    ctrl().setMode(LifeMode.conceiving);
    expect(draft().categories, defaultCategoriesFor(LifeMode.conceiving));
    ctrl().toggleCategory(LogCategory.skin);
    expect(draft().categories, contains(LogCategory.skin));
    ctrl().setMode(LifeMode.perimenopause);
    expect(draft().categories, contains(LogCategory.skin));
    expect(draft().categories, isNot(contains(LogCategory.hotFlashes)));
  });

  test('day picking: start, optional end, restart, before start, future', () {
    ctrl().pickDay(const Day(2026, 11, 28));
    expect(draft().lastStart, const Day(2026, 11, 28));
    expect(draft().lastEnd, isNull);
    ctrl().pickDay(const Day(2026, 12, 2));
    expect(draft().lastEnd, const Day(2026, 12, 2));
    ctrl().pickDay(const Day(2026, 11, 20));
    expect(draft().lastStart, const Day(2026, 11, 20));
    expect(draft().lastEnd, isNull);
    ctrl().pickDay(const Day(2026, 11, 18));
    expect(draft().lastStart, const Day(2026, 11, 18));
    expect(draft().lastEnd, isNull);
    ctrl().pickDay(const Day(2026, 12, 10));
    expect(draft().lastStart, const Day(2026, 11, 18));
    expect(draft().lastEnd, isNull);
    ctrl().setDontRemember();
    expect(draft().lastStart, isNull);
    expect(draft().dontRemember, isTrue);
    ctrl().pickDay(const Day(2026, 11, 28));
    expect(draft().dontRemember, isFalse);
  });

  test('steppers clamp to valid ranges', () {
    for (var i = 0; i < 20; i++) {
      ctrl().setPeriodLength(draft().periodLength + 1);
    }
    expect(draft().periodLength, 14);
    ctrl().setPeriodLength(0);
    expect(draft().periodLength, 1);
    ctrl().setCycleLength(100);
    expect(draft().cycleLength, 90);
    ctrl().setCycleLength(3);
    expect(draft().cycleLength, 15);
  });

  test('finish saves settings and period', () async {
    ctrl()
      ..setName('  Ana ')
      ..setMode(LifeMode.conceiving)
      ..pickDay(const Day(2026, 11, 28))
      ..pickDay(const Day(2026, 12, 2))
      ..setRegularity(Regularity.mostly)
      ..setPeriodReminder(false);
    await ctrl().finish();
    final s = await c.read(settingsRepositoryProvider).load();
    expect(s.onboardingDone, isTrue);
    expect(s.name, 'Ana');
    expect(s.mode, LifeMode.conceiving);
    expect(s.regularity, Regularity.mostly);
    expect(s.periodReminder, isFalse);
    expect(s.categories, defaultCategoriesFor(LifeMode.conceiving));
    final periods = await c.read(periodRepositoryProvider).watchAll().first;
    expect(periods.single.start, const Day(2026, 11, 28));
    expect(periods.single.end, const Day(2026, 12, 2));
  });

  test(
    'postpartum without return ignores period and keeps birth date',
    () async {
      ctrl()
        ..setMode(LifeMode.postpartum)
        ..setPeriodReturned(true)
        ..pickDay(const Day(2026, 11, 28))
        ..setPeriodReturned(false)
        ..setBirthDate(const Day(2026, 10, 3));
      expect(draft().skipsCycleStep, isTrue);
      await ctrl().finish();
      final s = await c.read(settingsRepositoryProvider).load();
      expect(s.birthDate, const Day(2026, 10, 3));
      expect(await c.read(periodRepositoryProvider).watchAll().first, isEmpty);
    },
  );

  test('period error leaves onboarding unfinished', () async {
    await c
        .read(periodRepositoryProvider)
        .upsert(
          const Period(start: Day(2026, 11, 27), end: Day(2026, 12, 1)),
          today: const Day(2026, 12, 9),
        );
    ctrl().pickDay(const Day(2026, 11, 28));
    await expectLater(ctrl().finish(), throwsA(isA<Overlaps>()));
    final s = await c.read(settingsRepositoryProvider).load();
    expect(s.onboardingDone, isFalse);
  });

  test(
    'past period without end is closed at start + periodLength - 1',
    () async {
      // Today is 2026-12-09; start 8 days ago, default periodLength 5.
      ctrl().pickDay(const Day(2026, 12, 1));
      await ctrl().finish();
      final periods = await c.read(periodRepositoryProvider).watchAll().first;
      expect(periods.single.start, const Day(2026, 12, 1));
      expect(periods.single.end, const Day(2026, 12, 5));
    },
  );

  test('closing uses the period length from the draft', () async {
    ctrl()
      ..setPeriodLength(3)
      ..pickDay(const Day(2026, 12, 1));
    await ctrl().finish();
    final periods = await c.read(periodRepositoryProvider).watchAll().first;
    expect(periods.single.end, const Day(2026, 12, 3));
  });

  test('recent period without end stays open', () async {
    ctrl().pickDay(const Day(2026, 12, 8));
    await ctrl().finish();
    final periods = await c.read(periodRepositoryProvider).watchAll().first;
    expect(periods.single.start, const Day(2026, 12, 8));
    expect(periods.single.end, isNull);
  });

  test('period that may end today stays open', () async {
    ctrl().pickDay(const Day(2026, 12, 5));
    await ctrl().finish();
    final periods = await c.read(periodRepositoryProvider).watchAll().first;
    expect(periods.single.end, isNull);
  });

  test('failed settings save rolls back the period; retry succeeds', () async {
    final failing = FailingSettingsRepository(db);
    final c2 = ProviderContainer(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(FakeClock(DateTime(2026, 12, 9, 20))),
        settingsRepositoryProvider.overrideWithValue(failing),
      ],
    );
    addTearDown(c2.dispose);
    c2.listen(onboardingControllerProvider, (_, _) {});
    final ctrl2 = c2.read(onboardingControllerProvider.notifier);
    ctrl2
      ..pickDay(const Day(2026, 11, 28))
      ..pickDay(const Day(2026, 12, 2));

    await expectLater(ctrl2.finish(), throwsA(isA<StateError>()));
    expect(await c2.read(periodRepositoryProvider).watchAll().first, isEmpty);
    expect((await failing.load()).onboardingDone, isFalse);

    failing.failSave = false;
    await ctrl2.finish();
    final periods = await c2.read(periodRepositoryProvider).watchAll().first;
    expect(periods.single.start, const Day(2026, 11, 28));
    expect((await failing.load()).onboardingDone, isTrue);
  });
}
