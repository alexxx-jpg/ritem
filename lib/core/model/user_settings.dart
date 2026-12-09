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
  }) : assert(cycleLength >= 15 && cycleLength <= 90),
       assert(periodLength >= 1 && periodLength <= 14);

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
      other.fertileDisclaimerSeen == fertileDisclaimerSeen;

  @override
  int get hashCode => Object.hash(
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
  );
}
