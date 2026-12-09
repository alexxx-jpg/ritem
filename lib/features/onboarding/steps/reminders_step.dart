import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/colors.dart';
import '../../../l10n/app_localizations.dart';
import '../onboarding_controller.dart';
import '../widgets/step_header.dart';

/// Korak 7: opomnik pred menstruacijo. Zaklep doda načrt 3.
class RemindersStep extends ConsumerWidget {
  const RemindersStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final on = ref.watch(
      onboardingControllerProvider.select((d) => d.periodReminder),
    );
    final ctrl = ref.read(onboardingControllerProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepHeader(title: l.obRemindersTitle),
        Material(
          color: on ? c.selectedRow : Colors.transparent,
          shape: RoundedRectangleBorder(
            borderRadius: BorderRadius.circular(14),
            side: BorderSide(color: on ? c.accent : c.border),
          ),
          clipBehavior: Clip.antiAlias,
          child: SwitchListTile(
            value: on,
            onChanged: ctrl.setPeriodReminder,
            shape: RoundedRectangleBorder(
              borderRadius: BorderRadius.circular(14),
            ),
            contentPadding: const EdgeInsets.symmetric(
              horizontal: 16,
              vertical: 4,
            ),
            activeThumbColor: c.onAccent,
            activeTrackColor: c.accent,
            inactiveThumbColor: c.textSecondary,
            inactiveTrackColor: c.surface,
            title: Text(
              l.obReminderLabel,
              style: TextStyle(
                fontSize: 15,
                fontWeight: FontWeight.w600,
                color: c.text,
              ),
            ),
            subtitle: Padding(
              padding: const EdgeInsets.only(top: 4),
              child: Text(
                l.obReminderDesc,
                style: TextStyle(fontSize: 13, color: c.textSecondary),
              ),
            ),
          ),
        ),
      ],
    );
  }
}
