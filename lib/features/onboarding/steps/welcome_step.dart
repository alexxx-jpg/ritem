import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:material_ui/material_ui.dart';

import '../../../core/day.dart';
import '../../../core/clock.dart';
import '../../../core/model/enums.dart';
import '../../../core/theme/colors.dart';
import '../../../l10n/app_localizations.dart';
import '../../fun/raccoon/raccoon_motion.dart';
import '../../fun/raccoon/raccoon_sprite.dart';
import '../../fun/scene/scene_rules.dart';
import '../onboarding_controller.dart';

/// Korak 1: dobrodošlica in izbira sloga (Classic ali Fun).
class WelcomeStep extends ConsumerStatefulWidget {
  const WelcomeStep({super.key});

  @override
  ConsumerState<WelcomeStep> createState() => _WelcomeStepState();
}

class _WelcomeStepState extends ConsumerState<WelcomeStep> {
  final _raccoon = RaccoonSpriteController();

  @override
  void dispose() {
    _raccoon.dispose();
    super.dispose();
  }

  void _choose(VisualStyle s) {
    ref.read(onboardingControllerProvider.notifier).setStyle(s);
    if (s == VisualStyle.fun) _raccoon.play(RaccoonMotion.wave);
  }

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final style = ref.watch(
      onboardingControllerProvider.select((d) => d.style),
    );
    final Day today = ref.watch(todayProvider);
    return Column(
      crossAxisAlignment: CrossAxisAlignment.stretch,
      children: [
        const SizedBox(height: 32),
        Icon(Icons.nightlight_outlined, size: 48, color: c.accent),
        const SizedBox(height: 20),
        Semantics(
          header: true,
          child: Text(
            l.obWelcomeTitle,
            textAlign: TextAlign.center,
            style: TextStyle(
              fontSize: 22,
              fontWeight: FontWeight.w600,
              color: c.text,
            ),
          ),
        ),
        const SizedBox(height: 12),
        Text(
          l.obWelcomeBody,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 16, color: c.textSecondary),
        ),
        const SizedBox(height: 28),
        Text(
          l.obStyleHint,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 14, color: c.textSecondary),
        ),
        const SizedBox(height: 12),
        _StyleCard(
          key: const Key('style-classic'),
          selected: style == VisualStyle.classic,
          title: l.obStyleClassicTitle,
          body: l.obStyleClassicBody,
          leading: Icon(Icons.nightlight_outlined, size: 40, color: c.accent),
          onTap: () => _choose(VisualStyle.classic),
        ),
        const SizedBox(height: 12),
        _StyleCard(
          key: const Key('style-fun'),
          selected: style == VisualStyle.fun,
          title: l.obStyleFunTitle,
          body: l.obStyleFunBody,
          leading: RaccoonSprite(
            loop: RaccoonMotion.idle,
            width: 72,
            outfit: outfitFor(RaccoonScene.outdoor, seasonOf(today)),
            controller: _raccoon,
          ),
          onTap: () => _choose(VisualStyle.fun),
        ),
        const SizedBox(height: 24),
        Text(
          l.obDataOnDevice,
          textAlign: TextAlign.center,
          style: TextStyle(fontSize: 13, color: c.textSecondary),
        ),
      ],
    );
  }
}

/// Izgled in dotikalno območje kot `OptionRow`, z ikono ali rakunčkom.
class _StyleCard extends StatelessWidget {
  const _StyleCard({
    super.key,
    required this.selected,
    required this.title,
    required this.body,
    required this.leading,
    required this.onTap,
  });

  final bool selected;
  final String title;
  final String body;
  final Widget leading;
  final VoidCallback onTap;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    final radius = BorderRadius.circular(14);
    return Semantics(
      selected: selected,
      inMutuallyExclusiveGroup: true,
      button: true,
      label: '$title. $body',
      excludeSemantics: true,
      onTap: onTap,
      child: Material(
        color: selected ? c.selectedRow : Colors.transparent,
        shape: RoundedRectangleBorder(
          borderRadius: radius,
          side: BorderSide(
            color: selected ? c.accent : c.border,
            width: selected ? 1.5 : 1,
          ),
        ),
        child: InkWell(
          borderRadius: radius,
          onTap: onTap,
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 52),
            child: Padding(
              padding: const EdgeInsets.symmetric(horizontal: 16, vertical: 12),
              child: Row(
                children: [
                  SizedBox(width: 72, child: Center(child: leading)),
                  const SizedBox(width: 16),
                  Expanded(
                    child: Column(
                      crossAxisAlignment: CrossAxisAlignment.start,
                      children: [
                        Text(
                          title,
                          style: TextStyle(
                            fontSize: 16,
                            fontWeight: FontWeight.w600,
                            color: c.text,
                          ),
                        ),
                        const SizedBox(height: 2),
                        Text(
                          body,
                          style: TextStyle(
                            fontSize: 13,
                            color: c.textSecondary,
                          ),
                        ),
                      ],
                    ),
                  ),
                  if (selected)
                    Icon(Icons.check, size: 20, color: c.accentText),
                ],
              ),
            ),
          ),
        ),
      ),
    );
  }
}
