import 'package:material_ui/material_ui.dart';

import '../../core/model/log_category.dart';
import '../../core/theme/colors.dart';
import '../../core/widgets/category_chip.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';

/// Naslov kategorije v listu za beleženje.
class SectionTitle extends StatelessWidget {
  const SectionTitle(this.text, {super.key});

  final String text;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    return Padding(
      padding: const EdgeInsets.only(bottom: 10),
      child: Text(
        text,
        style: TextStyle(
          fontSize: 14,
          fontWeight: FontWeight.w600,
          color: c.textSecondary,
        ),
      ),
    );
  }
}

/// Kategorija `single`/`multi`: naslov in čipi; dotik takoj shrani.
class CategorySection extends StatelessWidget {
  const CategorySection({
    super.key,
    required this.category,
    required this.selected,
    required this.onToggle,
  });

  final LogCategory category;
  final List<String> selected;
  final ValueChanged<String> onToggle;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        SectionTitle(categoryLabel(l, category)),
        Wrap(
          spacing: 8,
          runSpacing: 10,
          children: [
            for (final option in category.options)
              CategoryChip(
                key: Key('log-${category.name}-$option'),
                label: valueLabel(l, category, option),
                selected: selected.contains(option),
                onTap: () => onToggle(option),
              ),
          ],
        ),
      ],
    );
  }
}
