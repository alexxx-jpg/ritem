import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/model/user_settings.dart';

void main() {
  test('new field defaults', () {
    const s = UserSettings();
    expect(s.periodReminderDays, 2);
    expect(s.periodReminderMinutes, 540);
    expect(s.dailyReminder, false);
    expect(s.dailyReminderMinutes, 1200);
    expect(s.pillReminder, false);
    expect(s.pillReminderMinutes, 1260);
    expect(s.descriptiveReminders, false);
    expect(s.lockEnabled, false);
    expect(s.biometricUnlock, false);
  });

  test('copyWith changes each new field and equality/hash follow', () {
    const base = UserSettings();
    final variants = <UserSettings>[
      base.copyWith(periodReminderDays: 3),
      base.copyWith(periodReminderMinutes: 10),
      base.copyWith(dailyReminder: true),
      base.copyWith(dailyReminderMinutes: 10),
      base.copyWith(pillReminder: true),
      base.copyWith(pillReminderMinutes: 10),
      base.copyWith(descriptiveReminders: true),
      base.copyWith(lockEnabled: true),
      base.copyWith(biometricUnlock: true),
    ];
    for (final v in variants) {
      expect(v, isNot(base));
      expect(v.copyWith(), v);
      expect(v.hashCode, v.copyWith().hashCode);
    }
    expect(base.copyWith(periodReminderDays: 3).periodReminderDays, 3);
    expect(base.copyWith(lockEnabled: true).lockEnabled, true);
  });
}
