import 'package:material_ui/material_ui.dart';

import '../../core/model/log_category.dart';
import '../../core/theme/colors.dart';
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

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    return Row(
      crossAxisAlignment: CrossAxisAlignment.start,
      children: [
        Expanded(
          child: _QuickButton(
            id: 'period',
            label: actions.periodOpen ? l.quickPeriodEnd : l.quickPeriod,
            semanticLabel: actions.startOrEndLabel,
            icon: Icons.water_drop,
            fill: FunPalette.coral,
            onTap: actions.startOrEnd,
          ),
        ),
        Expanded(
          child: _QuickButton(
            id: 'symptoms',
            label: l.quickSymptoms,
            icon: Icons.add,
            fill: FunPalette.snow,
            onTap: () => actions.openLogAt(null),
          ),
        ),
        if (categories.contains(LogCategory.sex))
          Expanded(
            child: _QuickButton(
              id: 'sex',
              label: l.quickSex,
              icon: Icons.favorite_border,
              fill: FunPalette.snow,
              onTap: () => actions.openLogAt(LogCategory.sex),
            ),
          ),
        if (categories.contains(LogCategory.mood))
          Expanded(
            child: _QuickButton(
              id: 'mood',
              label: l.quickMood,
              icon: Icons.sentiment_satisfied_alt,
              fill: FunPalette.snow,
              onTap: () => actions.openLogAt(LogCategory.mood),
            ),
          ),
      ],
    );
  }
}

/// En okrogel gumb: krog 58 px z ikono in oznaka pod njim. Bralnik prebere
/// [semanticLabel] (privzeto vidno oznako).
class _QuickButton extends StatelessWidget {
  const _QuickButton({
    required this.id,
    required this.label,
    required this.icon,
    required this.fill,
    required this.onTap,
    this.semanticLabel,
  });

  static const _circle = 58.0;

  final String id;
  final String label;
  final String? semanticLabel;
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
      label: semanticLabel ?? label,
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
                    _FittedLabel(
                      label: label,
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

/// Oznaka v največ dveh vrsticah, ki se pri veliki pisavi pomanjša v širino
/// stolpca, namesto da bi bila odrezana ali prelomljena sredi besede.
class _FittedLabel extends StatelessWidget {
  const _FittedLabel({required this.label, required this.style});

  final String label;
  final TextStyle style;

  @override
  Widget build(BuildContext context) {
    final scaler = MediaQuery.textScalerOf(context);
    final direction = Directionality.of(context);
    final effective = DefaultTextStyle.of(context).style.merge(style);
    return LayoutBuilder(
      builder: (context, box) {
        // Besedilo se postavi vsaj v širino najdaljše besede, nato ga
        // FittedBox pomanjša v stolpec.
        var widest = 0.0;
        for (final word in label.split(' ')) {
          final painter = TextPainter(
            text: TextSpan(text: word, style: effective),
            textScaler: scaler,
            textDirection: direction,
            maxLines: 1,
          )..layout();
          if (painter.width > widest) widest = painter.width;
          painter.dispose();
        }
        final width = box.maxWidth > widest
            ? box.maxWidth
            : widest.ceilToDouble();
        return SizedBox(
          width: box.maxWidth,
          child: FittedBox(
            fit: BoxFit.scaleDown,
            child: SizedBox(
              width: width,
              child: Text(
                label,
                textAlign: TextAlign.center,
                maxLines: 2,
                style: style,
              ),
            ),
          ),
        );
      },
    );
  }
}
