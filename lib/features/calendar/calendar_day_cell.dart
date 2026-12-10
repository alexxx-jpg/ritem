import 'dart:math' as math;

import 'package:intl/intl.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/day.dart';
import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';
import 'calendar_legend.dart';
import 'calendar_marks.dart';

/// Celica enega dne v mesečnem koledarju: številka, oblika oznake in pike.
class CalendarDayCell extends StatelessWidget {
  const CalendarDayCell({
    super.key,
    required this.day,
    required this.marks,
    required this.isToday,
    required this.isFuture,
    this.onTap,
    this.editing = false,
    this.selected = false,
  });

  final Day day;
  final DayMarks marks;
  final bool isToday;
  final bool isFuture;
  final VoidCallback? onTap;

  /// Način urejanja menstruacij: namesto napovedi kaže izbirnik.
  final bool editing;

  /// Ali je dan izbran v načinu urejanja (poln `accent` s kljukico).
  final bool selected;

  static const _fontSize = 14.0;

  /// Premer kroga glede na velikost pisave (najmanj 38 px).
  static double circleFor(TextScaler scaler) =>
      math.max(38, scaler.scale(_fontSize) + 16);

  /// Višina celice glede na velikost pisave.
  static double heightFor(TextScaler scaler) => circleFor(scaler) + 14;

  /// Oznake, ki jih celica dejansko prikaže (med urejanjem brez napovedi).
  DayMarks get _shown =>
      editing ? DayMarks(hasEntries: marks.hasEntries, sex: marks.sex) : marks;

  /// Opis za bralnike zaslona: datum, »danes« in oznake.
  static String semanticsLabel(
    AppLocalizations l,
    String locale,
    Day day,
    DayMarks marks, {
    required bool isToday,
  }) {
    String lower(String s) =>
        s.isEmpty ? s : s[0].toLowerCase() + s.substring(1);
    return [
      DateFormat.yMMMMd(locale).format(day.toDateTime()),
      if (isToday) l.calToday,
      for (final m in marks.list) lower(calendarMarkLabel(l, m)),
    ].join(', ');
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final locale = Localizations.localeOf(context).toLanguageTag();
    final scaler = MediaQuery.textScalerOf(context);
    final m = _shown;
    final selectable = editing && !isFuture;

    final filled = selectable ? selected : m.period;
    final predictedMark = m.predictedPeriod || m.possibleStart || m.fertile;
    final numberColor = filled
        ? c.onAccent
        : isFuture && !predictedMark
        ? c.textMuted
        : c.text;

    BoxBorder? ring;
    if (selectable && !selected) {
      ring = Border.all(color: c.border, width: 1.5);
    } else if (!filled && m.predictedPeriod) {
      ring = Border.all(color: c.accent, width: 1.5);
    } else if (!filled && m.possibleStart) {
      ring = Border.all(color: c.accent.withValues(alpha: 0.5));
    }

    return Semantics(
      container: true,
      button: !isFuture,
      selected: selectable ? selected : null,
      label: semanticsLabel(l, locale, day, m, isToday: isToday),
      onTap: onTap,
      excludeSemantics: true,
      child: InkWell(
        onTap: onTap,
        customBorder: const CircleBorder(),
        child: SizedBox(
          height: heightFor(scaler),
          child: LayoutBuilder(
            builder: (context, box) {
              final d = math.min(circleFor(scaler), box.maxWidth - 2);
              return Column(
                mainAxisAlignment: MainAxisAlignment.center,
                children: [
                  SizedBox(
                    width: d,
                    height: d,
                    child: DecoratedBox(
                      decoration: BoxDecoration(
                        color: m.fertile
                            ? c.violet.withValues(alpha: 0.35)
                            : null,
                        borderRadius: BorderRadius.circular(8),
                        border: m.ovulation
                            ? Border.all(color: c.violet, width: 1.5)
                            : null,
                      ),
                      child: DecoratedBox(
                        decoration: BoxDecoration(
                          shape: BoxShape.circle,
                          color: filled ? c.accent : null,
                          border: ring,
                        ),
                        child: Center(
                          child: Padding(
                            padding: const EdgeInsets.all(2),
                            child: FittedBox(
                              fit: BoxFit.scaleDown,
                              child: Column(
                                mainAxisSize: MainAxisSize.min,
                                children: [
                                  Text(
                                    '${day.day}',
                                    style: TextStyle(
                                      fontSize: _fontSize,
                                      fontWeight: isToday
                                          ? FontWeight.w700
                                          : FontWeight.w400,
                                      color: numberColor,
                                    ),
                                  ),
                                  if (selectable && selected)
                                    Icon(
                                      Icons.check,
                                      size: 11,
                                      color: c.onAccent,
                                    ),
                                ],
                              ),
                            ),
                          ),
                        ),
                      ),
                    ),
                  ),
                  const SizedBox(height: 3),
                  SizedBox(
                    height: 5,
                    child: Row(
                      mainAxisAlignment: MainAxisAlignment.center,
                      children: [
                        if (m.hasEntries) CalendarMarkSwatch.entryDot(c),
                        if (m.hasEntries && m.sex) const SizedBox(width: 3),
                        if (m.sex) CalendarMarkSwatch.sexSquare(c),
                      ],
                    ),
                  ),
                  const SizedBox(height: 2),
                  SizedBox(
                    width: 12,
                    height: 2,
                    child: isToday
                        ? DecoratedBox(
                            decoration: BoxDecoration(
                              color: c.accent,
                              borderRadius: BorderRadius.circular(1),
                            ),
                          )
                        : null,
                  ),
                ],
              );
            },
          ),
        ),
      ),
    );
  }
}
