import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/day.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/month_grid.dart';

/// Preprost mesečni koledar za izbiro dneva ali obsega (ponedeljek prvi).
///
/// Celice imajo ključ `day-yyyy-MM-dd`; dnevi po [today] so onemogočeni.
/// Naprej se lahko premika največ do meseca, ki vsebuje [today].
class MonthCalendar extends StatefulWidget {
  const MonthCalendar({
    super.key,
    required this.today,
    required this.onTap,
    this.start,
    this.end,
  });

  final Day today;
  final ValueChanged<Day> onTap;

  /// Izbrani začetek (ali edini izbrani dan).
  final Day? start;

  /// Izbrani konec obsega.
  final Day? end;

  @override
  State<MonthCalendar> createState() => _MonthCalendarState();
}

class _MonthCalendarState extends State<MonthCalendar> {
  late Day _month;

  @override
  void initState() {
    super.initState();
    _month = (widget.start ?? widget.today).firstOfMonth;
  }

  bool get _atCurrentMonth => _month == widget.today.firstOfMonth;

  void _shift(int delta) => setState(() => _month = _month.plusMonths(delta));

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        MonthHeader(
          month: _month,
          onPrev: () => _shift(-1),
          onNext: _atCurrentMonth ? null : () => _shift(1),
        ),
        MonthGrid(
          month: _month,
          cellBuilder: (context, day) => _cell(context, c, day),
        ),
      ],
    );
  }

  Widget _cell(BuildContext context, RitemColors c, Day day) {
    final start = widget.start;
    final end = widget.end;
    final future = day.isAfter(widget.today);
    final isEdge = day == start || day == end;
    final inRange =
        start != null && end != null && day.isAfter(start) && day.isBefore(end);
    final isToday = day == widget.today;
    final locale = Localizations.localeOf(context).toLanguageTag();

    final Color fg = isEdge
        ? c.onAccent
        : future
        ? c.textMuted
        : c.text;
    return Semantics(
      key: Key('day-${day.toIso()}'),
      button: true,
      enabled: !future,
      selected: isEdge || inRange,
      label: DateFormat.yMMMMd(locale).format(day.toDateTime()),
      child: ExcludeSemantics(
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: future ? null : () => widget.onTap(day),
          child: SizedBox(
            height: 44,
            child: Center(
              child: Container(
                width: 38,
                height: 38,
                alignment: Alignment.center,
                decoration: BoxDecoration(
                  color: isEdge
                      ? c.accent
                      : inRange
                      ? c.selectedRow
                      : null,
                  shape: BoxShape.circle,
                  border: isToday && !isEdge
                      ? Border.all(color: c.accent)
                      : inRange
                      ? Border.all(color: c.accent.withValues(alpha: 0.4))
                      : null,
                ),
                child: Text(
                  '${day.day}',
                  style: TextStyle(
                    fontSize: 14,
                    fontWeight: isEdge ? FontWeight.w700 : FontWeight.w500,
                    color: fg,
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
