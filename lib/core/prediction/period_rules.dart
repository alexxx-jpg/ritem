import '../day.dart';
import '../model/period.dart';
import 'predictor.dart';

/// Predpostavljen konec menstruacije, ki se začne na [start].
///
/// Z [nextStart] je to `min(start + periodLength − 1, nextStart − 1)`. Brez
/// njega `start + periodLength − 1`, če je ta dan pred [today], sicer `null`
/// (menstruacija morda še teče).
Day? assumedEnd(Day start, int periodLength, Day today, {Day? nextStart}) {
  final byLength = start.addDays(periodLength - 1);
  if (nextStart != null) {
    final beforeNext = nextStart.addDays(-1);
    return beforeNext.isBefore(byLength) ? beforeNext : byLength;
  }
  return byLength.isBefore(today) ? byLength : null;
}

/// Menstruacije iz množice dni: strnjeni nizi zaporednih dni, urejeni po
/// začetku. Vsaka je zaprta, razen niza, ki vsebuje [openStart] in se konča
/// na [today]: ta ostane odprta. Vrnjene menstruacije nimajo `id`.
List<Period> periodsFromDays(
  Set<Day> days, {
  required Day today,
  Day? openStart,
}) {
  final sorted = days.toList()..sort((a, b) => a.compareTo(b));
  final result = <Period>[];
  var i = 0;
  while (i < sorted.length) {
    final start = sorted[i];
    var end = start;
    while (i + 1 < sorted.length && sorted[i + 1] == end.addDays(1)) {
      end = sorted[++i];
    }
    i++;
    final isOpen =
        openStart != null &&
        end == today &&
        today.differenceInDays(start) < kOpenPeriodMaxDays &&
        !openStart.isBefore(start) &&
        !openStart.isAfter(end);
    result.add(Period(start: start, end: isOpen ? null : end));
  }
  return result;
}
