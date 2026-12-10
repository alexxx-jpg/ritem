import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';
import '../onboarding/widgets/option_row.dart';
import '../../core/model/enums.dart';

/// Spodnji list z izbirami (`OptionRow`); ob izbiri se list zapre.
Future<void> showChoiceSheet<T>(
  BuildContext context, {
  required String title,
  required List<(T value, String label)> options,
  required T selected,
  required ValueChanged<T> onSelected,
}) {
  return showModalBottomSheet<void>(
    context: context,
    isScrollControlled: true,
    showDragHandle: true,
    builder: (sheetContext) {
      final c = Theme.of(sheetContext).extension<RitemColors>()!;
      return SafeArea(
        child: SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(20, 0, 20, 20),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.start,
            children: [
              Padding(
                padding: const EdgeInsets.only(bottom: 12),
                child: Semantics(
                  header: true,
                  child: Text(
                    title,
                    style: TextStyle(
                      fontSize: 18,
                      fontWeight: FontWeight.w600,
                      color: c.text,
                    ),
                  ),
                ),
              ),
              for (final (value, label) in options)
                Padding(
                  padding: const EdgeInsets.only(bottom: 8),
                  child: OptionRow(
                    label: label,
                    selected: value == selected,
                    onTap: () {
                      Navigator.of(sheetContext).pop();
                      onSelected(value);
                    },
                  ),
                ),
            ],
          ),
        ),
      );
    },
  );
}

String themeLabel(AppLocalizations l, ThemePref t) => switch (t) {
  ThemePref.dark => l.themeDark,
  ThemePref.light => l.themeLight,
  ThemePref.system => l.followSystem,
};

/// `null` pomeni »kot sistem«.
String languageLabel(AppLocalizations l, String? code) => switch (code) {
  'sl' => 'Slovenščina',
  'en' => 'English',
  _ => l.followSystem,
};
