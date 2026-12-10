import 'package:flutter_riverpod/flutter_riverpod.dart';

import '../../core/day.dart';
import '../../core/db/period_repository.dart';
import '../../core/model/period.dart';
import '../../core/prediction/predictor.dart';

/// Osnutek urejanja menstruacij: izbrani dnevi in ali se razlikujejo od
/// začetnih.
class PeriodEditDraft {
  const PeriodEditDraft({
    required this.days,
    required this.initial,
    required this.today,
  });

  /// Trenutno izbrani dnevi menstruacije.
  final Set<Day> days;

  /// Dnevi ob začetku urejanja.
  final Set<Day> initial;

  /// Današnji dan ob začetku urejanja; poznejši dnevi niso izbirni.
  final Day today;

  /// Ali se osnutek razlikuje od začetnega stanja.
  bool get dirty => days.length != initial.length || !days.containsAll(initial);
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
    );
  }

  /// Preklopi dan [day]; prihodnje dneve prezre.
  void toggle(Day day) {
    final draft = state;
    if (draft == null || day.isAfter(draft.today)) return;
    final days = {...draft.days};
    if (!days.remove(day)) days.add(day);
    state = PeriodEditDraft(
      days: Set.unmodifiable(days),
      initial: draft.initial,
      today: draft.today,
    );
  }

  /// Zavrže osnutek in konča urejanje.
  void cancel() => state = null;

  /// Shrani osnutek prek [PeriodRepository.replaceAllFromDays] in konča
  /// urejanje. Ob napaki osnutek ostane in napaka se posreduje naprej.
  Future<void> save(PeriodRepository repo, Day today) async {
    final draft = state;
    if (draft == null) return;
    await repo.replaceAllFromDays(draft.days, today: today);
    state = null;
  }
}

final periodEditProvider =
    NotifierProvider.autoDispose<PeriodEditController, PeriodEditDraft?>(
      PeriodEditController.new,
    );
