import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock.dart';
import '../../core/day.dart';
import '../../core/db/period_repository.dart';
import '../../core/db/providers.dart';
import '../../core/model/period.dart';
import '../../core/theme/colors.dart';
import '../../core/widgets/month_grid.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../disclaimer/fertile_disclaimer.dart';
import '../log/log_sheet.dart';
import 'calendar_day_cell.dart';
import 'calendar_legend.dart';
import 'calendar_marks.dart';
import 'calendar_providers.dart';
import 'period_edit_controller.dart';

/// Koliko mesecev nazaj in naprej od tekočega lahko pogledamo.
const _monthsBack = 120;
const _monthsForward = 12;

/// Oznake, ki ostanejo v legendi med urejanjem menstruacij.
const _editLegendMarks = {CalendarMark.entries, CalendarMark.sex};

/// Mesečni koledar z oznakami menstruacij, napovedi in zapisov.
class CalendarScreen extends ConsumerStatefulWidget {
  const CalendarScreen({super.key});

  @override
  ConsumerState<CalendarScreen> createState() => _CalendarScreenState();
}

class _CalendarScreenState extends ConsumerState<CalendarScreen> {
  /// Prikazani mesec (prvi dan); `null` = sledi tekočemu mesecu.
  Day? _month;
  bool _disclaimerScheduled = false;
  bool _saving = false;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final today = ref.watch(todayProvider);
    final settingsAsync = ref.watch(settingsProvider);
    final periodsAsync = ref.watch(periodsProvider);
    if ((settingsAsync.hasError && !settingsAsync.hasValue) ||
        (periodsAsync.hasError && !periodsAsync.hasValue)) {
      return Scaffold(
        appBar: AppBar(title: Text(l.tabCalendar)),
        body: Center(
          child: Padding(
            padding: const EdgeInsets.all(32),
            child: Text(
              l.errLoad,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 15, color: c.text),
            ),
          ),
        ),
      );
    }
    final settings = settingsAsync.value;
    final loadedPeriods = periodsAsync.value;
    final periods = loadedPeriods ?? const <Period>[];
    final entryDays = ref.watch(entryDaysProvider).value ?? const <Day>{};
    final sexDays = ref.watch(sexDaysProvider).value ?? const <Day>{};
    final draft = ref.watch(periodEditProvider);
    final editing = draft != null;

    final current = today.firstOfMonth;
    final min = current.plusMonths(-_monthsBack);
    final max = current.plusMonths(_monthsForward);
    var month = _month ?? current;
    if (month.isBefore(min)) month = min;
    if (month.isAfter(max)) month = max;

    final last = Day(month.year, month.month, month.daysInMonth);
    final marks = settings == null
        ? const <Day, DayMarks>{}
        : calendarMarks(
            periods: periods,
            settings: settings,
            today: today,
            entryDays: entryDays,
            sexDays: sexDays,
            from: month,
            to: last,
          );
    final allPresent = {for (final m in marks.values) ...m.list};
    final present = editing
        ? allPresent.intersection(_editLegendMarks)
        : allPresent;
    final hasFertile = !editing && allPresent.contains(CalendarMark.fertile);

    if (hasFertile &&
        settings != null &&
        !settings.fertileDisclaimerSeen &&
        !_disclaimerScheduled &&
        // Skrit zavihek ne sproži lista; poskusi znova, ko postane viden.
        TickerMode.valuesOf(context).enabled) {
      _disclaimerScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => showFertileDisclaimerOnce(context, ref),
      );
    }

    final scaler = MediaQuery.textScalerOf(context);
    return Scaffold(
      appBar: AppBar(
        title: Text(l.tabCalendar),
        actions: [
          // Brez naloženih menstruacij bi prazen osnutek ob shranjevanju
          // izbrisal vse, zato urejanje šele po nalaganju.
          if (!editing && settings != null && loadedPeriods != null)
            IconButton(
              key: const Key('cal-edit'),
              tooltip: l.calEditPeriods,
              icon: const Icon(Icons.edit_outlined),
              onPressed: () => ref
                  .read(periodEditProvider.notifier)
                  .begin(periods, settings.periodLength, today),
            ),
        ],
      ),
      bottomNavigationBar: editing ? _editBar(l) : null,
      body: SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
          child: Column(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              MonthHeader(
                month: month,
                onPrev: month.isAfter(min)
                    ? () => setState(() => _month = month.plusMonths(-1))
                    : null,
                onNext: month.isBefore(max)
                    ? () => setState(() => _month = month.plusMonths(1))
                    : null,
              ),
              if (editing) ...[
                Text(
                  l.calEditHint,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 13, color: c.textSecondary),
                ),
                const SizedBox(height: 8),
              ],
              MonthGrid(
                month: month,
                cellHeight: CalendarDayCell.heightFor(scaler),
                cellBuilder: (context, day) {
                  // Med urejanjem velja »danes« ob začetku urejanja.
                  final future = day.isAfter(draft?.today ?? today);
                  return CalendarDayCell(
                    key: Key('cal-day-${day.toIso()}'),
                    day: day,
                    marks: marks[day] ?? DayMarks.none,
                    isToday: day == today,
                    isFuture: future,
                    editing: editing,
                    selected: draft?.days.contains(day) ?? false,
                    onTap: future
                        ? null
                        : editing
                        ? () =>
                              ref.read(periodEditProvider.notifier).toggle(day)
                        : () => showLogSheet(context, day),
                  );
                },
              ),
              if (present.isNotEmpty) ...[
                const SizedBox(height: 16),
                CalendarLegend(marks: present),
              ],
              if (hasFertile) ...[
                const SizedBox(height: 12),
                Text(
                  l.fertileDisclaimer,
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  }

  /// Vrstica s »Prekliči« in »Shrani« med urejanjem.
  Widget _editBar(AppLocalizations l) => SafeArea(
    child: Padding(
      padding: const EdgeInsets.fromLTRB(16, 8, 16, 12),
      child: Row(
        children: [
          Expanded(
            child: OutlinedButton(
              key: const Key('cal-cancel'),
              style: OutlinedButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _saving
                  ? null
                  : () => ref.read(periodEditProvider.notifier).cancel(),
              child: Text(l.cancel),
            ),
          ),
          const SizedBox(width: 12),
          Expanded(
            child: FilledButton(
              key: const Key('cal-save'),
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 14),
              ),
              onPressed: _saving ? null : _save,
              child: Text(l.save),
            ),
          ),
        ],
      ),
    ),
  );

  Future<void> _save() async {
    setState(() => _saving = true);
    try {
      final result = await ref
          .read(periodEditProvider.notifier)
          .save(ref.read(periodRepositoryProvider));
      if (result == PeriodEditSaveResult.stale) _snack((l) => l.calEditStale);
    } on PeriodError catch (e) {
      _snack((l) => periodErrorMessage(l, e));
    } catch (e, st) {
      if (kDebugMode) debugPrint('Saving periods failed: $e\n$st');
      _snack((l) => l.errGeneric);
    } finally {
      if (mounted) setState(() => _saving = false);
    }
  }

  void _snack(String Function(AppLocalizations l) message) {
    if (!mounted) return;
    final l = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message(l))));
  }
}
