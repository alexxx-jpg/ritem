import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/providers.dart';
import '../../core/db/settings_editor.dart';
import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';

/// Ali je list z opozorilom trenutno odprt (ali se odpira). Danes in Koledar
/// ga lahko sprožita hkrati; stanje je v vsebniku, ne statično, da se testi
/// ne prepletajo.
class DisclaimerInFlight extends Notifier<bool> {
  @override
  bool build() => false;

  void set(bool value) {
    if (ref.mounted) state = value;
  }
}

final disclaimerInFlightProvider = NotifierProvider<DisclaimerInFlight, bool>(
  DisclaimerInFlight.new,
);

/// Enkrat pokaže opozorilo o oceni plodnih dni in si zapomni, da je bilo
/// videno (tudi ob zaprtju s potegom). Če je že videno ali je list že odprt,
/// ne naredi ničesar. List prekrije tudi zavihke. Če shranjevanje ne uspe, se
/// opozorilo pokaže znova ob naslednjem odprtju.
Future<void> showFertileDisclaimerOnce(
  BuildContext context,
  WidgetRef ref,
) async {
  if (!context.mounted) return;
  final settings = ref.read(settingsProvider).value;
  if (settings == null || settings.fertileDisclaimerSeen) return;
  final inFlight = ref.read(disclaimerInFlightProvider.notifier);
  if (ref.read(disclaimerInFlightProvider)) return;
  inFlight.set(true);
  final editor = ref.read(settingsEditorProvider);
  try {
    await showModalBottomSheet<void>(
      context: context,
      useRootNavigator: true,
      builder: (context) => const FertileDisclaimerSheet(),
    );
    await editor.update((s) => s.copyWith(fertileDisclaimerSeen: true));
  } catch (e, st) {
    if (kDebugMode) debugPrint('Fertile disclaimer failed: $e\n$st');
  } finally {
    inFlight.set(false);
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
