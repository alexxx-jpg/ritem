import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/db/log_repository.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/core/prediction/cycle_status.dart';
import 'package:ritem/features/insights/insights_math.dart';

import '../calendar/calendar_test_utils.dart';

void main() {
  const today = Day(2026, 12, 9);
  final starts = [
    const Day(2026, 3, 1),
    const Day(2026, 8, 1),
    const Day(2026, 8, 29),
    const Day(2026, 9, 27),
    const Day(2026, 10, 25),
    const Day(2026, 11, 22),
  ];

  test('cycles, outlier and averages', () {
    final i = computeInsights(
      periods: closed(starts),
      entries: const [],
      settings: done,
      today: today,
    );
    expect(i.cycles.map((c) => (c.start, c.length, c.counted)).toList(), [
      (const Day(2026, 10, 25), 28, true),
      (const Day(2026, 9, 27), 28, true),
      (const Day(2026, 8, 29), 29, true),
      (const Day(2026, 8, 1), 28, true),
      (const Day(2026, 3, 1), 153, false),
    ]);
    expect(
      i.cycleStats,
      const CycleStats(
        averageCycle: 28,
        shortest: 28,
        longest: 29,
        variability: 1,
      ),
    );
    expect(i.averagePeriod, 5);
  });

  test('single start gives empty insights', () {
    expect(
      computeInsights(
        periods: closed([const Day(2026, 11, 22)]),
        entries: const [],
        settings: done,
        today: today,
      ).isEmpty,
      isTrue,
    );
  });

  test('fresh open period has no length and is excluded from average', () {
    final i = computeInsights(
      periods: [
        ...closed([const Day(2026, 11, 1)]),
        const Period(start: Day(2026, 12, 7)),
      ],
      entries: const [],
      settings: done,
      today: today,
    );
    expect(i.cycles.single.periodLength, 5);
    expect(i.averagePeriod, 5);
    final j = computeInsights(
      periods: [
        const Period(start: Day(2026, 11, 1)),
        const Period(start: Day(2026, 11, 29)),
      ],
      entries: const [],
      settings: done,
      today: today,
    );
    // stale open period uses the default length
    expect(j.cycles.single.periodLength, done.periodLength);
  });

  test('symptoms grouped by estimated phase', () {
    LogRecord r(Day d, LogCategory c, String v) =>
        (day: d, category: c, value: v);
    final entries = [
      r(const Day(2026, 8, 1), LogCategory.pain, 'cramps'),
      r(const Day(2026, 8, 29), LogCategory.pain, 'cramps'),
      r(const Day(2026, 9, 27), LogCategory.pain, 'cramps'),
      r(const Day(2026, 8, 5), LogCategory.pain, 'headache'),
      r(const Day(2026, 8, 2), LogCategory.flow, 'heavy'),
      r(const Day(2026, 8, 12), LogCategory.energy, 'high'),
      r(const Day(2026, 8, 20), LogCategory.mood, 'irritable'),
      r(const Day(2026, 9, 20), LogCategory.mood, 'irritable'),
      r(const Day(2026, 12, 5), LogCategory.mood, 'sad'),
    ];
    final i = computeInsights(
      periods: closed(starts),
      entries: entries,
      settings: done,
      today: today,
    );
    expect(i.topSymptoms, {
      CyclePhase.menstruation: [
        const SymptomCount(LogCategory.pain, 'cramps', 3),
        const SymptomCount(LogCategory.pain, 'headache', 1),
      ],
      CyclePhase.ovulationEstimate: [
        const SymptomCount(LogCategory.energy, 'high', 1),
      ],
      CyclePhase.luteal: [const SymptomCount(LogCategory.mood, 'irritable', 2)],
    });
  });

  test('follicular phase, max 3 per phase and tie order', () {
    LogRecord r(Day d, LogCategory c, String v) =>
        (day: d, category: c, value: v);
    final d = const Day(2026, 9, 5); // follicular in cycle 8-29..9-27
    final i = computeInsights(
      periods: closed(starts),
      entries: [
        r(d, LogCategory.mood, 'sad'),
        r(d, LogCategory.sleep, 'good'),
        r(d, LogCategory.pain, 'back'),
        r(d, LogCategory.pain, 'cramps'),
      ],
      settings: done,
      today: today,
    );
    expect(i.topSymptoms, {
      CyclePhase.follicular: [
        const SymptomCount(LogCategory.pain, 'cramps', 1),
        const SymptomCount(LogCategory.pain, 'back', 1),
        const SymptomCount(LogCategory.mood, 'sad', 1),
      ],
    });
  });
}
