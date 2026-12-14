import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock.dart';
import '../../core/day.dart';
import '../../core/db/providers.dart';
import '../../core/model/period.dart';
import '../../core/model/user_settings.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/date_format.dart';
import '../calendar/calendar_marks.dart';
import 'fun_palette.dart';

/// Oznake dni od ponedeljka do nedelje tekočega tedna.
final weekMarksProvider = Provider.autoDispose<Map<Day, DayMarks>>((ref) {
  final today = ref.watch(todayProvider);
  final monday = today.addDays(1 - today.weekday);
  return calendarMarks(
    periods: ref.watch(periodsProvider).value ?? const <Period>[],
    settings: ref.watch(settingsProvider).value ?? const UserSettings(),
    today: today,
    entryDays: const {},
    from: monday,
    to: monday.addDays(6),
  );
});

/// Trak ponedeljek–nedelja na vrhu zaslona Fun Danes.
class WeekStrip extends ConsumerWidget {
  const WeekStrip({super.key, required this.onOpenDay});

  final void Function(Day day) onOpenDay;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final today = ref.watch(todayProvider);
    final marks = ref.watch(weekMarksProvider);
    final monday = today.addDays(1 - today.weekday);
    final locale = Localizations.localeOf(context).languageCode;
    return Row(
      children: [
        for (var i = 0; i < 7; i++)
          Expanded(
            child: _DayTile(
              day: monday.addDays(i),
              today: today,
              marks: marks[monday.addDays(i)] ?? DayMarks.none,
              locale: locale,
              onOpenDay: onOpenDay,
            ),
          ),
      ],
    );
  }
}

class _DayTile extends StatelessWidget {
  const _DayTile({
    required this.day,
    required this.today,
    required this.marks,
    required this.locale,
    required this.onOpenDay,
  });

  final Day day;
  final Day today;
  final DayMarks marks;
  final String locale;
  final void Function(Day day) onOpenDay;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final isToday = day == today;
    final enabled = !day.isAfter(today);
    final label = StringBuffer(formatLongDate(day, locale));
    if (marks.period) {
      label.write(', ${l.calLegendPeriod}');
    } else if (marks.predictedPeriod) {
      label.write(', ${l.calLegendPredicted}');
    }
    if (isToday) label.write(', ${l.calToday}');

    final Border? border = marks.period
        ? Border.all(color: FunPalette.coral, width: 2)
        : marks.predictedPeriod
        ? Border.all(color: FunPalette.coral.withValues(alpha: 0.5), width: 2)
        : null;
    final ink = isToday ? FunPalette.tileInk : FunPalette.snow;
    final weekday = DateFormat.E(locale).format(day.toDateTime());

    return Semantics(
      key: Key('week-${day.toIso()}'),
      button: enabled,
      label: label.toString(),
      onTap: enabled ? () => onOpenDay(day) : null,
      excludeSemantics: true,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTap: enabled ? () => onOpenDay(day) : null,
        child: ConstrainedBox(
          constraints: const BoxConstraints(minHeight: 44),
          child: Padding(
            padding: const EdgeInsets.symmetric(horizontal: 2),
            child: DecoratedBox(
              decoration: BoxDecoration(
                color: isToday ? FunPalette.snow : FunPalette.tileBacking,
                borderRadius: BorderRadius.circular(12),
                border: border,
              ),
              child: Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        weekday,
                        maxLines: 1,
                        style: TextStyle(fontSize: 11, color: ink),
                      ),
                    ),
                    FittedBox(
                      fit: BoxFit.scaleDown,
                      child: Text(
                        '${day.day}',
                        maxLines: 1,
                        style: TextStyle(
                          fontSize: 15,
                          fontWeight: FontWeight.w600,
                          color: ink,
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
