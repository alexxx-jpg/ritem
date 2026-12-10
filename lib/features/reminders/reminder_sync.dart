import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/db/providers.dart';
import '../../core/model/user_settings.dart';
import '../../core/prediction/cycle_status.dart';
import '../../l10n/app_locale.dart';
import '../../l10n/app_localizations.dart';
import '../today/today_providers.dart';
import 'reminder_plan.dart';
import 'reminder_scheduler.dart';

/// Ob vsaki spremembi nastavitev, stanja cikla ali dneva znova razporedi
/// opomnike. Med nalaganjem ali ob napaki ne naredi nič; nikoli ne vrže.
final reminderSyncProvider = Provider<void>((ref) {
  final settings = ref.watch(settingsProvider);
  final status = ref.watch(cycleStatusProvider);
  ref.watch(todayProvider);
  if (settings case AsyncData<UserSettings>(value: final s)) {
    if (status case AsyncData<CycleStatus>(value: final st)) {
      if (!s.onboardingDone) return;
      try {
        final texts = ReminderTexts(
          lookupAppLocalizations(appLocaleFor(s.localeCode)),
        );
        final plan = planReminders(
          settings: s,
          status: st,
          now: ref.read(clockProvider).now(),
          texts: texts,
        );
        unawaited(
          ref
              .read(reminderSchedulerProvider)
              .sync(plan)
              .catchError((Object e, StackTrace st) => _log(e, st)),
        );
      } catch (e, st) {
        _log(e, st);
      }
    }
  }
});

void _log(Object e, StackTrace st) {
  if (kDebugMode) debugPrint('Reminder sync failed: $e\n$st');
}
