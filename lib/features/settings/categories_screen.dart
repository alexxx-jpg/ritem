import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/providers.dart';
import '../../core/db/settings_editor.dart';
import '../../core/model/log_category.dart';
import '../../core/theme/colors.dart';
import '../../core/widgets/category_chip.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import 'update_settings.dart';

/// Nastavitve »Kaj beležim«: čipi kategorij v vrstnem redu enuma, takojšnje
/// shranjevanje. Pretok je vedno izbran; opombe so vedno na voljo, zato jih ni
/// med čipi (kot v čarovniku).
class CategoriesScreen extends ConsumerWidget {
  const CategoriesScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final s = ref.watch(settingsProvider).value;

    final Widget body;
    if (s == null) {
      body = const SizedBox.shrink();
    } else {
      // Preklop glede na shranjene kategorije, da se hitri dotiki ne izgubijo.
      Future<void> toggle(LogCategory cat) =>
          updateSettings(context, ref.read(settingsEditorProvider), (cur) {
            final next = {...cur.categories};
            if (!next.remove(cat)) next.add(cat);
            next.add(LogCategory.flow);
            return cur.copyWith(categories: next);
          });

      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Wrap(
            spacing: 8,
            runSpacing: 10,
            children: [
              for (final cat in LogCategory.values)
                if (cat != LogCategory.notes)
                  CategoryChip(
                    key: Key('chip-${cat.name}'),
                    label: categoryLabel(l, cat),
                    selected:
                        cat == LogCategory.flow || s.categories.contains(cat),
                    onTap: cat == LogCategory.flow ? null : () => toggle(cat),
                  ),
            ],
          ),
          const SizedBox(height: 16),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              l.flowAlwaysOn,
              style: TextStyle(fontSize: 14, color: c.textSecondary),
            ),
          ),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(l.settingsCategories)),
      body: body,
    );
  }
}
