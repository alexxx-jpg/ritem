import 'package:material_ui/material_ui.dart';

import '../theme/colors.dart';

/// Obrobljena vrstica z eno možnostjo; izbrana ima koralno obrobo, ozadje
/// `selectedRow` in kljukico.
class OptionRow extends StatelessWidget {
  const OptionRow({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
    this.subtitle,
  });

  final String label;

  /// Neobvezna razlaga pod oznako.
  final String? subtitle;
  final bool selected;
  final VoidCallback onTap;

  Widget _texts(RitemColors c) {
    final title = Text(
      label,
      style: TextStyle(
        fontSize: 15,
        fontWeight: selected ? FontWeight.w600 : FontWeight.w500,
        color: c.text,
      ),
    );
    final sub = subtitle;
    if (sub == null) return title;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        title,
        const SizedBox(height: 2),
        Text(sub, style: TextStyle(fontSize: 13, color: c.textSecondary)),
      ],
    );
  }

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    final radius = BorderRadius.circular(14);
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      child: Material(
        color: selected ? c.selectedRow : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? c.accent : c.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  Expanded(child: _texts(c)),
                  if (selected)
                    Icon(Icons.check, size: 20, color: c.accentText),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
