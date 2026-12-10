import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';
import 'calendar_marks.dart';

/// Vrste oznak v koledarju, v vrstnem redu za legendo in opise.
enum CalendarMark {
  period,
  predictedPeriod,
  possibleStart,
  fertile,
  ovulation,
  entries,
  sex,
}

extension DayMarksList on DayMarks {
  /// Oznake tega dne v vrstnem redu [CalendarMark].
  List<CalendarMark> get list => [
    if (period) CalendarMark.period,
    if (predictedPeriod) CalendarMark.predictedPeriod,
    if (possibleStart) CalendarMark.possibleStart,
    if (fertile) CalendarMark.fertile,
    if (ovulation) CalendarMark.ovulation,
    if (hasEntries) CalendarMark.entries,
    if (sex) CalendarMark.sex,
  ];
}

/// Besedilo legende za oznako [m].
String calendarMarkLabel(AppLocalizations l, CalendarMark m) => switch (m) {
  CalendarMark.period => l.calLegendPeriod,
  CalendarMark.predictedPeriod => l.calLegendPredicted,
  CalendarMark.possibleStart => l.calLegendPossibleStart,
  CalendarMark.fertile => l.calLegendFertile,
  CalendarMark.ovulation => l.calLegendOvulation,
  CalendarMark.entries => l.calLegendEntries,
  CalendarMark.sex => l.calLegendSex,
};

/// Majhen vzorec oznake, enake oblike kot v celici dneva.
class CalendarMarkSwatch extends StatelessWidget {
  const CalendarMarkSwatch(this.mark, {super.key});

  final CalendarMark mark;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    return SizedBox(
      width: 18,
      height: 18,
      child: Center(
        child: switch (mark) {
          CalendarMark.period => _box(
            14,
            BoxDecoration(color: c.accent, shape: BoxShape.circle),
          ),
          CalendarMark.predictedPeriod => _box(
            14,
            BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: c.accent, width: 1.5),
            ),
          ),
          CalendarMark.possibleStart => _box(
            14,
            BoxDecoration(
              shape: BoxShape.circle,
              border: Border.all(color: c.accent.withValues(alpha: 0.5)),
            ),
          ),
          CalendarMark.fertile => _box(
            14,
            BoxDecoration(
              color: c.violet.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(4),
            ),
          ),
          CalendarMark.ovulation => _box(
            14,
            BoxDecoration(
              color: c.violet.withValues(alpha: 0.35),
              borderRadius: BorderRadius.circular(4),
              border: Border.all(color: c.violet, width: 1.5),
            ),
          ),
          CalendarMark.entries => entryDot(c),
          CalendarMark.sex => sexSquare(c),
        },
      ),
    );
  }

  static Widget _box(double size, BoxDecoration d) => SizedBox(
    width: size,
    height: size,
    child: DecoratedBox(decoration: d),
  );

  /// Pika 4 px za dan z zapisi.
  static Widget entryDot(RitemColors c) =>
      _box(4, BoxDecoration(color: c.textSecondary, shape: BoxShape.circle));

  /// Obrobljen kvadratek 5 px za spolni odnos.
  static Widget sexSquare(RitemColors c) => _box(
    5,
    BoxDecoration(
      borderRadius: BorderRadius.circular(1),
      border: Border.all(color: c.violetLight),
    ),
  );
}

/// Legenda oznak [marks] (samo tiste, ki se v mesecu pojavijo).
class CalendarLegend extends StatelessWidget {
  const CalendarLegend({super.key, required this.marks});

  final Set<CalendarMark> marks;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final shown = CalendarMark.values.where(marks.contains);
    return Wrap(
      spacing: 16,
      runSpacing: 8,
      children: [
        for (final m in shown)
          Row(
            mainAxisSize: MainAxisSize.min,
            children: [
              ExcludeSemantics(child: CalendarMarkSwatch(m)),
              const SizedBox(width: 6),
              Flexible(
                child: Text(
                  calendarMarkLabel(l, m),
                  style: TextStyle(fontSize: 12, color: c.textSecondary),
                ),
              ),
            ],
          ),
      ],
    );
  }
}
