import 'dart:math' as math;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock.dart';
import '../../core/day.dart';
import '../../core/db/providers.dart';
import '../../core/model/enums.dart';
import '../../core/prediction/cycle_status.dart';
import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/date_format.dart';
import '../today/phase_chip.dart';
import '../today/status_text.dart';
import '../today/today_providers.dart';
import 'raccoon/raccoon_sprite.dart';
import 'scene/fun_scene.dart';
import 'scene/scene_rules.dart';
import 'week_strip.dart';

/// Dejanja zaslona Danes, skupna slogoma Classic in Fun.
class TodayActions {
  const TodayActions({
    required this.openLog,
    required this.openLogFor,
    required this.startOrEnd,
    required this.startOrEndLabel,
    required this.raccoon,
  });

  final VoidCallback openLog;
  final void Function(Day day) openLogFor;

  /// `null`, ko dejanje že teče.
  final VoidCallback? startOrEnd;
  final String startOrEndLabel;
  final RaccoonSpriteController raccoon;
}

/// Telo zaslona Danes v slogu Fun: scena s tednom in rakunčkom, pod njo
/// stanje in ista dejanja kot v Classic (spec §5.3).
class FunTodayBody extends ConsumerWidget {
  const FunTodayBody({super.key, required this.actions});

  final TodayActions actions;

  @override
  Widget build(BuildContext context, WidgetRef ref) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final localeCode = Localizations.localeOf(context).languageCode;
    final status = ref.watch(cycleStatusProvider).value;
    final settings = ref.watch(settingsProvider).value;
    if (status == null || settings == null) return const SizedBox.shrink();
    final today = ref.watch(todayProvider);
    final hour = ref.watch(clockProvider).now().hour;
    final logs = ref.watch(todayLogsProvider).value ?? const {};

    final text = describeStatus(status, l, localeCode);
    final since = daysSinceLastStartOf(status);
    final summary = logSummary(logs, l, localeCode);
    final ovulation =
        status is Upcoming && status.phase == CyclePhase.ovulationEstimate;
    final scene = raccoonSceneFor(status, logs);
    final season = seasonOf(today);
    final screenH = MediaQuery.sizeOf(context).height;
    final sceneH = math.min(420.0, math.max(300.0, 0.45 * screenH));

    return SingleChildScrollView(
      child: Column(
        crossAxisAlignment: CrossAxisAlignment.stretch,
        children: [
          _Scene(
            height: sceneH,
            scene: scene,
            season: season,
            sky: skyToneFor(hour),
            onOpenDay: actions.openLogFor,
            raccoon: _RaccoonSlot(
              scene: scene,
              season: season,
              controller: actions.raccoon,
            ),
          ),
          SafeArea(
            top: false,
            child: Padding(
              padding: const EdgeInsets.fromLTRB(24, 16, 24, 24),
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.center,
                children: [
                  Text(
                    '${formatLongDate(today, localeCode)} · '
                    '${greetingFor(hour, settings.name, l)}',
                    textAlign: TextAlign.center,
                    style: TextStyle(fontSize: 13, color: c.textSecondary),
                  ),
                  if (text.headline.isNotEmpty) ...[
                    const SizedBox(height: 10),
                    _FunHeadline(
                      status: status,
                      headline: text.headline,
                      accent: text.accentPart,
                    ),
                  ],
                  if (text.chip case final chip?) ...[
                    const SizedBox(height: 10),
                    PhaseChip(label: chip),
                  ],
                  if (settings.mode == LifeMode.perimenopause &&
                      since != null) ...[
                    const SizedBox(height: 6),
                    Text(
                      l.daysSinceLastPeriod(since),
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: c.textSecondary),
                    ),
                  ],
                  if (ovulation && settings.mode == LifeMode.conceiving) ...[
                    const SizedBox(height: 8),
                    Text(
                      l.fertileDisclaimer,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 12, color: c.textMuted),
                    ),
                  ],
                  const SizedBox(height: 20),
                  SizedBox(
                    width: double.infinity,
                    child: FilledButton(
                      style: FilledButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 16),
                      ),
                      onPressed: actions.openLog,
                      child: Text(l.logDay, textAlign: TextAlign.center),
                    ),
                  ),
                  const SizedBox(height: 12),
                  SizedBox(
                    width: double.infinity,
                    child: OutlinedButton(
                      style: OutlinedButton.styleFrom(
                        padding: const EdgeInsets.symmetric(vertical: 14),
                      ),
                      onPressed: actions.startOrEnd,
                      child: Text(
                        actions.startOrEndLabel,
                        textAlign: TextAlign.center,
                      ),
                    ),
                  ),
                  if (summary.isNotEmpty) ...[
                    const SizedBox(height: 16),
                    Text(
                      summary,
                      textAlign: TextAlign.center,
                      style: TextStyle(fontSize: 13, color: c.textSecondary),
                    ),
                  ],
                ],
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Scena z zaobljenim dnom: ozadje, rakunček spodaj na sredini, teden zgoraj.
class _Scene extends StatelessWidget {
  const _Scene({
    required this.height,
    required this.scene,
    required this.season,
    required this.sky,
    required this.onOpenDay,
    required this.raccoon,
  });

  /// Senca pod nogami je na y = 342 od 380 v načrtu slikarja (širina 300).
  static const _shadowFromBottom = 38.0;
  static const _designW = 300.0;

  /// Noge so ~7 px nad spodnjim robom sličice 145 px.
  static const _feetInset = 7.0;

  final double height;
  final RaccoonScene scene;
  final Season season;
  final SkyTone sky;
  final void Function(Day day) onOpenDay;
  final Widget raccoon;

  @override
  Widget build(BuildContext context) {
    final top = MediaQuery.paddingOf(context).top;
    return ClipRRect(
      borderRadius: const BorderRadius.vertical(bottom: Radius.circular(24)),
      child: SizedBox(
        height: height,
        child: LayoutBuilder(
          builder: (context, box) {
            final s = box.maxWidth / _designW;
            final bottom = math.max(0.0, _shadowFromBottom * s - _feetInset);
            return Stack(
              fit: StackFit.expand,
              children: [
                FunSceneBackground(scene: scene, season: season, sky: sky),
                Positioned(
                  left: 0,
                  right: 0,
                  bottom: bottom,
                  child: Center(child: raccoon),
                ),
                Positioned(
                  top: top + 12,
                  left: 12,
                  right: 12,
                  child: WeekStrip(onOpenDay: onOpenDay),
                ),
              ],
            );
          },
        ),
      ),
    );
  }
}

/// Mesto rakunčka v sceni. Naloga 7 ga zamenja z interaktivnim odrom.
class _RaccoonSlot extends StatelessWidget {
  const _RaccoonSlot({
    required this.scene,
    required this.season,
    required this.controller,
  });

  final RaccoonScene scene;
  final Season season;
  final RaccoonSpriteController controller;

  @override
  Widget build(BuildContext context) {
    return ExcludeSemantics(
      child: RaccoonSprite(
        loop: loopFor(scene),
        outfit: outfitFor(scene, season),
        controller: controller,
        width: 145,
      ),
    );
  }
}

/// Velik napis stanja. Poudarek je velik, ostanek napisa je podnapis. Med
/// menstruacijo (samo Fun) je poudarek »N. dan«, podnapis »menstruacije«.
class _FunHeadline extends StatelessWidget {
  const _FunHeadline({
    required this.status,
    required this.headline,
    required this.accent,
  });

  final CycleStatus status;
  final String headline;
  final String? accent;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    // Krog v Fun ni prikazan, zato dan cikla dodamo oznaki. Med menstruacijo
    // je dan cikla že v napisu (»N. dan menstruacije«).
    final day = cycleDayOf(status);
    final label = status is InPeriod || day == null
        ? headline
        : '$headline, ${l.cycleDayA11y(day)}';

    final (String? a, String rest) = switch (status) {
      InPeriod(:final dayOfPeriod) => (
        l.periodDayAccent(dayOfPeriod),
        l.periodDaySubtitle,
      ),
      _ when accent != null && headline.contains(accent!) => (
        accent,
        headline
            .replaceFirst(accent!, '')
            .replaceAll(RegExp(r'\s+'), ' ')
            .trim(),
      ),
      _ => (null, headline),
    };
    final Widget visual;
    if (a != null) {
      visual = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          Text(
            a,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 28,
              fontWeight: FontWeight.w800,
              color: c.accentText,
            ),
          ),
          if (rest.isNotEmpty)
            Text(
              rest,
              textAlign: TextAlign.center,
              style: TextStyle(fontSize: 14, color: c.textSecondary),
            ),
        ],
      );
    } else {
      visual = Text(
        headline,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 20,
          fontWeight: FontWeight.w700,
          color: c.text,
        ),
      );
    }
    return Semantics(
      container: true,
      label: label,
      child: ExcludeSemantics(child: visual),
    );
  }
}
