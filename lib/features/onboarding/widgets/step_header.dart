import 'package:material_ui/material_ui.dart';

import '../../../core/theme/colors.dart';

/// Naslov koraka (20 px) z neobveznim podnaslovom v sekundarni barvi.
class StepHeader extends StatelessWidget {
  const StepHeader({super.key, required this.title, this.subtitle});

  final String title;
  final String? subtitle;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    final sub = subtitle;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Semantics(
          header: true,
          child: Text(
            title,
            style: TextStyle(
              fontSize: 20,
              fontWeight: FontWeight.w600,
              color: c.text,
            ),
          ),
        ),
        if (sub != null) ...[
          const SizedBox(height: 6),
          Text(sub, style: TextStyle(fontSize: 14, color: c.textSecondary)),
        ],
        const SizedBox(height: 24),
      ],
    );
  }
}
