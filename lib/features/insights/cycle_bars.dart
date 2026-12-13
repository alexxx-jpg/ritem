import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock.dart';
import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/date_format.dart';
import 'insights_math.dart';

/// Širina polnega stolpca, ko ni nobenega upoštevanega cikla (zgornja meja
/// veljavnega cikla).
const _kFallbackCap = 90;

/// Dolžine preteklih ciklov kot vodoravni stolpci (najnovejši zgoraj).
///
/// Širina stolpca je sorazmerna dolžini glede na najdaljši upoštevani cikel;
/// neupoštevani (izstopajoči) cikli so omejeni na to širino, da ne stisnejo
/// ostalih, oznaka pa pokaže pravo dolžino.
class CycleBars extends StatelessWidget {
  const CycleBars({super.key, required this.cycles});

  final List<CycleRecord> cycles;

  @override
  Widget build(BuildContext context) {
    final counted = [
      for (final c in cycles)
        if (c.counted) c.length,
    ];
    final cap = counted.isEmpty ? _kFallbackCap : counted.reduce(math.max);
    return Consumer(
      builder: (context, ref, _) {
        final l = AppLocalizations.of(context)!;
        final c = Theme.of(context).extension<RitemColors>()!;
        final today = ref.watch(todayProvider);
        final localeCode = Localizations.localeOf(context).languageCode;
        final dateStyle = TextStyle(fontSize: 13, color: c.textSecondary);
        const daysStyle = TextStyle(fontSize: 13, fontWeight: FontWeight.w600);
        final starts = [
          for (final cy in cycles)
            formatShortDate(cy.start, localeCode, today: today),
        ];
        // Skupna širina oznak, da imajo vsi stolpci enako dolgo sled.
        final dateWidth = _maxWidth(context, starts, dateStyle);
        final daysWidth = _maxWidth(context, [
          for (final cy in cycles) l.daysCount(cy.length),
        ], daysStyle);
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            for (var i = 0; i < cycles.length; i++)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 6),
                child: _CycleRow(
                  cycle: cycles[i],
                  cap: cap,
                  start: starts[i],
                  dateStyle: dateStyle,
                  daysStyle: daysStyle,
                  dateWidth: dateWidth,
                  daysWidth: daysWidth,
                ),
              ),
          ],
        );
      },
    );
  }
}

/// Največja širina danih besedil v slogu [style] (z upoštevano velikostjo
/// pisave).
double _maxWidth(BuildContext context, List<String> texts, TextStyle style) {
  final base = DefaultTextStyle.of(context).style.merge(style);
  final scaler = MediaQuery.textScalerOf(context);
  final dir = Directionality.of(context);
  var w = 0.0;
  for (final t in texts) {
    final p = TextPainter(
      text: TextSpan(text: t, style: base),
      textDirection: dir,
      textScaler: scaler,
      maxLines: 1,
    )..layout();
    w = math.max(w, p.width);
    p.dispose();
  }
  return w.ceilToDouble() + 1;
}

class _CycleRow extends StatelessWidget {
  const _CycleRow({
    required this.cycle,
    required this.cap,
    required this.start,
    required this.dateStyle,
    required this.daysStyle,
    required this.dateWidth,
    required this.daysWidth,
  });

  final CycleRecord cycle;
  final int cap;
  final String start;
  final TextStyle dateStyle;
  final TextStyle daysStyle;
  final double dateWidth;
  final double daysWidth;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final days = l.daysCount(cycle.length);
    final period = cycle.periodLength;
    final label = l.insightsCycleA11y(
      start,
      days,
      period == null ? '–' : l.daysCount(period),
    );
    final large = MediaQuery.textScalerOf(context).scale(1) > 1.5;

    final dateText = Text(start, style: dateStyle);
    final daysText = Text(
      days,
      style: daysStyle.copyWith(color: cycle.counted ? c.text : c.textMuted),
    );
    final bar = _Bar(cycle: cycle, cap: cap);

    return Semantics(
      label: cycle.counted ? label : '$label, ${l.insightsNotCounted}',
      excludeSemantics: true,
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.start,
        children: [
          if (large) ...[
            Row(
              children: [
                Expanded(child: dateText),
                const SizedBox(width: 8),
                daysText,
              ],
            ),
            const SizedBox(height: 6),
            bar,
          ] else
            Row(
              children: [
                SizedBox(width: dateWidth, child: dateText),
                const SizedBox(width: 12),
                Expanded(child: bar),
                const SizedBox(width: 12),
                SizedBox(
                  width: daysWidth,
                  child: Align(
                    alignment: AlignmentDirectional.centerEnd,
                    child: daysText,
                  ),
                ),
              ],
            ),
          if (!cycle.counted) ...[
            const SizedBox(height: 4),
            Text(
              l.insightsNotCounted,
              style: TextStyle(fontSize: 12, color: c.textMuted),
            ),
          ],
        ],
      ),
    );
  }
}

class _Bar extends StatelessWidget {
  const _Bar({required this.cycle, required this.cap});

  final CycleRecord cycle;
  final int cap;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    return LayoutBuilder(
      builder: (context, box) {
        final shown = math.min(cycle.length, cap);
        final width = box.maxWidth * shown / cap;
        final periodWidth =
            box.maxWidth * math.min(cycle.periodLength ?? 0, shown) / cap;
        return Align(
          alignment: AlignmentDirectional.centerStart,
          child: Opacity(
            opacity: cycle.counted ? 1 : 0.45,
            child: ClipRRect(
              borderRadius: BorderRadius.circular(5),
              child: SizedBox(
                key: Key('bar-${cycle.start.toIso()}'),
                width: width,
                height: 10,
                child: Row(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    Container(width: periodWidth, color: c.accent),
                    Expanded(
                      child: ColoredBox(color: c.violet.withValues(alpha: 0.4)),
                    ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
