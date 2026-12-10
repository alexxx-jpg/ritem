import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../day.dart';
import '../theme/colors.dart';

/// Naslov meseca s puščicama za pomik (`cal-prev`, `cal-next`).
/// Callback `null` pomeni onemogočeno puščico.
class MonthHeader extends StatelessWidget {
  const MonthHeader({super.key, required this.month, this.onPrev, this.onNext});

  final Day month;
  final VoidCallback? onPrev;
  final VoidCallback? onNext;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    final ml = MaterialLocalizations.of(context);
    final locale = Localizations.localeOf(context).toLanguageTag();
    final title = DateFormat('LLLL y', locale).format(month.toDateTime());
    return Row(
      children: [
        IconButton(
          key: const Key('cal-prev'),
          tooltip: ml.previousMonthTooltip,
          onPressed: onPrev,
          icon: const Icon(Icons.chevron_left),
          color: c.text,
          disabledColor: c.textMuted,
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
          onPressed: onNext,
          icon: const Icon(Icons.chevron_right),
          color: c.text,
          disabledColor: c.textMuted,
        ),
      ],
    );
  }
}

/// Mesečna mreža (ponedeljek prvi). Vsebino celic določa [cellBuilder];
/// celice zunaj meseca so prazne.
class MonthGrid extends StatelessWidget {
  const MonthGrid({
    super.key,
    required this.month,
    required this.cellBuilder,
    this.cellHeight = 44,
  });

  final Day month;
  final Widget Function(BuildContext context, Day day) cellBuilder;
  final double cellHeight;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final first = month.firstOfMonth;
    final leading = first.weekday - 1;
    final daysInMonth = first.daysInMonth;
    final rows = ((leading + daysInMonth) / 7).ceil();
    // 2024-01-01 je ponedeljek.
    final weekdays = [
      for (var i = 0; i < 7; i++)
        DateFormat.E(locale).format(DateTime(2024, 1, 1 + i)),
    ];

    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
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
                Expanded(
                  child: _cell(context, r * 7 + col - leading + 1, first),
                ),
            ],
          ),
      ],
    );
  }

  Widget _cell(BuildContext context, int dayOfMonth, Day first) {
    if (dayOfMonth < 1 || dayOfMonth > first.daysInMonth) {
      return SizedBox(height: cellHeight);
    }
    return cellBuilder(context, Day(first.year, first.month, dayOfMonth));
  }
}
