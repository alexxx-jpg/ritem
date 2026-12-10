import '../../core/day.dart';
import '../../core/db/log_repository.dart';
import '../../core/model/log_category.dart';
import '../../core/model/period.dart';
import '../../core/model/user_settings.dart';
import '../../core/prediction/cycle_math.dart';
import '../../core/prediction/cycle_status.dart';
import '../../core/prediction/predictor.dart';

/// Kategorije, ki štejejo v pogostost simptomov po fazah.
const kInsightCategories = {
  LogCategory.pain,
  LogCategory.mood,
  LogCategory.energy,
  LogCategory.sleep,
  LogCategory.skin,
  LogCategory.discharge,
  LogCategory.hotFlashes,
  LogCategory.nightSweats,
};

const _kMaxRecent = 12;
const _kMaxPerPhase = 3;

class CycleRecord {
  const CycleRecord({
    required this.start,
    required this.length,
    required this.periodLength,
    required this.counted,
  });
  final Day start;
  final int length;
  final int? periodLength;
  final bool counted;

  @override
  bool operator ==(Object other) =>
      other is CycleRecord &&
      other.start == start &&
      other.length == length &&
      other.periodLength == periodLength &&
      other.counted == counted;

  @override
  int get hashCode => Object.hash(start, length, periodLength, counted);

  @override
  String toString() =>
      'CycleRecord($start, $length, period: $periodLength, counted: $counted)';
}

class CycleStats {
  const CycleStats({
    required this.averageCycle,
    required this.shortest,
    required this.longest,
    required this.variability,
  });
  final int averageCycle;
  final int shortest;
  final int longest;
  final int variability;

  @override
  bool operator ==(Object other) =>
      other is CycleStats &&
      other.averageCycle == averageCycle &&
      other.shortest == shortest &&
      other.longest == longest &&
      other.variability == variability;

  @override
  int get hashCode => Object.hash(averageCycle, shortest, longest, variability);

  @override
  String toString() =>
      'CycleStats(avg: $averageCycle, min: $shortest, max: $longest, '
      'var: $variability)';
}

class SymptomCount {
  const SymptomCount(this.category, this.value, this.count);
  final LogCategory category;
  final String value;
  final int count;

  @override
  bool operator ==(Object other) =>
      other is SymptomCount &&
      other.category == category &&
      other.value == value &&
      other.count == count;

  @override
  int get hashCode => Object.hash(category, value, count);

  @override
  String toString() => 'SymptomCount($category, $value, $count)';
}

class Insights {
  const Insights({
    required this.cycles,
    required this.cycleStats,
    required this.averagePeriod,
    required this.topSymptoms,
  });
  final List<CycleRecord> cycles;
  final CycleStats? cycleStats;
  final int? averagePeriod;
  final Map<CyclePhase, List<SymptomCount>> topSymptoms;

  bool get isEmpty => cycles.isEmpty;

  @override
  bool operator ==(Object other) =>
      other is Insights &&
      _listEq(other.cycles, cycles) &&
      other.cycleStats == cycleStats &&
      other.averagePeriod == averagePeriod &&
      _mapEq(other.topSymptoms, topSymptoms);

  @override
  int get hashCode => Object.hash(
    Object.hashAll(cycles),
    cycleStats,
    averagePeriod,
    Object.hashAll([
      for (final e in topSymptoms.entries)
        Object.hash(e.key, Object.hashAll(e.value)),
    ]),
  );
}

bool _listEq<T>(List<T> a, List<T> b) {
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

bool _mapEq(
  Map<CyclePhase, List<SymptomCount>> a,
  Map<CyclePhase, List<SymptomCount>> b,
) {
  if (a.length != b.length) return false;
  for (final e in a.entries) {
    final o = b[e.key];
    if (o == null || !_listEq(e.value, o)) return false;
  }
  return true;
}

List<T> _lastN<T>(List<T> l) =>
    l.length > _kMaxRecent ? l.sublist(l.length - _kMaxRecent) : l;

int _avg(Iterable<int> xs) => (xs.reduce((a, b) => a + b) / xs.length).round();

Insights computeInsights({
  required List<Period> periods,
  required List<LogRecord> entries,
  required UserSettings settings,
  required Day today,
}) {
  final ps = periods.where((p) => p.start.isSameOrBefore(today)).toList()
    ..sort((a, b) => a.start.compareTo(b.start));

  bool freshOpen(Period p) =>
      p.isOpen && today.differenceInDays(p.start) < kOpenPeriodMaxDays;
  int? lengthOf(Period p) => freshOpen(p)
      ? null
      : effectiveEnd(
              p,
              settings.periodLength,
              today,
            ).differenceInDays(p.start) +
            1;

  // Zaključeni cikli, od najstarejšega.
  final lengths = cycleLengths([for (final p in ps) p.start]);
  final all = <CycleRecord>[
    for (var i = 0; i < lengths.length; i++)
      CycleRecord(
        start: ps[i].start,
        length: lengths[i],
        periodLength: lengthOf(ps[i]),
        counted: validCycles([lengths[i]]).isNotEmpty,
      ),
  ];
  final cycles = all.reversed.take(_kMaxRecent).toList();

  final counted = _lastN([
    for (final c in all)
      if (c.counted) c.length,
  ]);
  final stats = counted.isEmpty
      ? null
      : () {
          final lo = counted.reduce((a, b) => a < b ? a : b);
          final hi = counted.reduce((a, b) => a > b ? a : b);
          return CycleStats(
            averageCycle: _avg(counted),
            shortest: lo,
            longest: hi,
            variability: hi - lo,
          );
        }();

  final periodLengths = _lastN([for (final p in ps) ?lengthOf(p)]);
  final averagePeriod = periodLengths.isEmpty ? null : _avg(periodLengths);

  CyclePhase? phaseOf(Day d) {
    for (final p in ps) {
      if (coversDay(p, d, settings.periodLength, today)) {
        return CyclePhase.menstruation;
      }
    }
    for (var i = 0; i + 1 < ps.length; i++) {
      final s = ps[i].start;
      final next = ps[i + 1].start;
      if (d.isBefore(s) || !d.isBefore(next)) continue;
      final ov = next.addDays(-14);
      if (d.isAfter(ov)) return CyclePhase.luteal;
      if (d.isBefore(ov.addDays(-5))) return CyclePhase.follicular;
      return CyclePhase.ovulationEstimate;
    }
    return null;
  }

  final counts = <CyclePhase, Map<(LogCategory, String), int>>{};
  for (final e in entries) {
    if (!kInsightCategories.contains(e.category)) continue;
    final phase = phaseOf(e.day);
    if (phase == null) continue;
    final m = counts.putIfAbsent(phase, () => {});
    m.update((e.category, e.value), (n) => n + 1, ifAbsent: () => 1);
  }
  int optionRank(LogCategory c, String v) {
    final i = c.options.indexOf(v);
    return i < 0 ? c.options.length : i;
  }

  final top = <CyclePhase, List<SymptomCount>>{};
  for (final e in counts.entries) {
    final list =
        [
          for (final s in e.value.entries)
            SymptomCount(s.key.$1, s.key.$2, s.value),
        ]..sort((a, b) {
          var c = b.count.compareTo(a.count);
          if (c == 0) c = a.category.index.compareTo(b.category.index);
          if (c == 0) {
            c = optionRank(
              a.category,
              a.value,
            ).compareTo(optionRank(b.category, b.value));
          }
          return c;
        });
    top[e.key] = list.take(_kMaxPerPhase).toList();
  }

  return Insights(
    cycles: cycles,
    cycleStats: stats,
    averagePeriod: averagePeriod,
    topSymptoms: top,
  );
}
