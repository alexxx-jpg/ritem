import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/db/providers.dart';
import 'core/model/enums.dart';
import 'core/theme/theme.dart';
import 'features/lock/lock_gate.dart';
import 'features/reminders/reminder_sync.dart';
import 'l10n/app_locale.dart';
import 'l10n/app_localizations.dart';
import 'router.dart';

class RitemApp extends ConsumerWidget {
  const RitemApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    ref.watch(reminderSyncProvider);
    final settings = ref.watch(settingsProvider).value;
    final code = settings?.localeCode;
    return MaterialApp.router(
      routerConfig: ref.watch(routerProvider),
      builder: (context, child) => LockGate(child: child!),
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: switch (settings?.theme ?? ThemePref.dark) {
        ThemePref.system => ThemeMode.system,
        ThemePref.dark => ThemeMode.dark,
        ThemePref.light => ThemeMode.light,
      },
      locale: code == null ? null : Locale(code),
      supportedLocales: kSupportedLocales,
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      localeResolutionCallback: (locale, _) => resolveAppLocale(locale),
    );
  }
}
