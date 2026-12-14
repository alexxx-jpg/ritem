import 'dart:async';

import 'package:flutter/foundation.dart' show kDebugMode;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/db/period_repository.dart';
import '../../core/clock.dart';
import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/labels.dart';
import '../../core/model/enums.dart';
import '../fun/raccoon/raccoon_motion.dart';
import '../fun/raccoon/raccoon_sprite.dart';
import '../fun/scene/scene_rules.dart';
import 'onboarding_controller.dart';
import 'steps/categories_step.dart';
import 'steps/cycle_step.dart';
import 'steps/last_period_step.dart';
import 'steps/mode_step.dart';
import 'steps/name_step.dart';
import 'steps/reminders_step.dart';
import 'steps/welcome_step.dart';
import 'widgets/progress_segments.dart';

const int _stepCount = 7;
const int _lastPeriodStep = 3;
const int _cycleStep = 4;

/// Čarovnik ob prvem odprtju (7 korakov). Po [OnboardingController.finish]
/// usmerjevalnik sam preusmeri na `/today`.
class OnboardingScreen extends ConsumerStatefulWidget {
  const OnboardingScreen({super.key});

  @override
  ConsumerState<OnboardingScreen> createState() => _OnboardingScreenState();
}

class _OnboardingScreenState extends ConsumerState<OnboardingScreen> {
  int _step = 0;
  bool _busy = false;
  bool _hopping = false;
  final _hop = RaccoonSpriteController();
  Timer? _hopTimer;
  Completer<void>? _hopDone;
  VoidCallback? _hopListener;

  @override
  void dispose() {
    _cancelHopWait();
    _endHopWait();
    _hop.dispose();
    super.dispose();
  }

  bool get _skipsCycle => ref.read(onboardingControllerProvider).skipsCycleStep;

  Future<void> _next() async {
    FocusScope.of(context).unfocus();
    if (_step == _stepCount - 1) {
      final fun =
          ref.read(onboardingControllerProvider).style == VisualStyle.fun;
      if (fun) {
        if (MediaQuery.disableAnimationsOf(context)) {
          _hop.play(RaccoonMotion.hop); // brez gibanja: konča takoj
        } else {
          await _playHop();
          if (!mounted) return;
        }
      }
      await _finish();
      return;
    }
    setState(() {
      _step = _step == _lastPeriodStep && _skipsCycle
          ? _cycleStep + 1
          : _step + 1;
    });
  }

  void _back() {
    if (_step == 0) return;
    FocusScope.of(context).unfocus();
    setState(() {
      _step = _step == _cycleStep + 1 && _skipsCycle
          ? _lastPeriodStep
          : _step - 1;
    });
  }

  /// Najdaljše čakanje na poskok: 18 sličic pri 15 fps je 1,2 s.
  static const _hopCap = Duration(milliseconds: 1300);

  /// Pusti rakunčku poskočiti, preden se čarovnik zapre (največ [_hopCap]).
  Future<void> _playHop() async {
    setState(() => _hopping = true);
    final done = _hopDone = Completer<void>();
    _hopListener = () {
      if (_hop.playing == null) _endHopWait();
    };
    _hop.addListener(_hopListener!);
    _hopTimer = Timer(_hopCap, _endHopWait);
    _hop.play(RaccoonMotion.hop);
    await done.future;
    _cancelHopWait();
    if (mounted) setState(() => _hopping = false);
  }

  void _endHopWait() {
    final d = _hopDone;
    if (d != null && !d.isCompleted) d.complete();
  }

  void _cancelHopWait() {
    _hopTimer?.cancel();
    _hopTimer = null;
    final l = _hopListener;
    if (l != null) _hop.removeListener(l);
    _hopListener = null;
  }

  Future<void> _finish() async {
    if (_busy) return;
    setState(() => _busy = true);
    try {
      await ref.read(onboardingControllerProvider.notifier).finish();
    } on PeriodError catch (e) {
      _snack((l) => periodErrorMessage(l, e));
    } catch (e, st) {
      if (kDebugMode) debugPrint('Onboarding finish failed: $e\n$st');
      _snack((l) => l.errGeneric);
    } finally {
      if (mounted) setState(() => _busy = false);
    }
  }

  void _snack(String Function(AppLocalizations l) message) {
    if (!mounted) return;
    final l = AppLocalizations.of(context)!;
    ScaffoldMessenger.of(context)
        .showSnackBar(SnackBar(content: Text(message(l))));
  }

  Widget _lastStep() {
    final today = ref.watch(todayProvider);
    final fun =
        ref.watch(onboardingControllerProvider.select((d) => d.style)) ==
        VisualStyle.fun;
    return Column(
      children: [
        const RemindersStep(),
        if (fun) ...[
          const SizedBox(height: 24),
          RaccoonSprite(
            loop: RaccoonMotion.idle,
            width: 96,
            outfit: outfitFor(RaccoonScene.outdoor, seasonOf(today)),
            controller: _hop,
            // Poskok se dekodira že ob odprtju koraka.
            preload: RaccoonMotion.hop,
          ),
        ],
      ],
    );
  }

  Widget _stepWidget() => switch (_step) {
    0 => const WelcomeStep(),
    1 => const NameStep(),
    2 => const ModeStep(),
    3 => const LastPeriodStep(),
    4 => const CycleStep(),
    5 => const CategoriesStep(),
    _ => _lastStep(),
  };

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    // Osnutek mora živeti, dokler je čarovnik odprt.
    ref.watch(onboardingControllerProvider.select((_) => null));
    final styleChosen =
        ref.watch(onboardingControllerProvider.select((d) => d.style)) != null;

    final isFirst = _step == 0;
    final isLast = _step == _stepCount - 1;
    final primaryLabel = isFirst
        ? l.obStart
        : isLast
        ? l.obDone
        : l.obNext;

    return PopScope(
      canPop: isFirst,
      onPopInvokedWithResult: (didPop, _) {
        if (!didPop) _back();
      },
      child: Scaffold(
        body: SafeArea(
          child: Column(
            children: [
              Padding(
                padding: const EdgeInsets.fromLTRB(8, 8, 8, 0),
                child: SizedBox(
                  height: 48,
                  child: Row(
                    children: [
                      SizedBox(
                        width: 48,
                        child: isFirst
                            ? null
                            : BackButton(onPressed: _back, color: c.text),
                      ),
                      Expanded(
                        child: ProgressSegments(
                          count: _stepCount,
                          current: _step,
                        ),
                      ),
                      const SizedBox(width: 48),
                    ],
                  ),
                ),
              ),
              Expanded(
                child: AnimatedSwitcher(
                  duration: const Duration(milliseconds: 200),
                  layoutBuilder: (current, previous) => Stack(
                    fit: StackFit.expand,
                    children: [...previous, ?current],
                  ),
                  child: SingleChildScrollView(
                    key: ValueKey(_step),
                    padding: const EdgeInsets.fromLTRB(24, 24, 24, 24),
                    child: _stepWidget(),
                  ),
                ),
              ),
              Padding(
                padding: const EdgeInsets.fromLTRB(24, 8, 24, 16),
                child: Column(
                  crossAxisAlignment: CrossAxisAlignment.stretch,
                  children: [
                    FilledButton(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                        textStyle: const TextStyle(
                          fontFamily: 'Manrope',
                          fontSize: 16,
                          fontWeight: FontWeight.w600,
                        ),
                      ),
                      onPressed: _busy || _hopping || (isFirst && !styleChosen)
                          ? null
                          : _next,
                      child: Text(primaryLabel),
                    ),
                    if (!isFirst) ...[
                      const SizedBox(height: 4),
                      TextButton(
                        style: TextButton.styleFrom(
                          foregroundColor: c.textSecondary,
                          padding: const EdgeInsets.symmetric(vertical: 12),
                        ),
                        onPressed: _busy || _hopping ? null : _next,
                        child: Text(l.obSkip),
                      ),
                    ],
                  ],
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
