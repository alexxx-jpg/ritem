import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';
import 'authenticator.dart';
import 'pin_setup_sheet.dart';
import 'pin_store.dart';

/// Tok vklopa zaklepa (nastavitve in čarovnik): brez kode za odklep telefona
/// pokaže pojasnilo in vrne `false`; sicer odpre [showPinSetupSheet] in vrne,
/// ali je bil PIN nastavljen.
///
/// Koda telefona je pogoj, ker se pozabljen PIN ponastavi z njo.
Future<bool> setUpLock(BuildContext context, WidgetRef ref) async {
  final secure = await ref.read(authenticatorProvider).isDeviceSecure();
  if (!context.mounted) return false;
  if (!secure) {
    await _showDeviceLockNeeded(context);
    return false;
  }
  return showPinSetupSheet(context, ref);
}

/// Pobriše PIN; napaka shrambe se samo zabeleži (v razhroščevanju), ker je
/// zaklep že izklopljen in shranjen PIN brez njega nima učinka.
Future<void> clearPinQuietly(WidgetRef ref) async {
  try {
    await ref.read(pinStoreProvider).clear();
  } catch (e) {
    if (kDebugMode) debugPrint('Clearing PIN failed: ${e.runtimeType}');
  }
}

Future<void> _showDeviceLockNeeded(BuildContext context) =>
    showModalBottomSheet<void>(
      context: context,
      isScrollControlled: true,
      useSafeArea: true,
      builder: (context) {
        final l = AppLocalizations.of(context)!;
        final c = Theme.of(context).extension<RitemColors>()!;
        return SingleChildScrollView(
          padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              Icon(Icons.lock_outline, size: 32, color: c.accent),
              const SizedBox(height: 16),
              Text(
                l.lockNeedsDeviceLock,
                textAlign: TextAlign.center,
                style: TextStyle(fontSize: 15, color: c.text),
              ),
              const SizedBox(height: 16),
              TextButton(
                key: const Key('lock-needs-device-ok'),
                onPressed: () => Navigator.of(context).pop(),
                child: Text(l.understood),
              ),
            ],
          ),
        );
      },
    );
