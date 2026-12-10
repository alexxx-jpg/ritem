import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../lock/lock_flows.dart';
import '../onboarding_controller.dart';
import '../widgets/step_header.dart';

/// Korak 7: opomnik pred menstruacijo in zaklep s PIN-om.
///
/// Ob vklopu zaklepa se PIN takoj shrani; v nastavitve se zaklep zapiše šele
/// ob zaključku čarovnika. Ob izklopu se PIN pobriše.
class RemindersStep extends ConsumerStatefulWidget {
  const RemindersStep({super.key});

  @override
  ConsumerState<RemindersStep> createState() => _RemindersStepState();
}

class _RemindersStepState extends ConsumerState<RemindersStep> {
  bool _busy = false;

  Future<void> _toggleLock(bool on) async {
    if (_busy) return;
    _busy = true;
    try {
      final ctrl = ref.read(onboardingControllerProvider.notifier);
      if (on) {
        if (await setUpLock(context, ref) && mounted) {
          ctrl.setLockEnabled(true);
        }
      } else {
        ctrl.setLockEnabled(false);
        await clearPinQuietly(ref);
      }
    } finally {
      _busy = false;
    }
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final reminder = ref.watch(
      onboardingControllerProvider.select((d) => d.periodReminder),
    );
    final lock = ref.watch(
      onboardingControllerProvider.select((d) => d.lockEnabled),
    );
    final ctrl = ref.read(onboardingControllerProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepHeader(title: l.obRemindersTitle),
        _StepSwitch(
          value: reminder,
          onChanged: ctrl.setPeriodReminder,
          title: l.obReminderLabel,
          subtitle: l.obReminderDesc,
        ),
        const SizedBox(height: 12),
        _StepSwitch(
          key: const Key('ob-lock'),
          value: lock,
          onChanged: _toggleLock,
          title: l.lockEnable,
          subtitle: l.lockExplain,
        ),
      ],
    );
  }
}

class _StepSwitch extends StatelessWidget {
  const _StepSwitch({
    super.key,
    required this.value,
    required this.onChanged,
    required this.title,
    required this.subtitle,
  });

  final bool value;
  final ValueChanged<bool> onChanged;
  final String title;
  final String subtitle;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    return Material(
      color: value ? c.selectedRow : Colors.transparent,
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(14),
        side: BorderSide(color: value ? c.accent : c.border),
      ),
      clipBehavior: Clip.antiAlias,
      child: SwitchListTile(
        value: value,
        onChanged: onChanged,
        shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
        contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
        activeThumbColor: c.onAccent,
        activeTrackColor: c.accent,
        inactiveThumbColor: c.textSecondary,
        inactiveTrackColor: c.surface,
        title: Text(
          title,
          style: TextStyle(
            fontSize: 15,
            fontWeight: FontWeight.w600,
            color: c.text,
          ),
        ),
        subtitle: Padding(
          padding: const EdgeInsets.only(top: 4),
          child: Text(
            subtitle,
            style: TextStyle(fontSize: 13, color: c.textSecondary),
          ),
        ),
      ),
    );
  }
}
