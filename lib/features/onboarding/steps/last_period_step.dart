import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/clock.dart';
import '../../../core/model/enums.dart';
import '../../../core/theme/colors.dart';
import '../../../l10n/app_localizations.dart';
import '../onboarding_controller.dart';
import '../widgets/month_calendar.dart';
import '../../../core/widgets/option_row.dart';
import '../widgets/step_header.dart';

/// Korak 4: zadnja menstruacija; po porodu najprej vprašanje, ali se je
/// menstruacija že vrnila, pri »Ne« pa izbira datuma poroda.
class LastPeriodStep extends ConsumerWidget {
  const LastPeriodStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final d = ref.watch(onboardingControllerProvider);
    final ctrl = ref.read(onboardingControllerProvider.notifier);
    final today = ref.watch(todayProvider);
    final postpartum = d.mode == LifeMode.postpartum;

    final hint = TextStyle(fontSize: 14, color: c.textSecondary);
    final periodPicker = [
      Text(l.obPickRangeHint, style: hint),
      const SizedBox(height: 8),
      MonthCalendar(
        key: const ValueKey('period-calendar'),
        today: today,
        start: d.lastStart,
        end: d.lastEnd,
        onTap: ctrl.pickDay,
      ),
      const SizedBox(height: 12),
      OptionRow(
        label: l.obDontRemember,
        selected: d.dontRemember,
        onTap: ctrl.setDontRemember,
      ),
    ];

    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepHeader(
          title: postpartum ? l.obPostpartumReturned : l.obLastPeriodTitle,
        ),
        if (postpartum) ...[
          Row(
            children: [
              Expanded(
                child: OptionRow(
                  label: l.yes,
                  selected: d.periodReturned == true,
                  onTap: () => ctrl.setPeriodReturned(true),
                ),
              ),
              const SizedBox(width: 10),
              Expanded(
                child: OptionRow(
                  label: l.no,
                  selected: d.periodReturned == false,
                  onTap: () => ctrl.setPeriodReturned(false),
                ),
              ),
            ],
          ),
          const SizedBox(height: 24),
          if (d.periodReturned == true) ...[
            Text(
              l.obLastPeriodTitle,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: c.text,
              ),
            ),
            const SizedBox(height: 4),
            ...periodPicker,
          ],
          if (d.periodReturned == false) ...[
            Text(
              l.obBirthDate,
              style: TextStyle(
                fontSize: 16,
                fontWeight: FontWeight.w600,
                color: c.text,
              ),
            ),
            const SizedBox(height: 4),
            Text(l.obOptional, style: hint),
            const SizedBox(height: 8),
            MonthCalendar(
              key: const ValueKey('birth-calendar'),
              today: today,
              start: d.birthDate,
              onTap: (day) =>
                  ctrl.setBirthDate(day == d.birthDate ? null : day),
            ),
          ],
        ] else
          ...periodPicker,
      ],
    );
  }
}
