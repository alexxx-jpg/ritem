import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/prediction/cycle_status.dart';
import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import 'cycle_bars.dart';
import 'insights_math.dart';
import 'insights_providers.dart';

/// Vrstni red faz v razdelku zapisov.
const _phaseOrder = [
  CyclePhase.menstruation,
  CyclePhase.follicular,
  CyclePhase.ovulationEstimate,
  CyclePhase.luteal,
];

/// Vpogledi: povprečja, pretekli cikli in najpogostejši zapisi po fazah.
class InsightsScreen extends ConsumerWidget {
  const InsightsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final async = ref.watch(insightsProvider);

    final Widget body;
    if (async.hasError && !async.hasValue) {
      body = _Centered(text: l.errLoad, color: c.text);
    } else if (async.value case final insights?) {
      body = insights.isEmpty
          ? _Centered(text: l.insightsEmpty, color: c.textSecondary)
          : _Content(insights: insights);
    } else {
      body = const SizedBox.shrink();
    }
    return Scaffold(
      appBar: AppBar(title: Text(l.tabInsights)),
      body: body,
    );
  }
}

class _Centered extends StatelessWidget {
  const _Centered({required this.text, required this.color});

  final String text;
  final Color color;

  @override
  Widget build(BuildContext context) => Center(
    child: SingleChildScrollView(
      padding: const EdgeInsets.all(32),
      child: Text(
        text,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 15, color: color),
      ),
    ),
  );
}

class _Content extends StatelessWidget {
  const _Content({required this.insights});

  final Insights insights;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final stats = insights.cycleStats;
    final tiles = [
      for (final (label, value) in [
        (l.insightsAvgCycle, stats?.averageCycle),
        (l.insightsAvgPeriod, insights.averagePeriod),
        (l.insightsShortest, stats?.shortest),
        (l.insightsLongest, stats?.longest),
        (l.insightsVariability, stats?.variability),
      ])
        if (value != null) _StatTile(value: l.daysCount(value), label: label),
    ];
    final phases = [
      for (final p in _phaseOrder)
        if (insights.topSymptoms[p] case final list? when list.isNotEmpty)
          (p, list),
    ];
    final sectionStyle = TextStyle(
      fontSize: 16,
      fontWeight: FontWeight.w600,
      color: c.text,
    );

    return ListView(
      padding: const EdgeInsets.fromLTRB(20, 8, 20, 32),
      children: [
        if (tiles.isNotEmpty) _StatGrid(tiles: tiles),
        const SizedBox(height: 28),
        Semantics(
          header: true,
          child: Text(l.insightsCycles, style: sectionStyle),
        ),
        const SizedBox(height: 8),
        CycleBars(cycles: insights.cycles),
        if (phases.isNotEmpty) ...[
          const SizedBox(height: 28),
          Semantics(
            header: true,
            child: Text(l.insightsSymptoms, style: sectionStyle),
          ),
          const SizedBox(height: 4),
          Text(
            l.insightsPhaseNote,
            style: TextStyle(fontSize: 12, color: c.textSecondary),
          ),
          for (final (phase, list) in phases) ...[
            const SizedBox(height: 16),
            Semantics(
              header: true,
              child: Text(
                _phaseTitle(l, phase),
                style: TextStyle(
                  fontSize: 14,
                  fontWeight: FontWeight.w600,
                  color: c.onChip,
                ),
              ),
            ),
            const SizedBox(height: 6),
            for (final s in list)
              Padding(
                padding: const EdgeInsets.symmetric(vertical: 3),
                child: Text(
                  '${valueLabel(l, s.category, s.value)} · '
                  '${l.insightsTimes(s.count)}',
                  style: TextStyle(fontSize: 14, color: c.text),
                ),
              ),
          ],
        ],
      ],
    );
  }
}

String _phaseTitle(AppLocalizations l, CyclePhase p) => switch (p) {
  CyclePhase.menstruation => l.phaseMenstruation,
  CyclePhase.follicular => l.phaseFollicular,
  CyclePhase.ovulationEstimate => l.phaseOvulation,
  CyclePhase.luteal => l.phaseLuteal,
};

/// Ploščice po dve v vrsti; pri veliki pisavi (> 1,5×) ena v vrsti.
class _StatGrid extends StatelessWidget {
  const _StatGrid({required this.tiles});

  final List<Widget> tiles;

  @override
  Widget build(BuildContext context) {
    final perRow = MediaQuery.textScalerOf(context).scale(1) > 1.5 ? 1 : 2;
    return Column(
      children: [
        for (var i = 0; i < tiles.length; i += perRow) ...[
          if (i > 0) const SizedBox(height: 12),
          IntrinsicHeight(
            child: Row(
              crossAxisAlignment: CrossAxisAlignment.stretch,
              children: [
                for (var j = i; j < i + perRow; j++) ...[
                  if (j > i) const SizedBox(width: 12),
                  Expanded(
                    child: j < tiles.length ? tiles[j] : const SizedBox(),
                  ),
                ],
              ],
            ),
          ),
        ],
      ],
    );
  }
}

class _StatTile extends StatelessWidget {
  const _StatTile({required this.value, required this.label});

  final String value;
  final String label;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    return MergeSemantics(
      child: Container(
        padding: const EdgeInsets.all(16),
        decoration: BoxDecoration(
          color: c.surface,
          borderRadius: BorderRadius.circular(18),
        ),
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.start,
          children: [
            Text(
              value,
              style: TextStyle(
                fontSize: 20,
                fontWeight: FontWeight.w600,
                color: c.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(label, style: TextStyle(fontSize: 12, color: c.textSecondary)),
          ],
        ),
      ),
    );
  }
}
