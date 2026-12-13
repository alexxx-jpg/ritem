import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/providers.dart';
import '../../core/db/settings_editor.dart';
import '../../core/model/user_settings.dart';
import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';
import '../lock/authenticator.dart';
import '../lock/current_pin_sheet.dart';
import '../lock/lock_controller.dart';
import '../lock/lock_flows.dart';
import '../lock/pin_setup_sheet.dart';
import '../lock/pin_store.dart';
import 'update_settings.dart';
import 'widgets/settings_tile.dart';

/// Nastavitve zaklepa: vklop/izklop, sprememba PIN-a in odklep z biometrijo.
///
/// Izklop in sprememba PIN-a zahtevata trenutni PIN. Vklop zaklepa aplikacije
/// ne zaklene takoj, ampak šele ob naslednjem prehodu v ozadje.
class LockSettingsScreen extends ConsumerStatefulWidget {
  const LockSettingsScreen({super.key});

  @override
  ConsumerState<LockSettingsScreen> createState() => _LockSettingsScreenState();
}

class _LockSettingsScreenState extends ConsumerState<LockSettingsScreen> {
  bool _bioAvailable = false;
  bool _busy = false;

  @override
  void initState() {
    super.initState();
    _loadBiometrics();
  }

  Future<void> _loadBiometrics() async {
    final available = await ref.read(authenticatorProvider).canUseBiometrics();
    if (mounted && available) setState(() => _bioAvailable = true);
  }

  Future<bool> _update(UserSettings Function(UserSettings s) change) =>
      updateSettings(context, ref.read(settingsEditorProvider), change);

  void _snackError() {
    if (!mounted) return;
    ScaffoldMessenger.of(context).showSnackBar(
      SnackBar(content: Text(AppLocalizations.of(context)!.errGeneric)),
    );
  }

  /// Izvede [action] enkrat naenkrat; nepričakovana napaka pokaže
  /// `errGeneric`.
  Future<void> _run(Future<void> Function() action) async {
    if (_busy) return;
    _busy = true;
    try {
      await action();
    } catch (e) {
      if (kDebugMode) debugPrint('Lock settings action failed: $e');
      _snackError();
    } finally {
      _busy = false;
    }
  }

  /// Potrdi s trenutnim PIN-om. Če PIN-a ni (npr. izgubljena shramba), ni
  /// česa potrditi.
  Future<bool> _confirmCurrentPin() async {
    if (!await ref.read(pinStoreProvider).hasPin()) return true;
    if (!mounted) return false;
    return showCurrentPinSheet(context, ref);
  }

  Future<void> _toggleLock(bool on) => _run(() async {
    if (on) {
      if (!await setUpLock(context, ref) || !mounted) return;
      final saved = await _update((s) => s.copyWith(lockEnabled: true));
      if (!saved) await clearPinQuietly(ref);
    } else {
      if (!await _confirmCurrentPin() || !mounted) return;
      final saved = await _update(
        (s) => s.copyWith(lockEnabled: false, biometricUnlock: false),
      );
      if (saved) await clearPinQuietly(ref);
    }
  });

  Future<void> _changePin() => _run(() async {
    if (!await _confirmCurrentPin() || !mounted) return;
    await showPinSetupSheet(context, ref);
  });

  Future<void> _toggleBiometrics(bool on) => _run(() async {
    if (on) {
      final l = AppLocalizations.of(context)!;
      final strings = authStrings(l, l.lockReason);
      final auth = ref.read(authenticatorProvider);
      final ok = await ref
          .read(lockControllerProvider.notifier)
          .runUnguarded(
            () => auth.authenticate(strings: strings, biometricOnly: true),
          );
      if (!ok || !mounted) return;
    }
    await _update((s) => s.copyWith(biometricUnlock: on));
  });

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final s = ref.watch(settingsProvider).value;

    final Widget body;
    if (s == null) {
      body = const SizedBox.shrink();
    } else {
      body = ListView(
        padding: const EdgeInsets.fromLTRB(16, 8, 16, 24),
        children: [
          SettingsSwitchTile(
            key: const Key('lock-enable'),
            title: l.lockEnable,
            value: s.lockEnabled,
            onChanged: _toggleLock,
          ),
          if (s.lockEnabled) ...[
            const SizedBox(height: 8),
            SettingsTile(
              key: const Key('lock-change'),
              title: l.lockChange,
              onTap: _changePin,
            ),
            if (_bioAvailable)
              SettingsSwitchTile(
                key: const Key('lock-bio'),
                title: l.lockBioToggle,
                value: s.biometricUnlock,
                onChanged: _toggleBiometrics,
              ),
          ],
          const SizedBox(height: 12),
          Padding(
            padding: const EdgeInsets.symmetric(horizontal: 4),
            child: Text(
              l.lockExplain,
              style: TextStyle(fontSize: 12, color: c.textSecondary),
            ),
          ),
        ],
      );
    }
    return Scaffold(
      appBar: AppBar(title: Text(l.settingsLock)),
      body: body,
    );
  }
}
