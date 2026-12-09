import 'package:material_ui/material_ui.dart';

import '../../l10n/app_localizations.dart';

/// Začasen zaslon; nadomesti ga naloga 9.
class TodayScreen extends StatelessWidget {
  const TodayScreen({super.key});

  @override
  Widget build(BuildContext context) =>
      Center(child: Text(AppLocalizations.of(context)!.tabToday));
}
