import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/day.dart';

void main() {
  test('addDays crosses month and year boundaries', () {
    expect(const Day(2026, 12, 9).addDays(23), const Day(2027, 1, 1));
    expect(const Day(2026, 3, 1).addDays(-1), const Day(2026, 2, 28));
    expect(const Day(2028, 2, 28).addDays(1), const Day(2028, 2, 29));
  });
  test('difference is DST-safe', () {
    // EU DST change 2026-03-29 and 2026-10-25
    expect(const Day(2026, 3, 30).differenceInDays(const Day(2026, 3, 28)), 2);
    expect(
      const Day(2026, 10, 26).differenceInDays(const Day(2026, 10, 24)),
      2,
    );
  });
  test('iso round trip and ordering', () {
    expect(Day.parse('2026-12-09'), const Day(2026, 12, 9));
    expect(const Day(2026, 1, 5).toIso(), '2026-01-05');
    expect(const Day(2026, 1, 5).compareTo(const Day(2026, 1, 6)), lessThan(0));
  });
  test('fromDateTime ignores time of day', () {
    expect(
      Day.fromDateTime(DateTime(2026, 12, 9, 23, 59)),
      const Day(2026, 12, 9),
    );
  });
  test('parse rejects malformed and impossible dates', () {
    expect(() => Day.parse('2026-02-30'), throwsFormatException);
    expect(() => Day.parse('2026-1-05'), throwsFormatException);
    expect(() => Day.parse('09.12.2026'), throwsFormatException);
    expect(() => Day.parse('2026-12-09T10:00'), throwsFormatException);
  });
  test('equality and hashCode', () {
    expect(const Day(2026, 5, 1), Day.parse('2026-05-01'));
    expect(const Day(2026, 5, 1).hashCode, Day.parse('2026-05-01').hashCode);
    expect(const Day(2026, 5, 1) == const Day(2026, 5, 2), isFalse);
  });
  test('calendar helpers', () {
    expect(const Day(2026, 12, 7).weekday, 1);
    expect(const Day(2026, 12, 13).weekday, 7);
    expect(const Day(2028, 2, 10).daysInMonth, 29);
    expect(const Day(2026, 2, 10).daysInMonth, 28);
    expect(const Day(2026, 12, 9).firstOfMonth, const Day(2026, 12, 1));
    expect(const Day(2026, 1, 31).plusMonths(1), const Day(2026, 2, 28));
    expect(const Day(2026, 12, 9).plusMonths(1), const Day(2027, 1, 9));
    expect(const Day(2026, 3, 31).plusMonths(-1), const Day(2026, 2, 28));
  });
}
