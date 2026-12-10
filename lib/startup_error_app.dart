import 'package:material_ui/material_ui.dart';

import 'core/theme/colors.dart';
import 'core/theme/theme.dart';
import 'l10n/app_localizations.dart';

/// Minimalna aplikacija, ki se pokaže, ko baze ob zagonu ni mogoče odpreti.
///
/// Brez obnovitve: samo mirno sporočilo, da podatki niso izbrisani. Jezik
/// sledi sistemu (privzeto slovenščina), tema je vedno temna.
class StartupErrorApp extends StatelessWidget {
  const StartupErrorApp({super.key});

  @override
  Widget build(BuildContext context) {
    return MaterialApp(
      debugShowCheckedModeBanner: false,
      theme: buildTheme(Brightness.dark),
      themeMode: ThemeMode.dark,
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
      home: const _StartupErrorScreen(),
    );
  }
}

class _StartupErrorScreen extends StatelessWidget {
  const _StartupErrorScreen();

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    return Scaffold(
      body: SafeArea(
        child: Center(
          child: SingleChildScrollView(
            padding: const EdgeInsets.all(32),
            child: Column(
              mainAxisSize: MainAxisSize.min,
              children: [
                Text(
                  l.startupErrorTitle,
                  textAlign: TextAlign.center,
                  style: TextStyle(
                    fontSize: 20,
                    fontWeight: FontWeight.w600,
                    color: c.text,
                  ),
                ),
                const SizedBox(height: 12),
                Text(
                  l.startupErrorBody,
                  textAlign: TextAlign.center,
                  style: TextStyle(fontSize: 15, color: c.textSecondary),
                ),
              ],
            ),
          ),
        ),
      ),
    );
  }
}
