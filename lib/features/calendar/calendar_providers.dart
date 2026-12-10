import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/day.dart';
import '../../core/db/providers.dart';
import '../../core/model/log_category.dart';

/// Dnevi z vsaj enim zapisom (katere koli kategorije).
final entryDaysProvider = StreamProvider<Set<Day>>(
  (ref) => ref.watch(logRepositoryProvider).watchDaysWithEntries(),
);

/// Dnevi z zapisom spolnega odnosa.
final sexDaysProvider = StreamProvider<Set<Day>>(
  (ref) =>
      ref.watch(logRepositoryProvider).watchDaysWithCategory(LogCategory.sex),
);
