import '../day.dart';

enum CyclePhase { menstruation, follicular, ovulationEstimate, luteal }

sealed class Prediction {
  const Prediction();
}

class DatePrediction extends Prediction {
  const DatePrediction(this.day, this.daysUntil);
  final Day day;
  final int daysUntil;

  @override
  bool operator ==(Object other) =>
      other is DatePrediction &&
      other.day == day &&
      other.daysUntil == daysUntil;

  @override
  int get hashCode => Object.hash(day, daysUntil);

  @override
  String toString() => 'DatePrediction($day, $daysUntil)';
}

class RangePrediction extends Prediction {
  const RangePrediction(this.from, this.to, {required this.rough});
  final Day from;
  final Day to;
  final bool rough;

  @override
  bool operator ==(Object other) =>
      other is RangePrediction &&
      other.from == from &&
      other.to == to &&
      other.rough == rough;

  @override
  int get hashCode => Object.hash(from, to, rough);

  @override
  String toString() => 'RangePrediction($from, $to, rough: $rough)';
}

sealed class CycleStatus {
  const CycleStatus();
}

class NoData extends CycleStatus {
  const NoData();

  @override
  bool operator ==(Object other) => other is NoData;

  @override
  int get hashCode => (NoData).hashCode;

  @override
  String toString() => 'NoData()';
}

class PostpartumWaiting extends CycleStatus {
  const PostpartumWaiting({this.daysSinceLastStart});
  final int? daysSinceLastStart;

  @override
  bool operator ==(Object other) =>
      other is PostpartumWaiting &&
      other.daysSinceLastStart == daysSinceLastStart;

  @override
  int get hashCode => Object.hash(PostpartumWaiting, daysSinceLastStart);

  @override
  String toString() =>
      'PostpartumWaiting(daysSinceLastStart: $daysSinceLastStart)';
}

class PredictionsOff extends CycleStatus {
  const PredictionsOff({required this.cycleDay, this.daysSinceLastStart});
  final int cycleDay;
  final int? daysSinceLastStart;

  @override
  bool operator ==(Object other) =>
      other is PredictionsOff &&
      other.cycleDay == cycleDay &&
      other.daysSinceLastStart == daysSinceLastStart;

  @override
  int get hashCode => Object.hash(PredictionsOff, cycleDay, daysSinceLastStart);

  @override
  String toString() =>
      'PredictionsOff(cycleDay: $cycleDay, daysSinceLastStart: $daysSinceLastStart)';
}

class InPeriod extends CycleStatus {
  const InPeriod({
    required this.dayOfPeriod,
    required this.cycleDay,
    required this.expectedCycleLength,
    this.next,
    this.daysSinceLastStart,
  });
  final int dayOfPeriod;
  final int cycleDay;
  final int expectedCycleLength;
  final Prediction? next;
  final int? daysSinceLastStart;

  @override
  bool operator ==(Object other) =>
      other is InPeriod &&
      other.dayOfPeriod == dayOfPeriod &&
      other.cycleDay == cycleDay &&
      other.expectedCycleLength == expectedCycleLength &&
      other.next == next &&
      other.daysSinceLastStart == daysSinceLastStart;

  @override
  int get hashCode => Object.hash(
    InPeriod,
    dayOfPeriod,
    cycleDay,
    expectedCycleLength,
    next,
    daysSinceLastStart,
  );

  @override
  String toString() =>
      'InPeriod(dayOfPeriod: $dayOfPeriod, cycleDay: $cycleDay, '
      'expectedCycleLength: $expectedCycleLength, next: $next, '
      'daysSinceLastStart: $daysSinceLastStart)';
}

class Upcoming extends CycleStatus {
  const Upcoming({
    required this.cycleDay,
    required this.expectedCycleLength,
    required this.next,
    this.phase,
    this.fertileWindow,
    this.ovulationEstimate,
    this.daysSinceLastStart,
  });
  final int cycleDay;
  final int expectedCycleLength;
  final Prediction next;
  final CyclePhase? phase;
  final ({Day from, Day to})? fertileWindow;
  final Day? ovulationEstimate;
  final int? daysSinceLastStart;

  @override
  bool operator ==(Object other) =>
      other is Upcoming &&
      other.cycleDay == cycleDay &&
      other.expectedCycleLength == expectedCycleLength &&
      other.next == next &&
      other.phase == phase &&
      other.fertileWindow == fertileWindow &&
      other.ovulationEstimate == ovulationEstimate &&
      other.daysSinceLastStart == daysSinceLastStart;

  @override
  int get hashCode => Object.hash(
    Upcoming,
    cycleDay,
    expectedCycleLength,
    next,
    phase,
    fertileWindow,
    ovulationEstimate,
    daysSinceLastStart,
  );

  @override
  String toString() =>
      'Upcoming(cycleDay: $cycleDay, expectedCycleLength: $expectedCycleLength, '
      'next: $next, phase: $phase, fertileWindow: $fertileWindow, '
      'ovulationEstimate: $ovulationEstimate, '
      'daysSinceLastStart: $daysSinceLastStart)';
}

class Late extends CycleStatus {
  const Late({
    required this.daysLate,
    required this.cycleDay,
    this.daysSinceLastStart,
  });
  final int daysLate;
  final int cycleDay;
  final int? daysSinceLastStart;

  @override
  bool operator ==(Object other) =>
      other is Late &&
      other.daysLate == daysLate &&
      other.cycleDay == cycleDay &&
      other.daysSinceLastStart == daysSinceLastStart;

  @override
  int get hashCode => Object.hash(Late, daysLate, cycleDay, daysSinceLastStart);

  @override
  String toString() =>
      'Late(daysLate: $daysLate, cycleDay: $cycleDay, '
      'daysSinceLastStart: $daysSinceLastStart)';
}
