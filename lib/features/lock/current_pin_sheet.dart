import 'package:flutter/foundation.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';
import 'pin_keypad.dart';
import 'pin_store.dart';

/// List »Vpiši trenutni PIN« za potrditev izklopa zaklepa ali spremembe
/// PIN-a. Vrne `true` po pravilnem PIN-u, `false` ob preklicu.
///
/// Ob napačnem PIN-u list ostane odprt. Ni poti s kodo naprave: pozabljen PIN
/// se ponastavi na zaklepnem zaslonu. Številčnica uporablja ključe
/// `pin-current-<števka>`, `pin-current-back`, `pin-current-ok`,
/// `pin-current-cancel`.
Future<bool> showCurrentPinSheet(BuildContext context, WidgetRef ref) async {
  final store = ref.read(pinStoreProvider);
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    builder: (_) => _CurrentPinSheet(store: store),
  );
  return result ?? false;
}

class _CurrentPinSheet extends StatefulWidget {
  const _CurrentPinSheet({required this.store});

  final PinStore store;

  @override
  State<_CurrentPinSheet> createState() => _CurrentPinSheetState();
}

class _CurrentPinSheetState extends State<_CurrentPinSheet> {
  String _digits = '';
  bool _wrong = false;
  bool _failed = false;
  bool _busy = false;

  void _digit(String d) {
    if (_digits.length >= kPinMaxLength) return;
    setState(() {
      _digits += d;
      _wrong = false;
      _failed = false;
    });
  }

  void _backspace() {
    if (_digits.isEmpty) return;
    setState(() => _digits = _digits.substring(0, _digits.length - 1));
  }

  Future<void> _submit() async {
    if (_busy || _digits.length < kPinMinLength) return;
    final pin = _digits;
    setState(() {
      _busy = true;
      _digits = '';
    });
    bool ok;
    try {
      ok = await widget.store.verify(pin);
    } catch (e) {
      if (kDebugMode) debugPrint('PIN check failed: ${e.runtimeType}');
      if (!mounted) return;
      setState(() {
        _busy = false;
        _failed = true;
      });
      return;
    }
    if (!mounted) return;
    if (ok) {
      Navigator.of(context).pop(true);
      return;
    }
    setState(() {
      _busy = false;
      _wrong = true;
    });
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final message = _failed
        ? l.errGeneric
        : _wrong
        ? l.lockWrongPin
        : '';
    return SingleChildScrollView(
      padding: const EdgeInsets.fromLTRB(24, 24, 24, 16),
      child: Center(
        child: ConstrainedBox(
          constraints: const BoxConstraints(maxWidth: 360),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: [
              Text(
                l.lockEnterCurrent,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleLarge
                    ?.copyWith(color: c.text),
              ),
              const SizedBox(height: 20),
              PinDots(length: _digits.length),
              const SizedBox(height: 12),
              Semantics(
                liveRegion: true,
                child: Text(
                  message,
                  textAlign: TextAlign.center,
                  style: TextStyle(color: c.accentText),
                ),
              ),
              const SizedBox(height: 12),
              PinKeypad(
                keyPrefix: 'pin-current',
                length: _digits.length,
                enabled: !_busy,
                onDigit: _digit,
                onBackspace: _backspace,
                onSubmit: _submit,
              ),
              TextButton(
                key: const Key('pin-current-cancel'),
                onPressed: _busy
                    ? null
                    : () => Navigator.of(context).pop(false),
                child: Text(l.cancel),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
