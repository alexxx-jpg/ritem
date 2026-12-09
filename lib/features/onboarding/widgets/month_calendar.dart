import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/day.dart';
import '../../../core/theme/colors.dart';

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
  late int _year;
  late int _month;

  @override
  void initState() {
    super.initState();
    final shown = widget.start ?? widget.today;
    _year = shown.year;
    _month = shown.month;
  }

  bool get _atCurrentMonth =>
      _year == widget.today.year && _month == widget.today.month;

  void _shift(int delta) {
    final d = DateTime.utc(_year, _month + delta, 1);
    setState(() {
      _year = d.year;
      _month = d.month;
    });
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    final ml = MaterialLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final title = DateFormat('LLLL y', locale).format(DateTime(_year, _month));
    final leading = DateTime.utc(_year, _month, 1).weekday - 1;
    final daysInMonth = DateTime.utc(_year, _month + 1, 0).day;
    final cells = leading + daysInMonth;
    final rows = (cells / 7).ceil();
    // 2024-01-01 je ponedeljek.
    final weekdays = [
      for (var i = 0; i < 7; i++)
        DateFormat.E(locale).format(DateTime(2024, 1, 1 + i)),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        Row(
          children: [
            IconButton(
              key: const Key('cal-prev'),
              tooltip: ml.previousMonthTooltip,
              onPressed: () => _shift(-1),
              icon: const Icon(Icons.chevron_left),
              color: c.text,
            ),
            Expanded(
              child: Text(
                title[0].toUpperCase() + title.substring(1),
                textAlign: TextAlign.center,
                style: TextStyle(
                  fontSize: 15,
                  fontWeight: FontWeight.w600,
                  color: c.text,
                ),
              ),
            ),
            IconButton(
              key: const Key('cal-next'),
              tooltip: ml.nextMonthTooltip,
              onPressed: _atCurrentMonth ? null : () => _shift(1),
              icon: const Icon(Icons.chevron_right),
              color: c.text,
              disabledColor: c.textMuted,
            ),
          ],
        ),
        const SizedBox(height: 4),
        ExcludeSemantics(
          child: Row(
            children: [
              for (final w in weekdays)
                Expanded(
                  child: Text(
                    w,
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 11, color: c.textSecondary),
                  ),
                ),
            ],
          ),
        ),
        const SizedBox(height: 4),
        for (var r = 0; r < rows; r++)
          Row(
            children: [
              for (var col = 0; col < 7; col++)
                Expanded(child: _cell(context, c, r * 7 + col - leading + 1)),
            ],
          ),
      ],
    );
  }

  Widget _cell(BuildContext context, RitemColors c, int dayOfMonth) {
    final daysInMonth = DateTime.utc(_year, _month + 1, 0).day;
    if (dayOfMonth < 1 || dayOfMonth > daysInMonth) {
      return const SizedBox(height: 44);
    }
    final day = Day(_year, _month, dayOfMonth);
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
                  '$dayOfMonth',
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
