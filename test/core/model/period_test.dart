import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/model/period.dart';

void main() {
  test('Period.isOpen', () {
    expect(const Period(start: Day(2026, 12, 7)).isOpen, isTrue);
    expect(
      const Period(start: Day(2026, 12, 7), end: Day(2026, 12, 11)).isOpen,
      isFalse,
    );
  });
  test('equality and hashCode', () {
    const a = Period(id: 1, start: Day(2026, 12, 7), end: Day(2026, 12, 11));
    const b = Period(id: 1, start: Day(2026, 12, 7), end: Day(2026, 12, 11));
    expect(a, b);
    expect(a.hashCode, b.hashCode);
    expect(a, isNot(const Period(start: Day(2026, 12, 7))));
  });
  test('copyWith can set and clear end', () {
    const p = Period(start: Day(2026, 12, 7));
    final closed = p.copyWith(end: const Day(2026, 12, 11));
    expect(closed.end, const Day(2026, 12, 11));
    expect(closed.copyWith(end: null).isOpen, isTrue);
    expect(closed.copyWith(id: 3).id, 3);
    expect(closed.copyWith().end, const Day(2026, 12, 11));
  });
}
