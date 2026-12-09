import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/theme/colors.dart';
import '../../../l10n/app_localizations.dart';
import '../onboarding_controller.dart';
import '../widgets/step_header.dart';

/// Korak 2: neobvezno ime za pozdrav.
class NameStep extends ConsumerStatefulWidget {
  const NameStep({super.key});

  @override
  ConsumerState<NameStep> createState() => _NameStepState();
}

class _NameStepState extends ConsumerState<NameStep> {
  late final TextEditingController _text = TextEditingController(
    text: ref.read(onboardingControllerProvider).name ?? '',
  );

  @override
  void dispose() {
    _text.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    OutlineInputBorder border(Color color) => OutlineInputBorder(
      borderRadius: BorderRadius.circular(14),
      borderSide: BorderSide(color: color),
    );
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepHeader(title: l.obNameTitle, subtitle: l.obNameBody),
        TextField(
          controller: _text,
          textCapitalization: TextCapitalization.words,
          textInputAction: TextInputAction.done,
          autocorrect: false,
          enableSuggestions: false,
          maxLength: 40,
          style: TextStyle(fontSize: 16, color: c.text),
          decoration: InputDecoration(
            hintText: l.obNameHint,
            hintStyle: TextStyle(color: c.textMuted),
            counterText: '',
            enabledBorder: border(c.border),
            focusedBorder: border(c.accent),
          ),
          onChanged: ref.read(onboardingControllerProvider.notifier).setName,
        ),
      ],
    );
  }
}
