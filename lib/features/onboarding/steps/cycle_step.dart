import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/model/enums.dart';
import '../../../core/theme/colors.dart';
import '../../../core/widgets/option_row.dart';
import '../../../core/widgets/stepper_row.dart';
import '../../../l10n/app_localizations.dart';
import '../onboarding_controller.dart';
import '../widgets/step_header.dart';

/// Korak 5: dolžini menstruacije in cikla ter rednost.
class CycleStep extends ConsumerWidget {
  const CycleStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final d = ref.watch(onboardingControllerProvider);
    final ctrl = ref.read(onboardingControllerProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepHeader(title: l.obCycleTitle, subtitle: l.obEstimateEnough),
        StepperRow(
          label: l.obPeriodLength,
          value: d.periodLength,
          min: kMinPeriodLength,
          max: kMaxPeriodLength,
          format: l.daysCount,
          onChanged: ctrl.setPeriodLength,
        ),
        const SizedBox(height: 10),
        StepperRow(
          label: l.obCycleLength,
          value: d.cycleLength,
          min: kMinCycleLength,
          max: kMaxCycleLength,
          format: l.daysCount,
          onChanged: ctrl.setCycleLength,
        ),
        const SizedBox(height: 28),
        Text(
          l.obRegularQuestion,
          style: TextStyle(
            fontSize: 16,
            fontWeight: FontWeight.w600,
            color: c.text,
          ),
        ),
        const SizedBox(height: 12),
        for (final (r, label) in [
          (Regularity.mostly, l.regMostly),
          (Regularity.no, l.regNo),
          (Regularity.unknown, l.regUnknown),
        ]) ...[
          OptionRow(
            label: label,
            selected: d.regularity == r,
            onTap: () => ctrl.setRegularity(r),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
