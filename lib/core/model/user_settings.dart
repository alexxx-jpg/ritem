import 'package:flutter/foundation.dart';

import '../day.dart';
import 'enums.dart';
import 'log_category.dart';

const Object _unset = Object();

class UserSettings {
  const UserSettings({
    this.name,
    this.mode = LifeMode.tracking,
    this.cycleLength = 28,
    this.periodLength = 5,
    this.regularity = Regularity.unknown,
    this.categories = const {
      LogCategory.flow,
      LogCategory.pain,
      LogCategory.mood,
    },
    this.showPredictions = true,
    this.birthDate,
    this.onboardingDone = false,
    this.periodReminder = true,
    this.theme = ThemePref.dark,
    this.localeCode,
    this.fertileDisclaimerSeen = false,
    this.periodReminderDays = 2,
    this.periodReminderMinutes = 540,
    this.dailyReminder = false,
    this.dailyReminderMinutes = 1200,
    this.pillReminder = false,
    this.pillReminderMinutes = 1260,
    this.descriptiveReminders = false,
    this.lockEnabled = false,
    this.biometricUnlock = false,
    this.style = VisualStyle.classic,
  }) : assert(cycleLength >= 15 && cycleLength <= 90),
       assert(periodLength >= 1 && periodLength <= 14),
       assert(periodReminderDays >= 1 && periodReminderDays <= 7),
       assert(periodReminderMinutes >= 0 && periodReminderMinutes <= 1439),
       assert(dailyReminderMinutes >= 0 && dailyReminderMinutes <= 1439),
       assert(pillReminderMinutes >= 0 && pillReminderMinutes <= 1439);

  final String? name;
  final LifeMode mode;
  final int cycleLength;
  final int periodLength;
  final Regularity regularity;
  final Set<LogCategory> categories;
  final bool showPredictions;
  final Day? birthDate;
  final bool onboardingDone;
  final bool periodReminder;
  final ThemePref theme;
  final String? localeCode;
  final bool fertileDisclaimerSeen;
  final int periodReminderDays;
  final int periodReminderMinutes;
  final bool dailyReminder;
  final int dailyReminderMinutes;
  final bool pillReminder;
  final int pillReminderMinutes;
  final bool descriptiveReminders;
  final bool lockEnabled;
  final bool biometricUnlock;

  /// Vizualni slog. Privzeta vrednost konstruktorja je `classic` (nova
  /// namestitev, ki slog izbere v čarovniku), shranjene nastavitve brez
  /// ključa `style` pa se naložijo kot `fun`: obstoječe uporabnice ob
  /// posodobitvi dobijo novi slog (odločitev načrta Z, `SettingsRepository`).
  final VisualStyle style;

  /// For nullable fields (`name`, `birthDate`, `localeCode`), omitting the
  /// argument keeps the current value; passing `null` clears it.
  UserSettings copyWith({
    Object? name = _unset,
    LifeMode? mode,
    int? cycleLength,
    int? periodLength,
    Regularity? regularity,
    Set<LogCategory>? categories,
    bool? showPredictions,
    Object? birthDate = _unset,
    bool? onboardingDone,
    bool? periodReminder,
    ThemePref? theme,
    Object? localeCode = _unset,
    bool? fertileDisclaimerSeen,
    int? periodReminderDays,
    int? periodReminderMinutes,
    bool? dailyReminder,
    int? dailyReminderMinutes,
    bool? pillReminder,
    int? pillReminderMinutes,
    bool? descriptiveReminders,
    bool? lockEnabled,
    bool? biometricUnlock,
    VisualStyle? style,
  }) => UserSettings(
    name: identical(name, _unset) ? this.name : name as String?,
    mode: mode ?? this.mode,
    cycleLength: cycleLength ?? this.cycleLength,
    periodLength: periodLength ?? this.periodLength,
    regularity: regularity ?? this.regularity,
    categories: categories ?? this.categories,
    showPredictions: showPredictions ?? this.showPredictions,
    birthDate: identical(birthDate, _unset)
        ? this.birthDate
        : birthDate as Day?,
    onboardingDone: onboardingDone ?? this.onboardingDone,
    periodReminder: periodReminder ?? this.periodReminder,
    theme: theme ?? this.theme,
    localeCode: identical(localeCode, _unset)
        ? this.localeCode
        : localeCode as String?,
    fertileDisclaimerSeen: fertileDisclaimerSeen ?? this.fertileDisclaimerSeen,
    periodReminderDays: periodReminderDays ?? this.periodReminderDays,
    periodReminderMinutes: periodReminderMinutes ?? this.periodReminderMinutes,
    dailyReminder: dailyReminder ?? this.dailyReminder,
    dailyReminderMinutes: dailyReminderMinutes ?? this.dailyReminderMinutes,
    pillReminder: pillReminder ?? this.pillReminder,
    pillReminderMinutes: pillReminderMinutes ?? this.pillReminderMinutes,
    descriptiveReminders: descriptiveReminders ?? this.descriptiveReminders,
    lockEnabled: lockEnabled ?? this.lockEnabled,
    biometricUnlock: biometricUnlock ?? this.biometricUnlock,
    style: style ?? this.style,
  );

  @override
  bool operator ==(Object other) =>
      other is UserSettings &&
      other.name == name &&
      other.mode == mode &&
      other.cycleLength == cycleLength &&
      other.periodLength == periodLength &&
      other.regularity == regularity &&
      setEquals(other.categories, categories) &&
      other.showPredictions == showPredictions &&
      other.birthDate == birthDate &&
      other.onboardingDone == onboardingDone &&
      other.periodReminder == periodReminder &&
      other.theme == theme &&
      other.localeCode == localeCode &&
      other.fertileDisclaimerSeen == fertileDisclaimerSeen &&
      other.periodReminderDays == periodReminderDays &&
      other.periodReminderMinutes == periodReminderMinutes &&
      other.dailyReminder == dailyReminder &&
      other.dailyReminderMinutes == dailyReminderMinutes &&
      other.pillReminder == pillReminder &&
      other.pillReminderMinutes == pillReminderMinutes &&
      other.descriptiveReminders == descriptiveReminders &&
      other.lockEnabled == lockEnabled &&
      other.biometricUnlock == biometricUnlock &&
      other.style == style;

  @override
  int get hashCode => Object.hashAll([
    name,
    mode,
    cycleLength,
    periodLength,
    regularity,
    // XOR of member hashes: order-independent.
    categories.fold<int>(0, (h, c) => h ^ c.hashCode),
    showPredictions,
    birthDate,
    onboardingDone,
    periodReminder,
    theme,
    localeCode,
    fertileDisclaimerSeen,
    periodReminderDays,
    periodReminderMinutes,
    dailyReminder,
    dailyReminderMinutes,
    pillReminder,
    pillReminderMinutes,
    descriptiveReminders,
    lockEnabled,
    biometricUnlock,
    style,
  ]);
}
