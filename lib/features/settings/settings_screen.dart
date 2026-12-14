import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:go_router/go_router.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/providers.dart';
import '../../core/db/settings_editor.dart';
import '../../core/model/enums.dart';
import '../../core/model/user_settings.dart';
import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';
import '../onboarding/steps/mode_step.dart' show modeLabel;
import 'appearance_language.dart';
import 'update_settings.dart';
import 'widgets/settings_tile.dart';

/// Nastavitve: razdelki z vrsticami; videz in jezik se izbereta v spodnjem listu.
class SettingsScreen extends ConsumerWidget {
  const SettingsScreen({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final s = ref.watch(settingsProvider).value;
    Future<void> update(UserSettings Function(UserSettings s) change) =>
        updateSettings(context, ref.read(settingsEditorProvider), change);

    final Widget body;
    if (s == null) {
      body = const SizedBox.shrink();
    } else {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 0, 16, 24),
        children: [
          SettingsSectionTitle(l.settingsSectionYou),
          SettingsTile(
            key: const Key('set-profile'),
            title: l.settingsProfile,
            onTap: () => context.go('/settings/profile'),
            subtitle:
                '${(s.name?.trim().isNotEmpty ?? false) ? s.name!.trim() : l.settingsNoName}'
                ' · ${modeLabel(l, s.mode)}',
          ),
          SettingsTile(
            key: const Key('set-categories'),
            title: l.settingsCategories,
            subtitle: l.categoriesCount(s.categories.length),
            onTap: () => context.go('/settings/categories'),
          ),
          SettingsSectionTitle(l.settingsSectionRemindersPrivacy),
          SettingsTile(
            key: const Key('set-reminders'),
            title: l.settingsReminders,
            onTap: () => context.go('/settings/reminders'),
          ),
          SettingsTile(
            key: const Key('set-lock'),
            title: l.settingsLock,
            subtitle: s.lockEnabled ? l.stateOn : l.stateOff,
            onTap: () => context.go('/settings/lock'),
          ),
          SettingsSectionTitle(l.settingsSectionAppearance),
          SettingsTile(
            key: const Key('set-theme'),
            title: l.settingsTheme,
            subtitle: themeLabel(l, s.theme),
            onTap: () => showChoiceSheet<ThemePref>(
              context,
              title: l.settingsTheme,
              options: [
                for (final t in [
                  ThemePref.dark,
                  ThemePref.light,
                  ThemePref.system,
                ])
                  (t, themeLabel(l, t)),
              ],
              selected: s.theme,
              onSelected: (t) => update((s) => s.copyWith(theme: t)),
            ),
          ),
          SettingsTile(
            key: const Key('set-style'),
            title: l.settingsStyle,
            subtitle: styleLabel(l, s.style),
            onTap: () => showChoiceSheet<VisualStyle>(
              context,
              title: l.settingsStyle,
              options: [
                for (final v in [VisualStyle.classic, VisualStyle.fun])
                  (v, styleLabel(l, v)),
              ],
              subtitleOf: (v) => styleHint(l, v),
              selected: s.style,
              onSelected: (v) => update((s) => s.copyWith(style: v)),
            ),
          ),
          SettingsTile(
            key: const Key('set-language'),
            title: l.settingsLanguage,
            subtitle: languageLabel(l, s.localeCode),
            onTap: () => showChoiceSheet<String?>(
              context,
              title: l.settingsLanguage,
              options: [
                for (final code in <String?>[null, 'sl', 'en'])
                  (code, languageLabel(l, code)),
              ],
              selected: s.localeCode,
              onSelected: (code) => update((s) => s.copyWith(localeCode: code)),
            ),
          ),
          SettingsSectionTitle(l.settingsSectionData),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              l.settingsDataOnDevice,
              style: TextStyle(fontSize: 14, color: c.textSecondary),
            ),
          ),
          SettingsSectionTitle(l.settingsSectionMore),
          SettingsTile(
            key: const Key('set-info'),
            title: l.settingsInfo,
            onTap: () => context.go('/settings/info'),
          ),
          SettingsTile(
            key: const Key('set-about'),
            title: l.settingsAbout,
            onTap: () => context.go('/settings/about'),
          ),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(l.tabSettings)),
      body: body,
    );
  }
}
