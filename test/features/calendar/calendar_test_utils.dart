import 'package:ritem/core/day.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/core/model/user_settings.dart';

/// Zaprte 5-dnevne menstruacije z danimi začetki.
List<Period> closed(List<Day> starts) => [
  for (final d in starts) Period(start: d, end: d.addDays(4)),
];

final done = const UserSettings().copyWith(onboardingDone: true);
