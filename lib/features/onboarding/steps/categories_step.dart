import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/model/log_category.dart';
import '../../../core/theme/colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../../l10n/labels.dart';
import '../onboarding_controller.dart';
import '../widgets/step_header.dart';

/// Korak 6: izbira kategorij (opombe so vedno na voljo, zato jih ni med čipi).
class CategoriesStep extends ConsumerWidget {
  const CategoriesStep({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final selected = ref.watch(
      onboardingControllerProvider.select((d) => d.categories),
    );
    final ctrl = ref.read(onboardingControllerProvider.notifier);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        StepHeader(title: l.obCategoriesTitle),
        Wrap(
          spacing: 8,
          runSpacing: 10,
          children: [
            for (final cat in LogCategory.values)
              if (cat != LogCategory.notes)
                CategoryChip(
                  key: Key('chip-${cat.name}'),
                  label: categoryLabel(l, cat),
                  selected: selected.contains(cat),
                  onTap: () => ctrl.toggleCategory(cat),
                ),
          ],
        ),
      ],
    );
  }
}

/// Zaobljen čip; izbran je poln koralni s kljukico.
class CategoryChip extends StatelessWidget {
  const CategoryChip({
    super.key,
    required this.label,
    required this.selected,
    required this.onTap,
  });

  final String label;
  final bool selected;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    final radius = BorderRadius.circular(999);
    final fg = selected ? c.onAccent : c.onChip;
    return Semantics(
      selected: selected,
      button: true,
      child: Material(
        color: selected ? c.accent : c.chip,
        shape: RoundedRectangleBorder(borderRadius: radius),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 44),
            child: Padding(
              padding: EdgeInsets.only(
                left: selected ? 12 : 16,
                right: 16,
                top: 10,
                bottom: 10,
              ),
              child: Row(
                mainAxisSize: MainAxisSize.min,
                children: [
                  if (selected) ...[
                    Icon(Icons.check, size: 18, color: fg),
                    const SizedBox(width: 6),
                  ],
                  Text(
                    label,
                    style: TextStyle(
                      fontSize: 14,
                      fontWeight: FontWeight.w600,
                      color: fg,
                    ),
                  ),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
