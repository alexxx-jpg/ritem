import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/day.dart';
import '../../core/db/period_repository.dart';
import '../../core/db/providers.dart';
import '../../core/model/period.dart';
import '../../core/prediction/predictor.dart';

/// Osnutek urejanja menstruacij: izbrani dnevi in ali se razlikujejo od
/// začetnih.
class PeriodEditDraft {
  const PeriodEditDraft({
    required this.days,
    required this.initial,
    required this.today,
    required this.periods,
  });

  /// Trenutno izbrani dnevi menstruacije.
  final Set<Day> days;

  /// Dnevi ob začetku urejanja.
  final Set<Day> initial;

  /// Današnji dan ob začetku urejanja; poznejši dnevi niso izbirni.
  final Day today;

  /// Menstruacije, iz katerih je urejanje začelo; ob shranjevanju se
  /// primerjajo s trenutnimi, da osnutek ne povozi vmesnih sprememb.
  final List<Period> periods;

  PeriodEditDraft _withDays(Set<Day> next) => PeriodEditDraft(
    days: Set.unmodifiable(next),
    initial: initial,
    today: today,
    periods: periods,
  );

  /// Ali se osnutek razlikuje od začetnega stanja.
  bool get dirty => days.length != initial.length || !days.containsAll(initial);
}

/// Izid [PeriodEditController.save].
enum PeriodEditSaveResult {
  /// Shranjeno ali brez sprememb; urejanje je končano.
  saved,

  /// Menstruacije so se medtem spremenile; nič ni shranjeno, urejanje je
  /// končano.
  stale,
}

/// Stanje načina urejanja menstruacij v koledarju; `null` = ni urejanja.
class PeriodEditController extends Notifier<PeriodEditDraft?> {
  @override
  PeriodEditDraft? build() => null;

  /// Začne urejanje: osnutek so vsi dnevi do [today], ki jih pokriva katera
  /// koli menstruacija.
  void begin(List<Period> periods, int periodLength, Day today) {
    final days = <Day>{};
    for (final p in periods) {
      for (var d = p.start; d.isSameOrBefore(today); d = d.addDays(1)) {
        if (!coversDay(p, d, periodLength, today)) break;
        days.add(d);
      }
    }
    state = PeriodEditDraft(
      days: Set.unmodifiable(days),
      initial: Set.unmodifiable(days),
      today: today,
      periods: List.unmodifiable(periods),
    );
  }

  /// Preklopi dan [day]; prihodnje dneve prezre.
  void toggle(Day day) {
    final draft = state;
    if (draft == null || day.isAfter(draft.today)) return;
    final days = {...draft.days};
    if (!days.remove(day)) days.add(day);
    state = draft._withDays(days);
  }

  /// Zavrže osnutek in konča urejanje.
  void cancel() => state = null;

  /// Shrani osnutek prek [PeriodRepository.replaceAllFromDays] glede na
  /// `draft.today` in konča urejanje.
  ///
  /// Nespremenjen osnutek samo konča urejanje (brez pisanja). Če so se
  /// menstruacije medtem spremenile, ne piše, konča urejanje in vrne
  /// [PeriodEditSaveResult.stale]. Ob napaki osnutek ostane in napaka se
  /// posreduje naprej.
  Future<PeriodEditSaveResult> save(PeriodRepository repo) async {
    final draft = state;
    if (draft == null || !draft.dirty) {
      state = null;
      return PeriodEditSaveResult.saved;
    }
    final current = ref.read(periodsProvider).value;
    if (current == null || !listEquals(current, draft.periods)) {
      state = null;
      return PeriodEditSaveResult.stale;
    }
    await repo.replaceAllFromDays(draft.days, today: draft.today);
    state = null;
    return PeriodEditSaveResult.saved;
  }
}

final periodEditProvider =
    NotifierProvider.autoDispose<PeriodEditController, PeriodEditDraft?>(
      PeriodEditController.new,
    );
