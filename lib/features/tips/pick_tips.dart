/// Chooses today's tips from the bundled list (pure, deterministic).
library;

import 'dart:math';

import '../../core/day.dart';
import '../../core/model/enums.dart';
import '../../core/model/log_category.dart';
import '../../core/prediction/cycle_status.dart';
import 'tip.dart';

/// Which [TipWhen] values fit the current state; [TipWhen.any] always does.
Set<TipWhen> tipWhenFor(CycleStatus status, LifeMode mode) => {
  switch (status) {
    InPeriod() => TipWhen.inPeriod,
    Upcoming(:final phase) => switch (phase) {
      CyclePhase.follicular => TipWhen.follicular,
      CyclePhase.ovulationEstimate => TipWhen.ovulation,
      CyclePhase.luteal => TipWhen.luteal,
      _ => null,
    },
    Late() => TipWhen.late,
    PostpartumWaiting() => TipWhen.postpartum,
    _ => null,
  },
  if (mode == LifeMode.perimenopause) TipWhen.perimenopause,
  TipWhen.any,
}.whereType<TipWhen>().toSet();

/// Same rule as the `homeCalm` scene in `raccoonSceneFor`.
bool isCalmDay(CycleStatus status, Map<LogCategory, List<String>> logs) {
  if (status is Late || status is PostpartumWaiting) return true;
  final mood = logs[LogCategory.mood] ?? const <String>[];
  return mood.contains('sad') || mood.contains('anxious');
}

/// Tip topics suggested by what was logged today.
Set<String> topicsFromLogs(Map<LogCategory, List<String>> logs) {
  List<String> of(LogCategory c) => logs[c] ?? const <String>[];
  final out = <String>{};
  const pain = {
    'cramps': 'cramps',
    'headache': 'headache',
    'back': 'back',
    'breasts': 'breasts',
  };
  for (final v in of(LogCategory.pain)) {
    final t = pain[v];
    if (t != null) out.add(t);
  }
  if (of(LogCategory.energy).contains('low')) out.add('fatigue');
  if (of(LogCategory.sleep).contains('poor')) out.add('sleep');
  const mood = {
    'sad': 'mood',
    'anxious': 'anxiety',
    'irritable': 'pms',
    'sensitive': 'pms',
  };
  for (final v in of(LogCategory.mood)) {
    final t = mood[v];
    if (t != null) out.add(t);
  }
  if (of(LogCategory.skin).any(const {'acne', 'oily', 'dry'}.contains)) {
    out.add('skin');
  }
  if (of(LogCategory.hotFlashes).isNotEmpty) out.add('hotFlashes');
  if (of(LogCategory.nightSweats).isNotEmpty) out.add('nightSweats');
  if (of(LogCategory.discharge).any((v) => v != 'none')) out.add('discharge');
  return out;
}

/// Stable across runs (unlike `String.hashCode`): FNV-1a over the code units.
int _seedFor(Day day) {
  var h = 0x811c9dc5;
  for (final u in day.toIso().codeUnits) {
    h = ((h ^ u) * 0x01000193) & 0x7fffffff;
  }
  return h;
}

/// Up to [max] tips for [today]: logged topics first, then state-specific
/// tips, then the rest; each group shuffled with a seed from [today].
List<Tip> pickTips(
  List<Tip> all, {
  required CycleStatus status,
  required LifeMode mode,
  required Map<LogCategory, List<String>> logs,
  required Day today,
  int max = 4,
}) {
  final whens = tipWhenFor(status, mode);
  final calmOnly = isCalmDay(status, logs);
  final topics = topicsFromLogs(logs);
  final candidates = [
    for (final t in all)
      if (t.when.any(whens.contains) && (!calmOnly || t.calm)) t,
  ];
  final a = <Tip>[], b = <Tip>[], c = <Tip>[];
  for (final t in candidates) {
    if (t.topics.any(topics.contains)) {
      a.add(t);
    } else if (!t.when.contains(TipWhen.any)) {
      b.add(t);
    } else {
      c.add(t);
    }
  }
  final rnd = Random(_seedFor(today));
  final seen = <String>{};
  return [
    for (final g in [a, b, c])
      for (final t in (g..shuffle(rnd)))
        if (seen.add(t.id)) t,
  ].take(max).toList();
}
