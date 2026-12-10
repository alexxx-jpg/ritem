import 'package:material_ui/material_ui.dart';

import '../../core/app_info.dart';
import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';
import 'widgets/settings_tile.dart';

/// O aplikaciji: različica, izjava, zasebnost, opozorilo o plodnih dneh in
/// licence. Brez povezav na splet.
class AboutScreen extends StatelessWidget {
  const AboutScreen({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    Widget paragraph(String text) => Padding(
      padding: const EdgeInsets.symmetric(horizontal: 4),
      child: Text(
        text,
        style: TextStyle(fontSize: 14, height: 1.4, color: c.text),
      ),
    );
    return Scaffold(
      appBar: AppBar(title: Text(l.settingsAbout)),
      body: ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              'Ritem',
              style: TextStyle(
                fontSize: 24,
                fontWeight: FontWeight.w700,
                color: c.text,
              ),
            ),
          ),
          Padding(
            padding: const EdgeInsets.fromLTRB(4, 4, 4, 0),
            child: Text(
              l.aboutVersion(kAppVersion),
              style: TextStyle(fontSize: 14, color: c.textSecondary),
            ),
          ),
          SettingsSectionTitle(l.aboutDisclaimerTitle),
          paragraph(l.aboutDisclaimer),
          const SizedBox(height: 8),
          paragraph(l.fertileDisclaimer),
          SettingsSectionTitle(l.aboutPrivacyTitle),
          paragraph(l.aboutPrivacy),
          const SizedBox(height: 20),
          SettingsTile(
            key: const Key('about-licenses'),
            title: l.aboutLicenses,
            onTap: () => showLicensePage(
              context: context,
              applicationName: 'Ritem',
              applicationVersion: kAppVersion,
            ),
          ),
        ],
      ),
    );
  }
}
