import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/providers.dart';
import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';

/// Enkrat pokaže opozorilo o oceni plodnih dni in si zapomni, da je bilo
/// videno (tudi ob zaprtju s potegom). Če je že videno, ne naredi ničesar;
/// klicatelj poskrbi, da ga ne pokliče dvakrat. Če shranjevanje ne uspe, se
/// opozorilo pokaže znova ob naslednjem odprtju.
Future<void> showFertileDisclaimerOnce(
  BuildContext context,
  WidgetRef ref,
) async {
  if (!context.mounted) return;
  final settings = ref.read(settingsProvider).value;
  if (settings == null || settings.fertileDisclaimerSeen) return;
  final repo = ref.read(settingsRepositoryProvider);
  try {
    await showModalBottomSheet<void>(
      context: context,
      builder: (context) => const FertileDisclaimerSheet(),
    );
    final current = await repo.load();
    await repo.save(current.copyWith(fertileDisclaimerSeen: true));
  } catch (e, st) {
    if (kDebugMode) debugPrint('Fertile disclaimer failed: $e\n$st');
  }
}

/// Vsebina lista z opozorilom in gumbom »Razumem«.
class FertileDisclaimerSheet extends StatelessWidget {
  const FertileDisclaimerSheet({super.key});

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    return SafeArea(
      child: Padding(
        padding: const EdgeInsets.fromLTRB(24, 28, 24, 20),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            Icon(Icons.info_outline, color: c.accentText),
            const SizedBox(height: 16),
            Text(
              l.fertileDisclaimer,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 16, color: c.text),
            ),
            const SizedBox(height: 24),
            FilledButton(
              style: FilledButton.styleFrom(
                padding: const EdgeInsets.symmetric(vertical: 16),
              ),
              onPressed: () => Navigator.of(context).pop(),
              child: Text(l.understood),
            ),
          ],
        ),
      ),
    );
  }
}
