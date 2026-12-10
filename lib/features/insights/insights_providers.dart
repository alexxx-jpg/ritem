import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/db/log_repository.dart';
import '../../core/db/providers.dart';
import 'insights_math.dart';

/// Vsi zapisi, urejeni po dnevu.
final allEntriesProvider = StreamProvider<List<LogRecord>>(
  (ref) => ref.watch(logRepositoryProvider).watchAll(),
);

/// Vpogledi iz menstruacij, zapisov, nastavitev in današnjega dne.
final insightsProvider = Provider<AsyncValue<Insights>>((ref) {
  final periods = ref.watch(periodsProvider);
  final entries = ref.watch(allEntriesProvider);
  final settings = ref.watch(settingsProvider);
  final today = ref.watch(todayProvider);
  for (final a in <AsyncValue<Object>>[periods, entries, settings]) {
    if (a.hasError && !a.hasValue) {
      return AsyncValue.error(a.error!, a.stackTrace!);
    }
  }
  final p = periods.value;
  final e = entries.value;
  final s = settings.value;
  if (p == null || e == null || s == null) return const AsyncValue.loading();
  return AsyncValue.data(
    computeInsights(periods: p, entries: e, settings: s, today: today),
  );
});
