import '../day.dart';
import '../model/enums.dart';
import '../model/period.dart';
import '../model/user_settings.dart';
import 'cycle_math.dart';
import 'cycle_status.dart';

/// Odprta menstruacija, ki traja vsaj toliko dni, se šteje za pozabljeno.
const kOpenPeriodMaxDays = 14;

/// Zadnji dan menstruacije [p] za namen prikaza.
///
/// Zaprta: `end`. Odprta in sveža (< [kOpenPeriodMaxDays] dni): [today]
/// (še teče). Odprta in stara: `start + periodLength − 1`.
Day effectiveEnd(Period p, int periodLength, Day today) {
  final end = p.end;
  if (end != null) return end;
  if (today.differenceInDays(p.start) < kOpenPeriodMaxDays) return today;
  return p.start.addDays(periodLength - 1);
}

/// Ali menstruacija [p] pokriva dan [day] (glede na današnji dan [today]).
bool coversDay(Period p, Day day, int periodLength, Day today) =>
    day.isSameOrAfter(p.start) &&
    day.isSameOrBefore(effectiveEnd(p, periodLength, today));

CycleStatus computeStatus({
  required List<Period> periods,
  required UserSettings settings,
  required Day today,
}) {
  final upToToday = periods.where((p) => p.start.isSameOrBefore(today)).toList()
    ..sort((a, b) => a.start.compareTo(b.start));
  final postpartum = settings.mode == LifeMode.postpartum;
  if (upToToday.isEmpty && !postpartum) return const NoData();

  final birth = settings.birthDate;
  final considered = postpartum && birth != null
      ? upToToday.where((p) => p.start.isAfter(birth)).toList()
      : upToToday;

  if (postpartum && considered.length < 2) {
    return PostpartumWaiting(
      daysSinceLastStart: considered.isEmpty
          ? null
          : today.differenceInDays(considered.last.start),
    );
  }

  final lastPeriod = considered.last;
  final last = lastPeriod.start;
  final cycleDay = today.differenceInDays(last) + 1;
  final since = today.differenceInDays(last);
  final inPeriod = coversDay(lastPeriod, today, settings.periodLength, today);

  if (!settings.showPredictions) {
    if (inPeriod) {
      return InPeriod(
        dayOfPeriod: cycleDay,
        cycleDay: cycleDay,
        expectedCycleLength: settings.cycleLength,
        daysSinceLastStart: since,
      );
    }
    return PredictionsOff(cycleDay: cycleDay, daysSinceLastStart: since);
  }

  final valid = validCycles(
    cycleLengths(considered.map((p) => p.start).toList()),
  );
  final recent = valid.length > 6 ? valid.sublist(valid.length - 6) : valid;
  final perimenopause = settings.mode == LifeMode.perimenopause;

  late final int length;
  late final Prediction next;
  late final int expected;

  Day plus(int n) => last.addDays(n);
  RangePrediction rough(int l) =>
      RangePrediction(plus(l - 7), plus(l + 7), rough: true);

  if (recent.length >= 2) {
    length = weightedCycleLength(recent);
    final mn = recent.reduce((a, b) => a < b ? a : b);
    final mx = recent.reduce((a, b) => a > b ? a : b);
    final irregular =
        mx - mn > 7 || settings.regularity == Regularity.no || perimenopause;
    if (irregular) {
      next = RangePrediction(plus(mn), plus(mx), rough: false);
      expected = ((mn + mx) / 2).round();
    } else {
      next = DatePrediction(plus(length), plus(length).differenceInDays(today));
      expected = length;
    }
  } else {
    length = recent.isEmpty ? settings.cycleLength : recent.first;
    final asDate = settings.regularity == Regularity.mostly && !perimenopause;
    if (asDate) {
      next = DatePrediction(plus(length), plus(length).differenceInDays(today));
    } else {
      next = rough(length);
    }
    expected = length;
  }

  if (inPeriod) {
    return InPeriod(
      dayOfPeriod: cycleDay,
      cycleDay: cycleDay,
      expectedCycleLength: expected,
      next: next,
      daysSinceLastStart: since,
    );
  }

  switch (next) {
    case DatePrediction(:final day):
      if (today.isAfter(day)) {
        return Late(
          daysLate: today.differenceInDays(day),
          cycleDay: cycleDay,
          daysSinceLastStart: since,
        );
      }
      final ovulation = day.addDays(-14);
      final fertile = (from: ovulation.addDays(-5), to: ovulation);
      final phase = today.isBefore(fertile.from)
          ? CyclePhase.follicular
          : today.isAfter(fertile.to)
          ? CyclePhase.luteal
          : CyclePhase.ovulationEstimate;
      return Upcoming(
        cycleDay: cycleDay,
        expectedCycleLength: expected,
        next: next,
        phase: phase,
        fertileWindow: fertile,
        ovulationEstimate: ovulation,
        daysSinceLastStart: since,
      );
    case RangePrediction(:final to):
      if (today.isAfter(to)) {
        return Late(
          daysLate: today.differenceInDays(to),
          cycleDay: cycleDay,
          daysSinceLastStart: since,
        );
      }
      return Upcoming(
        cycleDay: cycleDay,
        expectedCycleLength: expected,
        next: next,
        daysSinceLastStart: since,
      );
  }
}
