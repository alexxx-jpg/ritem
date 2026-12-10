import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';
import 'pin_keypad.dart';
import 'pin_store.dart';

/// List za nastavitev novega PIN-a v dveh korakih (izbira, ponovitev).
///
/// Ob uspehu shrani PIN v [PinStore] in vrne `true`. Z [mustSet] lista ni
/// mogoče zapreti brez nastavitve. Številčnica uporablja ključe
/// `pin-setup-<števka>`, `pin-setup-back`, `pin-setup-ok`.
Future<bool> showPinSetupSheet(
  BuildContext context,
  WidgetRef ref, {
  bool mustSet = false,
}) async {
  final store = ref.read(pinStoreProvider);
  final result = await showModalBottomSheet<bool>(
    context: context,
    isScrollControlled: true,
    useSafeArea: true,
    isDismissible: !mustSet,
    enableDrag: !mustSet,
    builder: (_) => PopScope(
      canPop: !mustSet,
      child: _PinSetupSheet(store: store, mustSet: mustSet),
    ),
  );
  return result ?? false;
}

class _PinSetupSheet extends StatefulWidget {
  const _PinSetupSheet({required this.store, required this.mustSet});

  final PinStore store;
  final bool mustSet;

  @override
  State<_PinSetupSheet> createState() => _PinSetupSheetState();
}

class _PinSetupSheetState extends State<_PinSetupSheet> {
  String _digits = '';
  String? _first;
  bool _mismatch = false;
  bool _failed = false;
  bool _busy = false;

  void _digit(String d) {
    if (_digits.length >= kPinMaxLength) return;
    setState(() {
      _digits += d;
      _mismatch = false;
      _failed = false;
    });
  }

  void _backspace() {
    if (_digits.isEmpty) return;
    setState(() => _digits = _digits.substring(0, _digits.length - 1));
  }

  Future<void> _submit() async {
    if (_busy || _digits.length < kPinMinLength) return;
    final first = _first;
    if (first == null) {
      setState(() {
        _first = _digits;
        _digits = '';
      });
      return;
    }
    final second = _digits;
    if (second != first) {
      setState(() {
        _first = null;
        _digits = '';
        _mismatch = true;
      });
      return;
    }
    setState(() {
      _busy = true;
      _digits = '';
    });
    try {
      await widget.store.setPin(second);
    } catch (_) {
      if (!mounted) return;
      setState(() {
        _busy = false;
        _first = null;
        _failed = true;
      });
      return;
    }
    if (mounted) Navigator.of(context).pop(true);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final message = _failed
        ? l.errGeneric
        : _mismatch
        ? l.pinMismatch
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
                _first == null ? l.pinChoose : l.pinRepeat,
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
                keyPrefix: 'pin-setup',
                length: _digits.length,
                enabled: !_busy,
                onDigit: _digit,
                onBackspace: _backspace,
                onSubmit: _submit,
              ),
              if (!widget.mustSet)
                TextButton(
                  key: const Key('pin-setup-cancel'),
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
