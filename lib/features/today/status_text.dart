import 'package:intl/intl.dart';

import '../../core/day.dart';
import '../../core/model/log_category.dart';
import '../../core/prediction/cycle_status.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';

/// Besedilo stanja cikla za zaslon Danes.
///
/// [headline] je prazen, ko naslova ni (izklopljene napovedi). [accentPart]
/// je del [headline], ki se izriše v barvi poudarka (npr. »17 dni«).
({String headline, String? accentPart, String? chip}) describeStatus(
  CycleStatus s,
  AppLocalizations l,
  String localeCode,
) {
  switch (s) {
    case NoData():
      return (headline: l.noDataHint, accentPart: null, chip: null);
    case PostpartumWaiting():
      return (headline: l.postpartumHint, accentPart: null, chip: null);
    case PredictionsOff():
      return (headline: '', accentPart: null, chip: null);
    case InPeriod(:final dayOfPeriod):
      return (
        headline: l.periodDay(dayOfPeriod),
        accentPart: null,
        chip: l.phaseMenstruation,
      );
    case Late(:final daysLate):
      return (headline: l.periodLate(daysLate), accentPart: null, chip: null);
    case Upcoming(:final next, :final phase):
      final chip = phase == null ? null : phaseLabel(l, phase);
      switch (next) {
        case DatePrediction(:final daysUntil) when daysUntil == 0:
          return (
            headline: l.periodToday,
            accentPart: l.periodTodayAccent,
            chip: chip,
          );
        case DatePrediction(:final daysUntil):
          return (
            headline: l.periodInDays(daysUntil),
            accentPart: l.daysCount(daysUntil),
            chip: chip,
          );
        case RangePrediction(:final from, :final to, :final rough):
          final f = DateFormat(
            localeCode == 'sl' ? 'd. M.' : 'MMM d',
            localeCode,
          );
          String fmt(Day d) => f.format(d.toDateTime());
          final base = l.periodExpectedBetween(fmt(from), fmt(to));
          return (
            headline: rough ? '$base · ${l.roughEstimate}' : base,
            accentPart: null,
            chip: chip,
          );
      }
  }
}

String phaseLabel(AppLocalizations l, CyclePhase p) => switch (p) {
  CyclePhase.menstruation => l.phaseMenstruation,
  CyclePhase.follicular => l.phaseFollicular,
  CyclePhase.ovulationEstimate => l.phaseOvulation,
  CyclePhase.luteal => l.phaseLuteal,
};

/// Dan cikla za krog ali `null`, ko ga ni.
int? cycleDayOf(CycleStatus s) => switch (s) {
  NoData() || PostpartumWaiting() => null,
  PredictionsOff(:final cycleDay) ||
  InPeriod(:final cycleDay) ||
  Upcoming(:final cycleDay) ||
  Late(:final cycleDay) => cycleDay,
};

int? daysSinceLastStartOf(CycleStatus s) => switch (s) {
  NoData() => null,
  PostpartumWaiting(:final daysSinceLastStart) ||
  PredictionsOff(:final daysSinceLastStart) ||
  InPeriod(:final daysSinceLastStart) ||
  Upcoming(:final daysSinceLastStart) ||
  Late(:final daysSinceLastStart) => daysSinceLastStart,
};

/// Napredek kroga (0–1) glede na pričakovano dolžino cikla.
double progressOf(CycleStatus s, int fallbackCycleLength) {
  final (day, length) = switch (s) {
    NoData() || PostpartumWaiting() => (0, 1),
    PredictionsOff(:final cycleDay) => (cycleDay, fallbackCycleLength),
    InPeriod(:final cycleDay, :final expectedCycleLength) ||
    Upcoming(
      :final cycleDay,
      :final expectedCycleLength,
    ) => (cycleDay, expectedCycleLength),
    Late() => (1, 1),
  };
  return (day / length).clamp(0.0, 1.0);
}

/// Kratek povzetek zapisov: do [max] lokaliziranih vrednosti v vrstnem redu
/// kategorij in možnosti, ločenih z » · «. Opombe se ne prikažejo.
String logSummary(
  Map<LogCategory, List<String>> logs,
  AppLocalizations l,
  String localeCode, {
  int max = 4,
}) {
  final parts = <String>[];
  for (final c in LogCategory.values) {
    final values = logs[c];
    if (values == null || c == LogCategory.notes) continue;
    for (final v in values) {
      if (c == LogCategory.temperature) {
        final t = double.tryParse(v);
        if (t == null) continue;
        parts.add('${NumberFormat('0.00', localeCode).format(t)} °C');
      } else {
        final label = valueLabel(l, c, v);
        if (label.isNotEmpty) parts.add(label);
      }
    }
  }
  return parts.take(max).join(' · ');
}

/// Pozdrav glede na uro in ime (jutro 5–9, dan 10–17, sicer večer).
String greetingFor(int hour, String? name, AppLocalizations l) =>
    hour >= 5 && hour < 10
    ? (name == null ? l.greetingMorning : l.greetingMorningName(name))
    : hour >= 10 && hour < 18
    ? (name == null ? l.greetingDay : l.greetingDayName(name))
    : (name == null ? l.greetingEvening : l.greetingEveningName(name));
