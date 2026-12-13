import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/core/model/user_settings.dart';
import 'package:ritem/features/reminders/reminder_plan.dart';

import '../../helpers.dart';
import '../onboarding/reduce_motion.dart';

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

const done = UserSettings(onboardingDone: true, regularity: Regularity.mostly);

void main() {
  testWidgets('app syncs period reminder and drops it once period starts', (
    t,
  ) async {
    final h = await pumpTestApp(t, settings: done, periods: closed(a));
    expect(h.reminders.current, const [
      PlannedReminder(
        id: 1,
        title: 'Ritem',
        body: 'Poglej svoj koledar.',
        when: OnceAt(Day(2026, 12, 18), 540),
      ),
    ]);

    await t.runAsync(() => h.periods.startPeriod(h.today, today: h.today));
    await settle(t);
    expect(
      h.reminders.current.where((r) => r.id == kPeriodReminderId),
      isEmpty,
    );
  });

  testWidgets('period reminder off syncs an empty list', (t) async {
    final h = await pumpTestApp(
      t,
      settings: done.copyWith(periodReminder: false),
      periods: closed(a),
    );
    expect(h.reminders.syncCalls, greaterThan(0));
    expect(h.reminders.current, isEmpty);
  });

  testWidgets('settings change resyncs', (t) async {
    final h = await pumpTestApp(t, settings: done, periods: closed(a));
    await t.runAsync(() => h.settings.save(done.copyWith(dailyReminder: true)));
    await settle(t);
    expect(h.reminders.current.map((r) => r.id), [1, 2]);
  });

  testWidgets('English locale setting gives English texts', (t) async {
    final h = await pumpTestApp(
      t,
      settings: done.copyWith(localeCode: 'en', dailyReminder: true),
      periods: closed(a),
    );
    expect(h.reminders.current.map((r) => r.body), [
      'Take a look at your calendar.',
      'A new day is here.',
    ]);
  });

  testWidgets('before onboarding sync is not called', (t) async {
    reduceMotion(t); // korak 1 kaže rakunčka, ki brez tega teče ves čas
    final h = await pumpTestApp(t, periods: closed(a));
    expect(h.reminders.syncCalls, 0);
    expect(h.reminders.current, isEmpty);
  });
}
