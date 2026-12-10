import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/model/enums.dart';
import '../../../l10n/app_localizations.dart';
import '../onboarding_controller.dart';
import '../../../core/widgets/option_row.dart';
import '../widgets/step_header.dart';

String modeLabel(AppLocalizations l, LifeMode m) => switch (m) {
  LifeMode.tracking => l.modeTracking,
  LifeMode.conceiving => l.modeConceiving,
  LifeMode.postpartum => l.modePostpartum,
  LifeMode.perimenopause => l.modePerimenopause,
};

/// Korak 3: kaj je zdaj pomembno (način).
class ModeStep extends ConsumerWidget {
  const ModeStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final mode = ref.watch(onboardingControllerProvider.select((d) => d.mode));
    final ctrl = ref.read(onboardingControllerProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepHeader(title: l.obModeTitle),
        for (final m in LifeMode.values) ...[
          OptionRow(
            label: modeLabel(l, m),
            selected: m == mode,
            onTap: () => ctrl.setMode(m),
          ),
          const SizedBox(height: 10),
        ],
      ],
    );
  }
}
