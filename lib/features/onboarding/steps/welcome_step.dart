import 'package:material_ui/material_ui.dart';

import '../../../core/theme/colors.dart';
import '../../../l10n/app_localizations.dart';

/// Korak 1: dobrodošlica.
class WelcomeStep extends StatelessWidget {
  const WelcomeStep({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.center,
      children: [
        const SizedBox(height: 120),
        Icon(Icons.nightlight_outlined, size: 64, color: c.accent),
        const SizedBox(height: 32),
        Semantics(
          header: true,
          child: Text(
            l.obWelcomeTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: c.text,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          l.obWelcomeBody,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, color: c.textSecondary),
        ),
        const SizedBox(height: 32),
        Text(
          l.obDataOnDevice,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: c.textSecondary),
        ),
      ],
    );
  }
}
