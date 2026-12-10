import 'package:flutter/foundation.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/settings_editor.dart';
import '../../core/model/user_settings.dart';
import '../../l10n/app_localizations.dart';

/// Shrani spremembo prek [editor]; ob napaki pokaže `errGeneric`. Vrne, ali
/// je shranjevanje uspelo.
Future<bool> updateSettings(
  BuildContext context,
  SettingsEditor editor,
  UserSettings Function(UserSettings s) change,
) async {
  try {
    await editor.update(change);
    return true;
  } catch (e) {
    if (kDebugMode) debugPrint('Saving settings failed: $e');
    if (!context.mounted) return false;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context)!.errGeneric)),
    );
    return false;
  }
}
