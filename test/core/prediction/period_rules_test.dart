import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/core/prediction/period_rules.dart';

void main() {
  const today = Day(2026, 12, 9);
  test('assumedEnd', () {
    expect(
      assumedEnd(const Day(2026, 11, 20), 5, today),
      const Day(2026, 11, 24),
    );
    expect(assumedEnd(const Day(2026, 12, 8), 5, today), isNull);
    expect(
      assumedEnd(
        const Day(2026, 11, 19),
        5,
        today,
        nextStart: const Day(2026, 11, 22),
      ),
      const Day(2026, 11, 21),
    );
    expect(
      assumedEnd(
        const Day(2026, 12, 8),
        5,
        today,
        nextStart: const Day(2026, 12, 9),
      ),
      const Day(2026, 12, 8),
    );
  });
  test('periodsFromDays builds runs', () {
    final d = {for (var i = 0; i < 4; i++) const Day(2026, 11, 29).addDays(i)}
      ..addAll({
        const Day(2026, 12, 7),
        const Day(2026, 12, 8),
        const Day(2026, 12, 9),
      });
    expect(
      periodsFromDays(d, today: today, openStart: const Day(2026, 12, 7)),
      [
        const Period(start: Day(2026, 11, 29), end: Day(2026, 12, 2)),
        const Period(start: Day(2026, 12, 7)),
      ],
    );
    expect(periodsFromDays(d, today: today), [
      const Period(start: Day(2026, 11, 29), end: Day(2026, 12, 2)),
      const Period(start: Day(2026, 12, 7), end: Day(2026, 12, 9)),
    ]);
    expect(
      periodsFromDays(
        {const Day(2026, 12, 6), for (var i = 7; i <= 9; i++) Day(2026, 12, i)},
        today: today,
        openStart: const Day(2026, 12, 7),
      ),
      [const Period(start: Day(2026, 12, 6))],
    );
    expect(periodsFromDays({}, today: today), isEmpty);
  });
  test('periodsFromDays closes a run that would be stale', () {
    final d = {
      for (var i = 20; i <= 30; i++) Day(2026, 11, i),
      for (var i = 1; i <= 9; i++) Day(2026, 12, i),
    };
    expect(
      periodsFromDays(d, today: today, openStart: const Day(2026, 12, 7)),
      [const Period(start: Day(2026, 11, 20), end: Day(2026, 12, 9))],
    );
  });
  test('periodsFromDays keeps a fresh run ending today open on request', () {
    final d = {for (var i = 7; i <= 9; i++) Day(2026, 12, i)};
    expect(periodsFromDays(d, today: today, openRunEndingToday: true), [
      const Period(start: Day(2026, 12, 7)),
    ]);
    expect(periodsFromDays(d, today: today, openRunEndingToday: false), [
      const Period(start: Day(2026, 12, 7), end: Day(2026, 12, 9)),
    ]);
    // Star niz ostane zaprt tudi na zahtevo.
    final stale = {
      for (var i = 20; i <= 30; i++) Day(2026, 11, i),
      for (var i = 1; i <= 9; i++) Day(2026, 12, i),
    };
    expect(periodsFromDays(stale, today: today, openRunEndingToday: true), [
      const Period(start: Day(2026, 11, 20), end: Day(2026, 12, 9)),
    ]);
    // Niz, ki se ne konča danes, ostane zaprt.
    expect(
      periodsFromDays(
        {const Day(2026, 12, 6), const Day(2026, 12, 7)},
        today: today,
        openRunEndingToday: true,
      ),
      [const Period(start: Day(2026, 12, 6), end: Day(2026, 12, 7))],
    );
  });
}
