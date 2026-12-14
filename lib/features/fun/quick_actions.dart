import 'package:material_ui/material_ui.dart';

import '../../core/model/log_category.dart';
import '../../core/theme/colors.dart';
import '../../core/widgets/fitted_label.dart';
import '../../l10n/app_localizations.dart';
import 'fun_palette.dart';
import 'fun_today.dart';

/// Vrstica okroglih hitrih dejanj na zaslonu Danes v slogu Fun:
/// menstruacija, simptomi ter (če se beležita) spolnost in počutje.
class QuickActions extends StatelessWidget {
  const QuickActions({
    super.key,
    required this.actions,
    required this.categories,
  });

  final TodayActions actions;

  /// Kategorije, ki se beležijo; gumba za spolnost in počutje sta skrita,
  /// ko njune kategorije ni.
  final Set<LogCategory> categories;

  /// Nad tem povečanjem pisave so gumbi v mreži 2 × 2, da ima vsaka
  /// oznaka pol širine in ostane berljivo velika.
  static const gridAbove = 1.3;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final buttons = <Widget>[
      _QuickButton(
        id: 'period',
        label: actions.periodOpen ? l.quickPeriodEnd : l.quickPeriodStart,
        icon: Icons.water_drop,
        fill: FunPalette.coral,
        onTap: actions.startOrEnd,
      ),
      _QuickButton(
        id: 'symptoms',
        label: l.quickSymptoms,
        icon: Icons.add,
        fill: FunPalette.snow,
        onTap: () => actions.openLogAt(null),
      ),
      if (categories.contains(LogCategory.sex))
        _QuickButton(
          id: 'sex',
          label: l.quickSex,
          icon: Icons.favorite_border,
          fill: FunPalette.snow,
          onTap: () => actions.openLogAt(LogCategory.sex),
        ),
      if (categories.contains(LogCategory.mood))
        _QuickButton(
          id: 'mood',
          label: l.quickMood,
          icon: Icons.sentiment_satisfied_alt,
          fill: FunPalette.snow,
          onTap: () => actions.openLogAt(LogCategory.mood),
        ),
    ];
    Widget row(List<Widget> items) => Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [for (final b in items) Expanded(child: b)],
    );
    if (MediaQuery.textScalerOf(context).scale(1) <= gridAbove) {
      return row(buttons);
    }
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (var i = 0; i < buttons.length; i += 2)
          Padding(
            padding: EdgeInsets.only(top: i == 0 ? 0 : 12),
            child: row([
              buttons[i],
              if (i + 1 < buttons.length)
                buttons[i + 1]
              else
                const SizedBox.shrink(),
            ]),
          ),
      ],
    );
  }
}

/// En okrogel gumb: krog 58 px z ikono in oznaka pod njim. Bralnik prebere
/// vidno oznako.
class _QuickButton extends StatelessWidget {
  const _QuickButton({
    required this.id,
    required this.label,
    required this.icon,
    required this.fill,
    required this.onTap,
  });

  static const _circle = 58.0;

  final String id;
  final String label;
  final IconData icon;
  final Color fill;
  final VoidCallback? onTap;

  @override
  Widget build(BuildContext context) {
    final c = Theme.of(context).extension<RitemColors>()!;
    final enabled = onTap != null;
    final light = Theme.of(context).brightness == Brightness.light;
    return Semantics(
      key: Key('quick-$id'),
      container: true,
      button: true,
      enabled: enabled,
      label: label,
      child: InkWell(
        onTap: onTap,
        borderRadius: BorderRadius.circular(16),
        child: ExcludeSemantics(
          child: ConstrainedBox(
            constraints: const BoxConstraints(minHeight: 48, minWidth: 48),
            child: Padding(
              padding: const EdgeInsets.symmetric(vertical: 4, horizontal: 2),
              child: Opacity(
                opacity: enabled ? 1 : 0.5,
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    Container(
                      key: Key('quick-$id-circle'),
                      width: _circle,
                      height: _circle,
                      decoration: BoxDecoration(
                        color: fill,
                        shape: BoxShape.circle,
                        // Svetel krog je v svetli temi sicer skoraj neviden.
                        // V svetli temi je obroba textMuted (≥ 3:1).
                        border: fill == FunPalette.snow
                            ? Border.all(
                                color: light ? c.textMuted : c.border,
                                width: 1.5,
                              )
                            : null,
                      ),
                      child: Icon(icon, size: 28, color: FunPalette.tileInk),
                    ),
                    const SizedBox(height: 7),
                    FittedLabel(
                      label: label,
                      maxLines: 2,
                      style: TextStyle(fontSize: 12.5, color: c.text),
                    ),
                  ],
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }
}
