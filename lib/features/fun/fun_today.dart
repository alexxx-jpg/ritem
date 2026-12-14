import 'dart:math' as math;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../core/clock.dart';
import '../../core/day.dart';
import '../../core/db/providers.dart';
import '../../core/model/enums.dart';
import '../../core/model/log_category.dart';
import '../../core/prediction/cycle_status.dart';
import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';
import '../../l10n/date_format.dart';
import '../tips/tip_cards.dart';
import '../today/phase_chip.dart';
import '../today/status_text.dart';
import '../today/today_providers.dart';
import 'quick_actions.dart';
import 'raccoon/raccoon_sprite.dart';
import 'raccoon/raccoon_stage.dart';
import 'scene/fun_scene.dart';
import 'scene/scene_rules.dart';
import 'week_strip.dart';

/// Dejanja zaslona Danes, skupna slogoma Classic in Fun.
class TodayActions {
  const TodayActions({
    required this.openLog,
    required this.openLogFor,
    required this.openLogAt,
    required this.startOrEnd,
    required this.startOrEndLabel,
    required this.periodOpen,
    required this.raccoon,
  });

  final VoidCallback openLog;
  final void Function(Day day) openLogFor;

  /// Odpre list za danes, pomaknjen na [focus] (`null`: brez pomika).
  final void Function(LogCategory? focus) openLogAt;

  /// `null`, ko dejanje že teče.
  final VoidCallback? startOrEnd;
  final String startOrEndLabel;

  /// Menstruacija teče danes: dejanje [startOrEnd] jo konča.
  final bool periodOpen;
  final RaccoonSpriteController raccoon;
}

/// Telo zaslona Danes v slogu Fun: scena s tednom in rakunčkom, pod njo
/// stanje, vrstica okroglih hitrih dejanj in kartice nasvetov.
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
    // Krog v Fun ni prikazan, zato je dan cikla vidna vrstica. Med
    // menstruacijo je že v napisu (»N. dan menstruacije«).
    final cycleDay = status is InPeriod ? null : cycleDayOf(status);

    // Pod vrstico stanja je v obeh temah temna scena.
    return AnnotatedRegion<SystemUiOverlayStyle>(
      value: SystemUiOverlayStyle.light,
      child: SingleChildScrollView(
        child: Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: [
            _Scene(
              height: sceneH,
              scene: scene,
              season: season,
              sky: skyToneFor(hour),
              onOpenDay: actions.openLogFor,
              raccoon: RaccoonStage(
                scene: scene,
                season: season,
                controller: actions.raccoon,
              ),
            ),
            SafeArea(
              top: false,
              child: Column(
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  Padding(
                    padding: const EdgeInsets.fromLTRB(24, 16, 24, 0),
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.center,
                      children: [
                        Text(
                          '${formatLongDate(today, localeCode)} · '
                          '${greetingFor(hour, settings.name, l)}',
                          textAlign: TextAlign.center,
                          style: TextStyle(
                            fontSize: 13,
                            color: c.textSecondary,
                          ),
                        ),
                        if (text.headline.isNotEmpty) ...[
                          const SizedBox(height: 10),
                          _FunHeadline(
                            status: status,
                            headline: text.headline,
                            accent: text.accentPart,
                          ),
                        ],
                        if (cycleDay != null) ...[
                          SizedBox(height: text.headline.isEmpty ? 10 : 4),
                          Text(
                            l.cycleDayA11y(cycleDay),
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 14,
                              color: c.textSecondary,
                            ),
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
                            style: TextStyle(
                              fontSize: 13,
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                        if (ovulation &&
                            settings.mode == LifeMode.conceiving) ...[
                          const SizedBox(height: 8),
                          Text(
                            l.fertileDisclaimer,
                            textAlign: TextAlign.center,
                            style: TextStyle(fontSize: 12, color: c.textMuted),
                          ),
                        ],
                        const SizedBox(height: 20),
                        QuickActions(
                          actions: actions,
                          categories: settings.categories,
                        ),
                        if (summary.isNotEmpty) ...[
                          const SizedBox(height: 16),
                          Text(
                            summary,
                            textAlign: TextAlign.center,
                            style: TextStyle(
                              fontSize: 13,
                              color: c.textSecondary,
                            ),
                          ),
                        ],
                      ],
                    ),
                  ),
                  // Seznam kartic sega do robov zaslona.
                  const TipCards(),
                  const SizedBox(height: 24),
                ],
              ),
            ),
          ],
        ),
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

/// Razdeli napis na poudarek in ostanek (spec §5.3, R12).
@visibleForTesting
({String? accent, String rest, bool accentFirst}) splitFunHeadline(
  String headline,
  String? accent,
) {
  if (accent == null || !headline.contains(accent)) {
    return (accent: null, rest: headline, accentFirst: true);
  }
  final rest = headline
      .replaceFirst(accent, '')
      .replaceAll(RegExp(r'\s+'), ' ')
      .trim();
  // »Menstruacija čez 6 dni«: ostanek se bere nad velikim »6 dni«.
  final suffix = headline.endsWith(accent) && rest.isNotEmpty;
  return (accent: accent, rest: rest, accentFirst: !suffix);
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

    final (:accent, :rest, :accentFirst) = switch (status) {
      InPeriod(:final dayOfPeriod) => (
        accent: l.periodDayAccent(dayOfPeriod),
        rest: l.periodDaySubtitle,
        accentFirst: true,
      ),
      _ => splitFunHeadline(headline, this.accent),
    };
    final Widget visual;
    if (accent != null) {
      final big = Text(
        accent,
        textAlign: TextAlign.center,
        style: TextStyle(
          fontSize: 28,
          fontWeight: FontWeight.w800,
          color: c.accentText,
        ),
      );
      final small = Text(
        rest,
        textAlign: TextAlign.center,
        style: TextStyle(fontSize: 14, color: c.textSecondary),
      );
      visual = Column(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (!accentFirst && rest.isNotEmpty) small,
          big,
          if (accentFirst && rest.isNotEmpty) small,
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
      label: headline,
      child: ExcludeSemantics(child: visual),
    );
  }
}
