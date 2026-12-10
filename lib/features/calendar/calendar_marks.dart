import '../../core/day.dart';
import '../../core/model/log_category.dart';
import '../../core/model/period.dart';
import '../../core/model/user_settings.dart';
import '../../core/prediction/cycle_status.dart';
import '../../core/prediction/predictor.dart';

/// Oznake enega dne v koledarju.
class DayMarks {
  const DayMarks({
    this.period = false,
    this.predictedPeriod = false,
    this.possibleStart = false,
    this.fertile = false,
    this.ovulation = false,
    this.hasEntries = false,
    this.sex = false,
  });

  static const none = DayMarks();

  final bool period;
  final bool predictedPeriod;
  final bool possibleStart;
  final bool fertile;
  final bool ovulation;
  final bool hasEntries;
  final bool sex;

  bool get isEmpty => this == none;

  DayMarks _copy({
    bool? period,
    bool? predictedPeriod,
    bool? possibleStart,
    bool? fertile,
    bool? ovulation,
    bool? hasEntries,
    bool? sex,
  }) => DayMarks(
    period: period ?? this.period,
    predictedPeriod: predictedPeriod ?? this.predictedPeriod,
    possibleStart: possibleStart ?? this.possibleStart,
    fertile: fertile ?? this.fertile,
    ovulation: ovulation ?? this.ovulation,
    hasEntries: hasEntries ?? this.hasEntries,
    sex: sex ?? this.sex,
  );

  @override
  bool operator ==(Object other) =>
      other is DayMarks &&
      other.period == period &&
      other.predictedPeriod == predictedPeriod &&
      other.possibleStart == possibleStart &&
      other.fertile == fertile &&
      other.ovulation == ovulation &&
      other.hasEntries == hasEntries &&
      other.sex == sex;

  @override
  int get hashCode => Object.hash(
    period,
    predictedPeriod,
    possibleStart,
    fertile,
    ovulation,
    hasEntries,
    sex,
  );

  @override
  String toString() =>
      'DayMarks(period: $period, predictedPeriod: $predictedPeriod, '
      'possibleStart: $possibleStart, fertile: $fertile, '
      'ovulation: $ovulation, hasEntries: $hasEntries, sex: $sex)';
}

/// Oznake dni v [from]..[to] (vključno); vsebuje samo dneve z vsaj eno oznako.
Map<Day, DayMarks> calendarMarks({
  required List<Period> periods,
  required UserSettings settings,
  required Day today,
  required Set<Day> entryDays,
  Set<Day> sexDays = const {},
  required Day from,
  required Day to,
}) {
  final marks = <Day, DayMarks>{};
  bool inRange(Day d) => d.isSameOrAfter(from) && d.isSameOrBefore(to);
  void update(Day d, DayMarks Function(DayMarks) f) {
    if (!inRange(d)) return;
    marks[d] = f(marks[d] ?? DayMarks.none);
  }

  bool isPeriod(Day d) =>
      periods.any((p) => coversDay(p, d, settings.periodLength, today));

  for (var d = from; d.isSameOrBefore(to); d = d.addDays(1)) {
    if (isPeriod(d)) update(d, (m) => m._copy(period: true));
  }
  for (final d in entryDays) {
    update(d, (m) => m._copy(hasEntries: true));
  }
  if (settings.categories.contains(LogCategory.sex)) {
    for (final d in sexDays) {
      update(d, (m) => m._copy(sex: true));
    }
  }

  final status = computeStatus(
    periods: periods,
    settings: settings,
    today: today,
  );
  final (Prediction? next, int cycleLength) = switch (status) {
    Upcoming(:final next, :final expectedCycleLength) => (
      next,
      expectedCycleLength,
    ),
    InPeriod(:final next, :final expectedCycleLength) => (
      next,
      expectedCycleLength,
    ),
    _ => (null, 0),
  };

  switch (next) {
    case DatePrediction(day: final s0):
      final starts = periods
          .map((p) => p.start)
          .where((s) => s.isSameOrBefore(today))
          .toList();
      Day? lastStart;
      for (final s in starts) {
        if (lastStart == null || s.isAfter(lastStart)) lastStart = s;
      }
      for (var k = 0; k < 3; k++) {
        final s = s0.addDays(k * cycleLength);
        for (var i = 0; i < settings.periodLength; i++) {
          final d = s.addDays(i);
          if (d.isAfter(today) && !_isPeriodMark(marks[d])) {
            update(d, (m) => m._copy(predictedPeriod: true));
          }
        }
        final ov = s.addDays(-14);
        for (var i = -5; i <= 0; i++) {
          final d = ov.addDays(i);
          if (lastStart != null &&
              d.isSameOrAfter(lastStart) &&
              !_isPeriodMark(marks[d])) {
            update(d, (m) => m._copy(fertile: true, ovulation: i == 0));
          }
        }
      }
    case RangePrediction(from: final a, to: final b):
      for (var d = a; d.isSameOrBefore(b); d = d.addDays(1)) {
        if (d.isAfter(today)) update(d, (m) => m._copy(possibleStart: true));
      }
    case null:
      break;
  }
  return marks;
}

bool _isPeriodMark(DayMarks? m) => m != null && m.period;
