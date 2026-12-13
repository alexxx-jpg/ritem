import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';

/// Zaobljen čip s fazo cikla (Classic in Fun Danes).
class PhaseChip extends StatelessWidget {
  const PhaseChip({super.key, required this.label});

  final String label;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 14, vertical: 6),
      decoration: BoxDecoration(
        color: c.chip,
        borderRadius: BorderRadius.circular(999),
      ),
      child: Text(
        label,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 13,
          fontWeight: FontWeight.w600,
          color: c.onChip,
        ),
      ),
    );
  }
}
