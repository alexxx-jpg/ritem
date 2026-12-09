import 'package:material_ui/material_ui.dart';

import '../../../core/theme/colors.dart';

/// Obrobljena vrstica »oznaka   − 29 dni +«.
class StepperRow extends StatelessWidget {
  const StepperRow({
    super.key,
    required this.label,
    required this.value,
    required this.min,
    required this.max,
    required this.format,
    required this.onChanged,
  });

  final String label;
  final int value;
  final int min;
  final int max;
  final String Function(int) format;
  final ValueChanged<int> onChanged;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    final canDec = value > min;
    final canInc = value < max;
    return Semantics(
      label: label,
      value: format(value),
      increasedValue: canInc ? format(value + 1) : null,
      decreasedValue: canDec ? format(value - 1) : null,
      onIncrease: canInc ? () => onChanged(value + 1) : null,
      onDecrease: canDec ? () => onChanged(value - 1) : null,
      child: ExcludeSemantics(
        child: Container(
          padding: const EdgeInsets.only(left: 16, right: 4),
          constraints: const BoxConstraints(minHeight: 56),
          decoration: BoxDecoration(
            border: Border.all(color: c.border),
            borderRadius: BorderRadius.circular(14),
          ),
          child: Row(
            children: [
              Expanded(
                child: Text(
                  label,
                  style: TextStyle(fontSize: 15, color: c.text),
                ),
              ),
              IconButton(
                onPressed: canDec ? () => onChanged(value - 1) : null,
                icon: const Icon(Icons.remove),
                color: c.accentText,
                disabledColor: c.textMuted,
              ),
              SizedBox(
                width: 64,
                child: Text(
                  format(value),
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 15,
                    fontWeight: FontWeight.w600,
                    color: c.text,
                  ),
                ),
              ),
              IconButton(
                onPressed: canInc ? () => onChanged(value + 1) : null,
                icon: const Icon(Icons.add),
                color: c.accentText,
                disabledColor: c.textMuted,
              ),
            ],
          ),
        ),
      ),
    );
  }
}
