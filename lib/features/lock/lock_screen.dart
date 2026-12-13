import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock.dart';
import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';
import 'authenticator.dart';
import 'lock_controller.dart';
import 'pin_keypad.dart';
import 'pin_setup_sheet.dart';

/// Neprozoren zaklepni zaslon z lastno številčnico.
///
/// Vnesene števke ostanejo samo v stanju tega gradnika. Če je odklep z
/// biometrijo vklopljen in na voljo, se ponudi samodejno enkrat na zaklep
/// (po prvi sličici, ko je aplikacija v ospredju).
class LockScreen extends ConsumerStatefulWidget {
  const LockScreen({super.key});

  @override
  ConsumerState<LockScreen> createState() => _LockScreenState();
}

class _LockScreenState extends ConsumerState<LockScreen> {
  String _digits = '';
  bool _wrong = false;
  bool _error = false;
  bool _busy = false;
  bool _bio = false;
  bool _prompted = false;
  Timer? _lockoutTimer;
  AppLifecycleListener? _resumeListener;

  LockController get _controller => ref.read(lockControllerProvider.notifier);

  @override
  void initState() {
    super.initState();
    _initBiometrics();
  }

  @override
  void dispose() {
    _lockoutTimer?.cancel();
    _resumeListener?.dispose();
    super.dispose();
  }

  Future<void> _initBiometrics() async {
    final available = await _controller.biometricsAvailable();
    if (!mounted || !available) return;
    setState(() => _bio = true);
    WidgetsBinding.instance.addPostFrameCallback((_) => _autoPrompt());
  }

  void _autoPrompt() {
    if (!mounted || _prompted) return;
    final s = WidgetsBinding.instance.lifecycleState;
    if (s != null && s != AppLifecycleState.resumed) {
      _resumeListener ??= AppLifecycleListener(onResume: _autoPrompt);
      return;
    }
    _prompted = true;
    _biometric();
  }

  /// Izvede [action] z zasedenim zaslonom; `_busy` se vedno ponastavi,
  /// nepričakovana napaka pokaže splošno sporočilo.
  Future<void> _guarded(Future<void> Function() action) async {
    if (_busy) return;
    setState(() {
      _busy = true;
      _error = false;
    });
    try {
      await action();
    } catch (_) {
      if (mounted) setState(() => _error = true);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  Future<void> _biometric() {
    final l = AppLocalizations.of(context)!;
    final strings = authStrings(l, l.lockReason);
    return _guarded(() => _controller.unlockWithBiometrics(strings));
  }

  void _digit(String d) {
    if (_digits.length >= kPinMaxLength) return;
    setState(() {
      _digits += d;
      _wrong = false;
      _error = false;
    });
  }

  void _backspace() {
    if (_digits.isEmpty) return;
    setState(() => _digits = _digits.substring(0, _digits.length - 1));
  }

  Future<void> _submit() async {
    if (_busy || _digits.length < kPinMinLength) return;
    final pin = _digits;
    setState(() => _digits = '');
    await _guarded(() async {
      final ok = await _controller.unlockWithPin(pin);
      if (!mounted) return;
      setState(() => _wrong = !ok);
      if (!ok) _armLockoutTimer();
    });
  }

  /// Ob koncu zapore osveži besedilo.
  void _armLockoutTimer() {
    final until = ref.read(lockControllerProvider).lockedOutUntil;
    if (until == null) return;
    final left = until.difference(ref.read(clockProvider).now());
    if (left <= Duration.zero) return;
    _lockoutTimer?.cancel();
    _lockoutTimer = Timer(left, () {
      if (mounted) setState(() {});
    });
  }

  Future<void> _forgot() async {
    final l = AppLocalizations.of(context)!;
    final strings = authStrings(l, l.lockResetReason);
    final controller = _controller;
    var verified = false;
    await _guarded(() async {
      verified = await controller.verifyDeviceForReset(strings);
    });
    if (!verified || !mounted) return;
    final set = await showPinSetupSheet(context, ref, mustSet: true);
    if (set) controller.completeReset();
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final lock = ref.watch(lockControllerProvider);
    final now = ref.read(clockProvider).now();
    final until = lock.lockedOutUntil;
    final String? message;
    if (until != null && now.isBefore(until)) {
      final ms = until.difference(now).inMilliseconds;
      message = l.lockTooMany((ms + 999) ~/ 1000);
    } else if (_error) {
      message = l.errGeneric;
    } else if (_wrong) {
      message = l.lockWrongPin;
    } else {
      message = null;
    }

    return Material(
      color: c.background,
      child: SafeArea(
        child: LayoutBuilder(
          builder: (context, constraints) => SingleChildScrollView(
            child: ConstrainedBox(
              constraints: BoxConstraints(minHeight: constraints.maxHeight),
              child: Center(
                child: ConstrainedBox(
                  constraints: const BoxConstraints(maxWidth: 360),
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      horizontal: 24,
                      vertical: 16,
                    ),
                    child: Column(
                      mainAxisSize: MainAxisSize.min,
                      children: [
                        Icon(
                          Icons.nightlight_outlined,
                          size: 40,
                          color: c.accent,
                        ),
                        const SizedBox(height: 16),
                        Text(
                          l.lockEnterPin,
                          textAlign: TextAlign.center,
                          style: Theme.of(context).textTheme.headlineSmall
                              ?.copyWith(color: c.text),
                        ),
                        const SizedBox(height: 20),
                        PinDots(length: _digits.length),
                        const SizedBox(height: 12),
                        Semantics(
                          liveRegion: true,
                          child: Text(
                            message ?? '',
                            textAlign: TextAlign.center,
                            style: TextStyle(color: c.accentText),
                          ),
                        ),
                        const SizedBox(height: 12),
                        PinKeypad(
                          length: _digits.length,
                          enabled: !_busy,
                          onDigit: _digit,
                          onBackspace: _backspace,
                          onSubmit: _submit,
                        ),
                        const SizedBox(height: 8),
                        if (_bio)
                          IconButton(
                            key: const Key('pin-bio'),
                            tooltip: l.lockBiometric,
                            iconSize: 32,
                            color: c.accentText,
                            onPressed: _busy ? null : _biometric,
                            icon: const Icon(Icons.fingerprint),
                          ),
                        TextButton(
                          key: const Key('pin-forgot'),
                          onPressed: _busy ? null : _forgot,
                          child: Text(
                            l.lockForgot,
                            textAlign: TextAlign.center,
                          ),
                        ),
                      ],
                    ),
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
