import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/prediction/cycle_math.dart';

void main() {
  test('weighted average favours recent cycles', () {
    expect(weightedCycleLength([28, 29, 28, 28]), 28);
    expect(weightedCycleLength([26, 26, 26, 34]), 29);
  });
  test('outliers excluded from validCycles', () {
    expect(validCycles([14, 28, 120, 28, 30]), [28, 28, 30]);
    expect(weightedCycleLength(validCycles([28, 120, 28, 30])), 29);
  });
  test('only last 6 cycles count', () {
    expect(weightedCycleLength([60, 60, 28, 28, 28, 28, 28, 28]), 28);
  });
  test('cycleLengths from starts', () {
    expect(
      cycleLengths([
        const Day(2026, 8, 1),
        const Day(2026, 8, 29),
        const Day(2026, 9, 27),
      ]),
      [28, 29],
    );
  });
}
