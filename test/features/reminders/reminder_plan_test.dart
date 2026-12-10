import 'dart:ui';

import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/core/model/user_settings.dart';
import 'package:ritem/core/prediction/cycle_status.dart';
import 'package:ritem/core/prediction/predictor.dart';
import 'package:ritem/features/reminders/reminder_plan.dart';
import 'package:ritem/l10n/app_localizations.dart';

const today = Day(2026, 12, 9);
final now = DateTime(2026, 12, 9, 20);

const a = [
  Day(2026, 8, 1),
  Day(2026, 8, 29),
  Day(2026, 9, 27),
  Day(2026, 10, 25),
  Day(2026, 11, 22),
];

List<Period> closed(List<Day> starts) => [
  for (final d in starts) Period(start: d, end: d.addDays(4)),
];

const done = UserSettings(onboardingDone: true);

final sl = ReminderTexts(lookupAppLocalizations(const Locale('sl')));
final en = ReminderTexts(lookupAppLocalizations(const Locale('en')));

CycleStatus statusA([UserSettings settings = done]) =>
    computeStatus(periods: closed(a), settings: settings, today: today);

void main() {
  setUpAll(() async {
    await initializeDateFormatting('sl');
    await initializeDateFormatting('en');
  });

  test('history a is Upcoming with DatePrediction(12-20)', () {
    final st = statusA();
    expect(st, isA<Upcoming>());
    expect((st as Upcoming).next, const DatePrediction(Day(2026, 12, 20), 11));
  });

  test('default settings plan a discreet period reminder', () {
    final plan = planReminders(
      settings: done,
      status: statusA(),
      now: now,
      texts: sl,
    );
    expect(plan, const [
      PlannedReminder(
        id: 1,
        title: 'Ritem',
        body: 'Poglej svoj koledar.',
        when: OnceAt(Day(2026, 12, 18), 540),
      ),
    ]);
  });

  test('descriptive reminders state the days until the period', () {
    final s = done.copyWith(descriptiveReminders: true);
    final plan = planReminders(
      settings: s,
      status: statusA(s),
      now: now,
      texts: sl,
    );
    expect(plan.single.body, 'Menstruacija je pričakovana čez 2 dneva.');
    final planEn = planReminders(
      settings: s,
      status: statusA(s),
      now: now,
      texts: en,
    );
    expect(planEn.single.body, 'Your period is expected in 2 days.');
  });

  group('RangePrediction', () {
    const range = Upcoming(
      cycleDay: 20,
      expectedCycleLength: 28,
      next: RangePrediction(Day(2026, 12, 10), Day(2026, 12, 16), rough: true),
    );

    test('reminder in the past is dropped', () {
      final plan = planReminders(
        settings: done.copyWith(periodReminderDays: 2),
        status: range,
        now: now,
        texts: sl,
      );
      expect(plan, isEmpty);
    });

    test('reminder later today is planned from range start', () {
      final plan = planReminders(
        settings: done.copyWith(periodReminderDays: 1),
        status: range,
        now: DateTime(2026, 12, 9, 8),
        texts: sl,
      );
      expect(plan, const [
        PlannedReminder(
          id: 1,
          title: 'Ritem',
          body: 'Poglej svoj koledar.',
          when: OnceAt(Day(2026, 12, 9), 540),
        ),
      ]);
    });

    test('reminder time already passed today is dropped', () {
      final plan = planReminders(
        settings: done.copyWith(periodReminderDays: 1),
        status: range,
        now: DateTime(2026, 12, 9, 9),
        texts: sl,
      );
      expect(plan, isEmpty);
    });
  });

  test('no period reminder outside Upcoming', () {
    const statuses = <CycleStatus>[
      InPeriod(dayOfPeriod: 2, cycleDay: 2, expectedCycleLength: 28),
      Late(daysLate: 3, cycleDay: 31),
      PredictionsOff(cycleDay: 10),
      PostpartumWaiting(),
      NoData(),
    ];
    for (final st in statuses) {
      expect(
        planReminders(settings: done, status: st, now: now, texts: sl),
        isEmpty,
        reason: '$st',
      );
    }
  });

  test('period reminder off gives nothing', () {
    final s = done.copyWith(periodReminder: false);
    expect(
      planReminders(settings: s, status: statusA(s), now: now, texts: sl),
      isEmpty,
    );
  });

  test('daily and pill reminders repeat daily', () {
    final s = done.copyWith(
      periodReminder: false,
      dailyReminder: true,
      pillReminder: true,
    );
    final plan = planReminders(
      settings: s,
      status: statusA(s),
      now: now,
      texts: sl,
    );
    expect(plan, const [
      PlannedReminder(
        id: 2,
        title: 'Ritem',
        body: 'Nov dan je tu.',
        when: DailyAt(1200),
      ),
      PlannedReminder(
        id: 3,
        title: 'Ritem',
        body: 'Čas za tvoj opomnik.',
        when: DailyAt(1260),
      ),
    ]);
    final descriptive = planReminders(
      settings: s.copyWith(descriptiveReminders: true),
      status: statusA(s),
      now: now,
      texts: sl,
    );
    expect(descriptive.map((r) => r.body), [
      'Kako je bil tvoj dan? Zabeleži ga v nekaj dotikih.',
      'Čas za tabletko.',
    ]);
  });

  test('daily reminders are planned in every status', () {
    final s = done.copyWith(dailyReminder: true, mode: LifeMode.postpartum);
    final plan = planReminders(
      settings: s,
      status: const NoData(),
      now: now,
      texts: sl,
    );
    expect(plan.map((r) => r.id), [2]);
  });

  test('discreet texts never reveal the topic', () {
    const forbidden = [
      'menstruac',
      'period',
      'tablet',
      'pill',
      'cikel',
      'cycle',
    ];
    for (final texts in [sl, en]) {
      final discreet = [
        texts.title,
        texts.periodDiscreet,
        texts.dailyDiscreet,
        texts.pillDiscreet,
      ];
      for (final s in discreet) {
        for (final word in forbidden) {
          expect(s.toLowerCase(), isNot(contains(word)), reason: s);
        }
      }
    }
  });
}
