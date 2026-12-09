import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/core/model/user_settings.dart';
import 'package:ritem/core/prediction/cycle_status.dart';
import 'package:ritem/core/prediction/predictor.dart';

const today = Day(2026, 12, 9);

List<Period> starts(List<Day> days) => [
  for (final d in days) Period(start: d, end: d.addDays(4)),
];

const d = [
  Day(2026, 8, 1),
  Day(2026, 8, 29),
  Day(2026, 9, 27),
  Day(2026, 10, 25),
  Day(2026, 11, 22),
];
const e = [
  Day(2026, 6, 1),
  Day(2026, 7, 6),
  Day(2026, 7, 30),
  Day(2026, 9, 8),
  Day(2026, 10, 8),
  Day(2026, 11, 10),
];

void main() {
  test('a: no periods gives NoData', () {
    final st = computeStatus(
      periods: [],
      settings: const UserSettings(),
      today: today,
    );
    expect(st, isA<NoData>());
  });

  void checkB(CycleStatus st) {
    expect(st, isA<Upcoming>());
    final u = st as Upcoming;
    expect(u.cycleDay, 12);
    expect(u.next, const DatePrediction(Day(2026, 12, 26), 17));
    expect(u.phase, CyclePhase.ovulationEstimate);
    expect(u.fertileWindow, (
      from: const Day(2026, 12, 7),
      to: const Day(2026, 12, 12),
    ));
    expect(u.ovulationEstimate, const Day(2026, 12, 12));
  }

  const mostly = UserSettings(regularity: Regularity.mostly);

  test('b: single start, mostly, ovulation estimate phase', () {
    checkB(
      computeStatus(
        periods: starts([const Day(2026, 11, 28)]),
        settings: mostly,
        today: today,
      ),
    );
  });

  test('c: single start in follicular phase', () {
    final st = computeStatus(
      periods: [const Period(start: Day(2026, 12, 3), end: Day(2026, 12, 7))],
      settings: mostly,
      today: today,
    );
    final u = st as Upcoming;
    expect(u.cycleDay, 7);
    expect(u.next, const DatePrediction(Day(2026, 12, 31), 22));
    expect(u.phase, CyclePhase.follicular);
  });

  test('d: regular history gives date and luteal phase', () {
    final st = computeStatus(
      periods: starts(d),
      settings: const UserSettings(),
      today: today,
    );
    expect(st, isA<Upcoming>());
    final u = st as Upcoming;
    expect(u.cycleDay, 18);
    expect(u.next, const DatePrediction(Day(2026, 12, 20), 11));
    expect(u.phase, CyclePhase.luteal);
    expect(u.expectedCycleLength, 28);
  });

  test('e: irregular history gives min..max range without phase', () {
    final st = computeStatus(
      periods: starts(e),
      settings: const UserSettings(),
      today: today,
    );
    final u = st as Upcoming;
    expect(u.cycleDay, 30);
    expect(
      u.next,
      const RangePrediction(Day(2026, 12, 4), Day(2026, 12, 20), rough: false),
    );
    expect(u.phase, isNull);
    expect(u.fertileWindow, isNull);
    expect(u.ovulationEstimate, isNull);
    expect(u.expectedCycleLength, 32);
  });

  final fRange = const RangePrediction(
    Day(2026, 12, 13),
    Day(2026, 12, 27),
    rough: true,
  );

  test('f: single start, regularity no gives rough range', () {
    final st = computeStatus(
      periods: starts([const Day(2026, 11, 20)]),
      settings: const UserSettings(cycleLength: 30, regularity: Regularity.no),
      today: today,
    );
    expect((st as Upcoming).next, fRange);
  });

  test('g: single start, regularity unknown gives rough range', () {
    final st = computeStatus(
      periods: starts([const Day(2026, 11, 20)]),
      settings: const UserSettings(cycleLength: 30),
      today: today,
    );
    expect((st as Upcoming).next, fRange);
  });

  test('h: overdue date gives Late', () {
    final st = computeStatus(
      periods: starts([const Day(2026, 11, 1)]),
      settings: mostly,
      today: today,
    );
    expect(st, isA<Late>());
    final l = st as Late;
    expect(l.daysLate, 10);
    expect(l.cycleDay, 39);
  });

  test('i: open recent period is InPeriod', () {
    final st = computeStatus(
      periods: [
        const Period(start: Day(2026, 11, 9), end: Day(2026, 11, 13)),
        const Period(start: Day(2026, 12, 7)),
      ],
      settings: const UserSettings(),
      today: today,
    );
    expect(st, isA<InPeriod>());
    final p = st as InPeriod;
    expect(p.dayOfPeriod, 3);
    expect(p.cycleDay, 3);
  });

  test('j: stale open period is not InPeriod', () {
    final st = computeStatus(
      periods: [const Period(start: Day(2026, 11, 20))],
      settings: mostly,
      today: today,
    );
    expect(st, isNot(isA<InPeriod>()));
    final u = st as Upcoming;
    expect(u.cycleDay, 20);
    expect(u.next, const DatePrediction(Day(2026, 12, 18), 9));
  });

  test('k: postpartum with one start after birth waits', () {
    final st = computeStatus(
      periods: starts([const Day(2026, 11, 20)]),
      settings: const UserSettings(
        mode: LifeMode.postpartum,
        birthDate: Day(2026, 9, 1),
      ),
      today: today,
    );
    expect(st, isA<PostpartumWaiting>());
    expect((st as PostpartumWaiting).daysSinceLastStart, 19);
  });

  test('l: postpartum with two starts predicts from the single cycle', () {
    final st = computeStatus(
      periods: starts([const Day(2026, 10, 20), const Day(2026, 11, 20)]),
      settings: const UserSettings(
        mode: LifeMode.postpartum,
        birthDate: Day(2026, 9, 1),
        regularity: Regularity.mostly,
      ),
      today: today,
    );
    expect((st as Upcoming).next, const DatePrediction(Day(2026, 12, 21), 12));
  });

  test('m: perimenopause gives min..max range and daysSinceLastStart', () {
    final st = computeStatus(
      periods: starts(d),
      settings: const UserSettings(mode: LifeMode.perimenopause),
      today: today,
    );
    final u = st as Upcoming;
    expect(
      u.next,
      const RangePrediction(Day(2026, 12, 20), Day(2026, 12, 21), rough: false),
    );
    expect(u.daysSinceLastStart, 17);
  });

  test('n: predictions off', () {
    final st = computeStatus(
      periods: starts([const Day(2026, 11, 28)]),
      settings: const UserSettings(showPredictions: false),
      today: today,
    );
    expect(st, isA<PredictionsOff>());
    expect((st as PredictionsOff).cycleDay, 12);
  });

  test('o: regularity no with regular history gives range', () {
    final st = computeStatus(
      periods: starts(d),
      settings: const UserSettings(regularity: Regularity.no),
      today: today,
    );
    expect(
      (st as Upcoming).next,
      const RangePrediction(Day(2026, 12, 20), Day(2026, 12, 21), rough: false),
    );
  });

  test('p: past end of range gives Late', () {
    final st = computeStatus(
      periods: starts(e),
      settings: const UserSettings(),
      today: const Day(2026, 12, 25),
    );
    expect(st, isA<Late>());
    expect((st as Late).daysLate, 5);
  });

  test('q: future period is ignored', () {
    checkB(
      computeStatus(
        periods: starts([const Day(2026, 11, 28), const Day(2026, 12, 15)]),
        settings: mostly,
        today: today,
      ),
    );
  });

  test('effectiveEnd / coversDay helpers', () {
    final open = const Period(start: Day(2026, 11, 20));
    expect(effectiveEnd(open, 5, today), const Day(2026, 11, 24));
    expect(coversDay(open, const Day(2026, 11, 24), 5, today), isTrue);
    expect(coversDay(open, const Day(2026, 11, 25), 5, today), isFalse);
    final fresh = const Period(start: Day(2026, 12, 7));
    expect(coversDay(fresh, today, 5, today), isTrue);
  });

  const pp = UserSettings(
    mode: LifeMode.postpartum,
    birthDate: Day(2026, 9, 1),
  );

  test('postpartum with no periods waits', () {
    final st = computeStatus(periods: [], settings: pp, today: today);
    expect(st, const PostpartumWaiting());
  });

  test('postpartum with only periods before birth waits', () {
    final st = computeStatus(
      periods: starts([const Day(2026, 6, 1)]),
      settings: pp,
      today: today,
    );
    expect(st, const PostpartumWaiting());
  });

  test('open period: 13 days is InPeriod, 14 days is not', () {
    final a = computeStatus(
      periods: [Period(start: today.addDays(-13))],
      settings: const UserSettings(),
      today: today,
    );
    expect(a, isA<InPeriod>());
    expect((a as InPeriod).daysSinceLastStart, 13);
    final b = computeStatus(
      periods: [Period(start: today.addDays(-14))],
      settings: const UserSettings(),
      today: today,
    );
    expect(b, isNot(isA<InPeriod>()));
  });

  test('Late carries daysSinceLastStart', () {
    final st = computeStatus(
      periods: starts([const Day(2026, 11, 1)]),
      settings: mostly,
      today: today,
    );
    expect((st as Late).daysSinceLastStart, 38);
  });
}
