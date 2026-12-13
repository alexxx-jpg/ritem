import 'package:material_ui/material_ui.dart';

import '../../core/theme/colors.dart';
import '../../l10n/app_localizations.dart';

/// Najmanjša in največja dolžina PIN-a.
const kPinMinLength = 4;
const kPinMaxLength = 8;

/// Pike za vnesene števke: vsaj [kPinMinLength] mest, polne za vnesene.
/// Bralniku zaslona sporočijo število vnesenih števk (ne števk samih).
class PinDots extends StatelessWidget {
  const PinDots({super.key, required this.length});

  final int length;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final slots = length < kPinMinLength ? kPinMinLength : length;
    return Semantics(
      container: true,
      label: l.pinDigitsEntered(length),
      excludeSemantics: true,
      child: Wrap(
        alignment: WrapAlignment.center,
        spacing: 12,
        runSpacing: 8,
        children: [
          for (var i = 0; i < slots; i++)
            Container(
              width: 14,
              height: 14,
              decoration: BoxDecoration(
                shape: BoxShape.circle,
                color: i < length ? c.accent : Colors.transparent,
                border: Border.all(color: c.textSecondary, width: 1.5),
              ),
            ),
        ],
      ),
    );
  }
}

/// Lastna številčnica 0–9 z brisanjem in potrditvijo.
///
/// Ključi: `<keyPrefix>-0` … `<keyPrefix>-9`, `<keyPrefix>-back`,
/// `<keyPrefix>-ok`. Potrditev je omogočena, ko je vnesenih vsaj
/// [kPinMinLength] števk.
class PinKeypad extends StatelessWidget {
  const PinKeypad({
    super.key,
    required this.length,
    required this.onDigit,
    required this.onBackspace,
    required this.onSubmit,
    this.keyPrefix = 'pin',
    this.enabled = true,
  });

  final int length;
  final ValueChanged<String> onDigit;
  final VoidCallback onBackspace;
  final VoidCallback onSubmit;
  final String keyPrefix;
  final bool enabled;

  @override
  Widget build(BuildContext context) {
    final l = AppLocalizations.of(context)!;
    final c = Theme.of(context).extension<RitemColors>()!;
    final digitStyle = Theme.of(context).textTheme.headlineSmall
        ?.copyWith(color: c.text);

    Widget key(
      String id,
      String label,
      Widget child,
      VoidCallback? onTap, {
      Color? background,
    }) => Expanded(
      child: Padding(
        padding: const EdgeInsets.all(6),
        child: Semantics(
          button: true,
          enabled: onTap != null,
          label: label,
          onTap: onTap,
          excludeSemantics: true,
          child: Material(
            color: background ?? c.surface,
            shape: const StadiumBorder(),
            clipBehavior: Clip.antiAlias,
            child: InkWell(
              key: Key('$keyPrefix-$id'),
              onTap: onTap,
              child: SizedBox(
                height: 60,
                child: Center(
                  child: FittedBox(fit: BoxFit.scaleDown, child: child),
                ),
              ),
            ),
          ),
        ),
      ),
    );

    Widget digit(String d) => key(
      d,
      d,
      Text(d, style: digitStyle),
      enabled && length < kPinMaxLength ? () => onDigit(d) : null,
    );

    final canSubmit = enabled && length >= kPinMinLength;
    return Column(
      mainAxisSize: MainAxisSize.min,
      children: [
        for (final row in const [
          ['1', '2', '3'],
          ['4', '5', '6'],
          ['7', '8', '9'],
        ])
          Row(children: [for (final d in row) digit(d)]),
        Row(
          children: [
            key(
              'back',
              l.pinDelete,
              Icon(Icons.backspace_outlined, color: c.text),
              enabled && length > 0 ? onBackspace : null,
              background: Colors.transparent,
            ),
            digit('0'),
            key(
              'ok',
              l.pinConfirm,
              Icon(Icons.check, color: canSubmit ? c.onAccent : c.textMuted),
              canSubmit ? onSubmit : null,
              background: canSubmit ? c.accent : Colors.transparent,
            ),
          ],
        ),
      ],
    );
  }
}
