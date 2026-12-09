import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/model/log_category.dart';
import '../../../core/widgets/category_chip.dart';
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
