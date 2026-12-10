import 'package:flutter/widgets.dart';

/// Jeziki aplikacije; prvi je privzeti.
const kSupportedLocales = [Locale('sl'), Locale('en')];

/// Izbere podprt jezik za [locale] (po kodi jezika); sicer slovenščino.
Locale resolveAppLocale(Locale? locale) {
  for (final s in kSupportedLocales) {
    if (s.languageCode == locale?.languageCode) return s;
  }
  return kSupportedLocales.first;
}

/// Jezik aplikacije: izbran v nastavitvah ([localeCode]) ali sistemski.
///
/// Sistemski jezik je prvi prednostni jezik sistema (kot ga `MaterialApp`
/// poda `localeResolutionCallback`), prebran prek [WidgetsBinding], da ga
/// testi lahko nastavijo.
Locale appLocaleFor(String? localeCode) {
  if (localeCode != null) return resolveAppLocale(Locale(localeCode));
  final preferred = WidgetsBinding.instance.platformDispatcher.locales;
  return resolveAppLocale(preferred.isEmpty ? null : preferred.first);
}
