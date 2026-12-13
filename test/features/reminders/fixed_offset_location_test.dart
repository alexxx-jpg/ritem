import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/features/reminders/reminder_scheduler.dart';
import 'package:timezone/data/latest_10y.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

void main() {
  setUpAll(tzdata.initializeTimeZones);

  test('whole-hour offsets map to Etc/GMT with inverted sign', () {
    expect(fixedOffsetLocation(const Duration(hours: 1)).name, 'Etc/GMT-1');
    expect(fixedOffsetLocation(const Duration(hours: -5)).name, 'Etc/GMT+5');
    expect(fixedOffsetLocation(const Duration(hours: 14)).name, 'Etc/GMT-14');
    expect(fixedOffsetLocation(const Duration(hours: -12)).name, 'Etc/GMT+12');
  });

  test('the location really has that offset', () {
    final loc = fixedOffsetLocation(const Duration(hours: 1));
    final t = tz.TZDateTime.utc(2026, 12, 9, 12);
    expect(tz.TZDateTime.from(t, loc).hour, 13);
  });

  test('zero, fractional and out-of-range offsets fall back to UTC', () {
    expect(fixedOffsetLocation(Duration.zero), same(tz.UTC));
    expect(
      fixedOffsetLocation(const Duration(hours: 5, minutes: 30)),
      same(tz.UTC),
    );
    expect(
      fixedOffsetLocation(const Duration(hours: -3, minutes: -30)),
      same(tz.UTC),
    );
    expect(fixedOffsetLocation(const Duration(hours: 15)), same(tz.UTC));
  });
}
