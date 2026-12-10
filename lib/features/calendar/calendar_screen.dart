import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock.dart';
import '../../core/day.dart';
import '../../core/db/providers.dart';
import '../../core/model/period.dart';
import '../../core/theme/colors.dart';
import '../../core/widgets/month_grid.dart';
import '../../l10n/app_localizations.dart';
import '../disclaimer/fertile_disclaimer.dart';
import '../log/log_sheet.dart';
import 'calendar_day_cell.dart';
import 'calendar_legend.dart';
import 'calendar_marks.dart';
import 'calendar_providers.dart';

/// Koliko mesecev nazaj in naprej od tekočega lahko pogledamo.
const _monthsBack = 120;
const _monthsForward = 12;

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

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final today = ref.watch(todayProvider);
    final settings = ref.watch(settingsProvider).value;
    final periods = ref.watch(periodsProvider).value ?? const <Period>[];
    final entryDays = ref.watch(entryDaysProvider).value ?? const <Day>{};
    final sexDays = ref.watch(sexDaysProvider).value ?? const <Day>{};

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
    final present = {for (final m in marks.values) ...m.list};
    final hasFertile = present.contains(CalendarMark.fertile);

    if (hasFertile &&
        settings != null &&
        !settings.fertileDisclaimerSeen &&
        !_disclaimerScheduled) {
      _disclaimerScheduled = true;
      WidgetsBinding.instance.addPostFrameCallback(
        (_) => showFertileDisclaimerOnce(context, ref),
      );
    }

    final scaler = MediaQuery.textScalerOf(context);
    return Scaffold(
      appBar: AppBar(title: Text(l.tabCalendar)),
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
              MonthGrid(
                month: month,
                cellHeight: CalendarDayCell.heightFor(scaler),
                cellBuilder: (context, day) {
                  final future = day.isAfter(today);
                  return CalendarDayCell(
                    key: Key('cal-day-${day.toIso()}'),
                    day: day,
                    marks: marks[day] ?? DayMarks.none,
                    isToday: day == today,
                    isFuture: future,
                    onTap: future ? null : () => showLogSheet(context, day),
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
}
