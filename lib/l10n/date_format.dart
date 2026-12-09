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
