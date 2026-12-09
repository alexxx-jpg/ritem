import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import 'core/db/providers.dart';
import 'core/model/enums.dart';
import 'core/theme/theme.dart';
import 'l10n/app_localizations.dart';
import 'router.dart';

class RitemApp extends ConsumerWidget {
  const RitemApp({super.key});

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final settings = ref.watch(settingsProvider).value;
    final code = settings?.localeCode;
    return MaterialApp.router(
      routerConfig: ref.watch(routerProvider),
      theme: buildTheme(Brightness.light),
      darkTheme: buildTheme(Brightness.dark),
      themeMode: switch (settings?.theme ?? ThemePref.dark) {
        ThemePref.system => ThemeMode.system,
        ThemePref.dark => ThemeMode.dark,
        ThemePref.light => ThemeMode.light,
      },
      locale: code == null ? null : Locale(code),
      supportedLocales: const [Locale('sl'), Locale('en')],
      localizationsDelegates: [
        AppLocalizations.delegate,
        ...GlobalMaterialLocalizations.delegates,
      ],
      localeResolutionCallback: (locale, supported) {
        for (final s in supported) {
          if (s.languageCode == locale?.languageCode) return s;
        }
        return const Locale('sl');
      },
    );
  }
}
