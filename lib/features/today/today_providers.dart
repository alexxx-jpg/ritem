import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/db/providers.dart';
import '../../core/model/log_category.dart';
import '../../core/prediction/cycle_status.dart';
import '../../core/prediction/predictor.dart';

/// Stanje cikla za današnji dan: kombinira menstruacije, nastavitve in danes.
final cycleStatusProvider = Provider<AsyncValue<CycleStatus>>((ref) {
  final periods = ref.watch(periodsProvider);
  final settings = ref.watch(settingsProvider);
  final today = ref.watch(todayProvider);
  if (periods.hasError && !periods.hasValue) {
    return AsyncValue.error(periods.error!, periods.stackTrace!);
  }
  if (settings.hasError && !settings.hasValue) {
    return AsyncValue.error(settings.error!, settings.stackTrace!);
  }
  final p = periods.value;
  final s = settings.value;
  if (p == null || s == null) return const AsyncValue.loading();
  return AsyncValue.data(computeStatus(periods: p, settings: s, today: today));
});

/// Današnji zapisi (po kategorijah); ob polnoči preklopi na nov dan.
final todayLogsProvider = StreamProvider<Map<LogCategory, List<String>>>(
  (ref) => ref.watch(logRepositoryProvider).watchDay(ref.watch(todayProvider)),
);
