import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/clock.dart';
import '../../core/day.dart';
import '../../core/db/providers.dart';
import '../../core/model/enums.dart';
import '../../core/model/log_category.dart';
import '../../core/model/period.dart';
import '../../core/prediction/period_rules.dart';
import '../reminders/reminder_scheduler.dart';

const Object _unset = Object();

const int kMinPeriodLength = 1;
const int kMaxPeriodLength = 14;
const int kMinCycleLength = 15;
const int kMaxCycleLength = 90;

/// Osnutek odgovorov čarovnika; shrani se šele ob [OnboardingController.finish].
class OnboardingDraft {
  const OnboardingDraft({
    this.name,
    this.mode = LifeMode.tracking,
    this.lastStart,
    this.lastEnd,
    this.dontRemember = false,
    this.periodReturned,
    this.birthDate,
    this.cycleLength = 28,
    this.periodLength = 5,
    this.regularity = Regularity.unknown,
    required this.categories,
    this.categoriesTouched = false,
    this.periodReminder = true,
    this.lockEnabled = false,
    this.style,
  });

  final String? name;
  final LifeMode mode;
  final Day? lastStart;
  final Day? lastEnd;
  final bool dontRemember;

  /// Odgovor na »Se je menstruacija že vrnila?« (samo po porodu);
  /// `null` pomeni, da vprašanje še ni odgovorjeno.
  final bool? periodReturned;
  final Day? birthDate;
  final int cycleLength;
  final int periodLength;
  final Regularity regularity;
  final Set<LogCategory> categories;

  /// Uporabnica je v koraku 6 ročno spremenila čipe.
  final bool categoriesTouched;
  final bool periodReminder;

  /// Zaklep s PIN-om; PIN se v shrambo PIN-a shrani že v koraku 7.
  final bool lockEnabled;

  /// Izbran slog; `null`, dokler uporabnica še ni izbrala.
  final VisualStyle? style;

  /// Po porodu brez vrnjene menstruacije: ni koledarja menstruacije in
  /// korak 5 se preskoči.
  bool get skipsCycleStep =>
      mode == LifeMode.postpartum && periodReturned == false;

  OnboardingDraft copyWith({
    Object? name = _unset,
    LifeMode? mode,
    Object? lastStart = _unset,
    Object? lastEnd = _unset,
    bool? dontRemember,
    Object? periodReturned = _unset,
    Object? birthDate = _unset,
    int? cycleLength,
    int? periodLength,
    Regularity? regularity,
    Set<LogCategory>? categories,
    bool? categoriesTouched,
    bool? periodReminder,
    bool? lockEnabled,
    VisualStyle? style,
  }) => OnboardingDraft(
    name: identical(name, _unset) ? this.name : name as String?,
    mode: mode ?? this.mode,
    lastStart: identical(lastStart, _unset)
        ? this.lastStart
        : lastStart as Day?,
    lastEnd: identical(lastEnd, _unset) ? this.lastEnd : lastEnd as Day?,
    dontRemember: dontRemember ?? this.dontRemember,
    periodReturned: identical(periodReturned, _unset)
        ? this.periodReturned
        : periodReturned as bool?,
    birthDate: identical(birthDate, _unset)
        ? this.birthDate
        : birthDate as Day?,
    cycleLength: cycleLength ?? this.cycleLength,
    periodLength: periodLength ?? this.periodLength,
    regularity: regularity ?? this.regularity,
    categories: categories ?? this.categories,
    categoriesTouched: categoriesTouched ?? this.categoriesTouched,
    periodReminder: periodReminder ?? this.periodReminder,
    lockEnabled: lockEnabled ?? this.lockEnabled,
    style: style ?? this.style,
  );
}

class OnboardingController extends Notifier<OnboardingDraft> {
  @override
  OnboardingDraft build() =>
      OnboardingDraft(categories: defaultCategoriesFor(LifeMode.tracking));

  Day get _today => ref.read(todayProvider);

  void setName(String value) {
    final trimmed = value.trim();
    state = state.copyWith(name: trimmed.isEmpty ? null : trimmed);
  }

  /// Ob spremembi načina se kategorije ponastavijo na privzete za ta način,
  /// razen če jih je uporabnica že ročno spremenila.
  void setMode(LifeMode mode) {
    state = state.copyWith(
      mode: mode,
      categories: state.categoriesTouched ? null : defaultCategoriesFor(mode),
    );
  }

  void setPeriodReturned(bool returned) =>
      state = state.copyWith(periodReturned: returned);

  /// Prvi dotik izbere začetek, drugi (≥ začetek) neobvezni konec, naslednji
  /// začne znova. Dnevi v prihodnosti se prezrejo.
  void pickDay(Day day) {
    if (day.isAfter(_today)) return;
    final start = state.lastStart;
    if (start == null || state.lastEnd != null || day.isBefore(start)) {
      state = state.copyWith(
        lastStart: day,
        lastEnd: null,
        dontRemember: false,
      );
    } else {
      state = state.copyWith(lastEnd: day, dontRemember: false);
    }
  }

  void setDontRemember() => state = state.copyWith(
    lastStart: null,
    lastEnd: null,
    dontRemember: true,
  );

  void setBirthDate(Day? day) {
    if (day != null && day.isAfter(_today)) return;
    state = state.copyWith(birthDate: day);
  }

  void setPeriodLength(int value) => state = state.copyWith(
    periodLength: value.clamp(kMinPeriodLength, kMaxPeriodLength),
  );

  void setCycleLength(int value) => state = state.copyWith(
    cycleLength: value.clamp(kMinCycleLength, kMaxCycleLength),
  );

  void setRegularity(Regularity value) =>
      state = state.copyWith(regularity: value);

  void toggleCategory(LogCategory c) {
    final next = {...state.categories};
    if (!next.remove(c)) next.add(c);
    state = state.copyWith(categories: next, categoriesTouched: true);
  }

  void setPeriodReminder(bool value) =>
      state = state.copyWith(periodReminder: value);

  void setStyle(VisualStyle s) => state = state.copyWith(style: s);

  void setLockEnabled(bool value) => state = state.copyWith(lockEnabled: value);

  /// Shrani zadnjo menstruacijo (če je izbrana) in nato nastavitve z
  /// `onboardingDone: true` v eni transakciji: ob [PeriodError] ali napaki
  /// pri shranjevanju nastavitev se ne shrani nič.
  ///
  /// Brez izbranega konca se menstruacija zapre na
  /// `start + periodLength − 1`, če je ta dan že mimo; sicer ostane odprta
  /// (morda še teče).
  Future<void> finish() async {
    final d = state;
    final db = ref.read(databaseProvider);
    final settingsRepo = ref.read(settingsRepositoryProvider);
    final periodRepo = ref.read(periodRepositoryProvider);
    final scheduler = ref.read(reminderSchedulerProvider);
    final today = _today;
    final start = d.lastStart;
    await db.transaction(() async {
      if (start != null && !d.skipsCycleStep) {
        final end = d.lastEnd ?? assumedEnd(start, d.periodLength, today);
        await periodRepo.upsert(
          Period(start: start, end: end),
          today: today,
        );
      }
      final current = await settingsRepo.load();
      await settingsRepo.save(
        current.copyWith(
          name: d.name,
          mode: d.mode,
          cycleLength: d.cycleLength,
          periodLength: d.periodLength,
          regularity: d.regularity,
          categories: d.categories,
          birthDate: d.mode == LifeMode.postpartum ? d.birthDate : null,
          periodReminder: d.periodReminder,
          lockEnabled: d.lockEnabled,
          style: d.style ?? VisualStyle.classic,
          onboardingDone: true,
        ),
      );
    });
    if (d.periodReminder) {
      // Neuspeh ali zavrnitev ne ustavi čarovnika; nastavitev ostane.
      try {
        await scheduler.requestPermission();
      } catch (e) {
        if (kDebugMode) debugPrint('Notification permission failed: $e');
      }
    }
  }
}

final onboardingControllerProvider =
    NotifierProvider.autoDispose<OnboardingController, OnboardingDraft>(
      OnboardingController.new,
    );
