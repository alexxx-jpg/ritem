import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../model/period.dart';
import '../model/user_settings.dart';
import 'database.dart';
import 'log_repository.dart';
import 'period_repository.dart';
import 'settings_repository.dart';

/// Odprta baza. V `main` jo prepiši z `databaseProvider.overrideWithValue(db)`.
final databaseProvider = Provider<AppDatabase>(
  (ref) => throw UnimplementedError('databaseProvider must be overridden'),
);

final settingsRepositoryProvider = Provider<SettingsRepository>(
  (ref) => SettingsRepository(ref.watch(databaseProvider)),
);

final periodRepositoryProvider = Provider<PeriodRepository>(
  (ref) => PeriodRepository(
    ref.watch(databaseProvider),
    ref.watch(settingsRepositoryProvider),
  ),
);

final logRepositoryProvider = Provider<LogRepository>(
  (ref) => LogRepository(ref.watch(databaseProvider)),
);

final periodsProvider = StreamProvider<List<Period>>(
  (ref) => ref.watch(periodRepositoryProvider).watchAll(),
);

final settingsProvider = StreamProvider<UserSettings>(
  (ref) => ref.watch(settingsRepositoryProvider).watch(),
);
