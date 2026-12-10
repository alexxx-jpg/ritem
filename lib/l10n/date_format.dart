import 'package:intl/intl.dart';

import '../core/day.dart';

/// Vzorec dolgega datuma brez leta (»sreda, 9. december« / »Wednesday, December 9«).
String longDateFormatPattern(String localeCode) =>
    localeCode == 'en' ? 'EEEE, MMMM d' : 'EEEE, d. MMMM';

/// Dolg datum dneva [day] za glave zaslonov.
String formatLongDate(Day day, String localeCode) => DateFormat(
  longDateFormatPattern(localeCode),
  localeCode,
).format(day.toDateTime());

/// Kratek datum: »1. 3.« / »Mar 1«; leto se doda, ko ni leto [today]
/// (»1. 12. 2025« / »Dec 1, 2025«).
String formatShortDate(Day day, String localeCode, {required Day today}) {
  final withYear = day.year != today.year;
  final pattern = localeCode == 'en'
      ? (withYear ? 'MMM d, y' : 'MMM d')
      : (withYear ? 'd. M. y' : 'd. M.');
  return DateFormat(pattern, localeCode).format(day.toDateTime());
}
