import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/features/calendar/calendar_marks.dart';

import 'calendar_test_utils.dart';

const today = Day(2026, 12, 9);
const a = [
  Day(2026, 8, 1),
  Day(2026, 8, 29),
  Day(2026, 9, 27),
  Day(2026, 10, 25),
  Day(2026, 11, 22),
];

Map<Day, DayMarks> marksA({
  Set<Day> entryDays = const {},
  Set<Day> sexDays = const {},
  dynamic settings,
}) => calendarMarks(
  periods: closed(a),
  settings: settings ?? done.copyWith(regularity: Regularity.mostly),
  today: today,
  entryDays: entryDays,
  sexDays: sexDays,
  from: const Day(2026, 11, 1),
  to: const Day(2027, 1, 31),
);

List<Day> daysWhere(Map<Day, DayMarks> m, bool Function(DayMarks) f) =>
    (m.entries.where((e) => f(e.value)).map((e) => e.key).toList()..sort());

List<Day> range(Day a, Day b) => [
  for (var d = a; d.isSameOrBefore(b); d = d.addDays(1)) d,
];

void main() {
  test('a: regular history marks predictions and fertile estimate', () {
    final m = marksA();
    expect(m[const Day(2026, 11, 24)]!.period, isTrue);
    expect(m[const Day(2026, 12, 20)]!.predictedPeriod, isTrue);
    expect(m[const Day(2027, 1, 21)]!.predictedPeriod, isTrue);
    expect(
      m[const Day(2026, 12, 6)],
      const DayMarks(fertile: true, ovulation: true),
    );
    expect(m[const Day(2026, 12, 29)]!.fertile, isTrue);
    expect(m.containsKey(const Day(2026, 12, 9)), isFalse);
    expect(
      daysWhere(m, (x) => x.period),
      range(const Day(2026, 11, 22), const Day(2026, 11, 26)),
    );
    expect(daysWhere(m, (x) => x.predictedPeriod), [
      ...range(const Day(2026, 12, 20), const Day(2026, 12, 24)),
      ...range(const Day(2027, 1, 17), const Day(2027, 1, 21)),
      ...range(const Day(2027, 2, 14), const Day(2027, 1, 31)),
    ]);
    expect(daysWhere(m, (x) => x.fertile), [
      ...range(const Day(2026, 12, 1), const Day(2026, 12, 6)),
      ...range(const Day(2026, 12, 29), const Day(2027, 1, 3)),
      // third predicted cycle (start 2027-02-14, ovulation 2027-01-31)
      ...range(const Day(2027, 1, 26), const Day(2027, 1, 31)),
    ]);
    expect(daysWhere(m, (x) => x.ovulation), [
      const Day(2026, 12, 6),
      const Day(2027, 1, 3),
      const Day(2027, 1, 31),
    ]);
  });

  test('b: irregular history marks possible start range only', () {
    final m = calendarMarks(
      periods: closed(const [
        Day(2026, 6, 1),
        Day(2026, 7, 6),
        Day(2026, 7, 30),
        Day(2026, 9, 8),
        Day(2026, 10, 8),
        Day(2026, 11, 10),
      ]),
      settings: done.copyWith(regularity: Regularity.no),
      today: today,
      entryDays: {},
      from: const Day(2026, 11, 1),
      to: const Day(2027, 1, 31),
    );
    expect(
      daysWhere(m, (x) => x.possibleStart),
      range(const Day(2026, 12, 10), const Day(2026, 12, 20)),
    );
    expect(m.values.any((x) => x.fertile || x.predictedPeriod), isFalse);
    expect(m[const Day(2026, 12, 4)]?.possibleStart ?? false, isFalse);
  });

  test('c: late period has no predictions', () {
    final m = calendarMarks(
      periods: closed(const [Day(2026, 11, 1)]),
      settings: done.copyWith(regularity: Regularity.mostly, cycleLength: 28),
      today: today,
      entryDays: {},
      from: const Day(2026, 10, 1),
      to: const Day(2027, 1, 31),
    );
    expect(m.length, 5);
    expect(
      daysWhere(m, (x) => x.period),
      range(const Day(2026, 11, 1), const Day(2026, 11, 5)),
    );
  });

  test('d: predictions off leaves only period', () {
    final m = marksA(
      settings: done.copyWith(
        regularity: Regularity.mostly,
        showPredictions: false,
      ),
    );
    expect(m.values.every((x) => x == const DayMarks(period: true)), isTrue);
    expect(m.length, 5);
  });

  test('e: open period covers up to today', () {
    final m = calendarMarks(
      periods: const [Period(start: Day(2026, 12, 7))],
      settings: done.copyWith(regularity: Regularity.mostly),
      today: today,
      entryDays: {},
      from: const Day(2026, 12, 1),
      to: const Day(2026, 12, 31),
    );
    expect(
      daysWhere(m, (x) => x.period),
      range(const Day(2026, 12, 7), const Day(2026, 12, 9)),
    );
    expect(m[const Day(2026, 12, 10)]?.period ?? false, isFalse);
  });

  test('f: entries combine with period and fertile', () {
    final m = marksA(
      entryDays: {const Day(2026, 11, 23), const Day(2026, 12, 2)},
    );
    expect(m[const Day(2026, 11, 23)]!.period, isTrue);
    expect(m[const Day(2026, 11, 23)]!.hasEntries, isTrue);
    expect(m[const Day(2026, 12, 2)]!.fertile, isTrue);
    expect(m[const Day(2026, 12, 2)]!.hasEntries, isTrue);
  });

  test('g: sex marker shown when category enabled', () {
    final m = marksA(
      entryDays: {const Day(2026, 12, 3)},
      sexDays: {const Day(2026, 12, 3)},
      settings: done.copyWith(
        regularity: Regularity.mostly,
        categories: {
          LogCategory.flow,
          LogCategory.pain,
          LogCategory.mood,
          LogCategory.sex,
        },
      ),
    );
    final d = m[const Day(2026, 12, 3)]!;
    expect(d.fertile, isTrue);
    expect(d.hasEntries, isTrue);
    expect(d.sex, isTrue);
  });

  test('h: sex marker hidden without sex category', () {
    final m = marksA(
      entryDays: {const Day(2026, 12, 3)},
      sexDays: {const Day(2026, 12, 3)},
    );
    final d = m[const Day(2026, 12, 3)]!;
    expect(d.hasEntries, isTrue);
    expect(d.sex, isFalse);
  });
}
