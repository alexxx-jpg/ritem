import 'dart:math';

import '../../../l10n/app_localizations.dart';

/// Odzivi rakunčka, ki imajo svoj nabor stavkov (spec §5.3).
enum RaccoonReaction {
  head,
  nose,
  belly,
  tail,
  snowball,
  logged,
  cozyTap,
  cozyLogged,
}

/// Stavki za odziv [r]. Brez kape in šala ([outfit] `false`) glava ne omenja
/// kape.
List<String> raccoonLines(
  AppLocalizations l,
  RaccoonReaction r, {
  bool outfit = true,
}) => switch (r) {
  RaccoonReaction.head =>
    outfit
        ? [l.raccoonHead1, l.raccoonHead2, l.raccoonHead3]
        : [l.raccoonHead2, l.raccoonHead4, l.raccoonHead5],
  RaccoonReaction.nose => [l.raccoonNose1, l.raccoonNose2, l.raccoonNose3],
  RaccoonReaction.belly => [l.raccoonBelly1, l.raccoonBelly2, l.raccoonBelly3],
  RaccoonReaction.tail => [l.raccoonTail1, l.raccoonTail2, l.raccoonTail3],
  RaccoonReaction.snowball => [
    l.raccoonSnowball1,
    l.raccoonSnowball2,
    l.raccoonSnowball3,
  ],
  RaccoonReaction.logged => [
    l.raccoonLogged1,
    l.raccoonLogged2,
    l.raccoonLogged3,
  ],
  RaccoonReaction.cozyTap => [
    l.raccoonCozy1,
    l.raccoonCozy2,
    l.raccoonCozy3,
    l.raccoonCozy4,
  ],
  RaccoonReaction.cozyLogged => [l.raccoonCozyLogged1],
};

/// Naključna izbira stavka, ki za isti odziv nikoli ne ponovi zadnjega.
class LinePicker {
  LinePicker([Random? random]) : _random = random ?? Random();

  final Random _random;
  final Map<RaccoonReaction, String> _last = {};

  String pick(RaccoonReaction r, List<String> lines) {
    final last = _last[r];
    final options = lines.length > 1
        ? [
            for (final s in lines)
              if (s != last) s,
          ]
        : lines;
    final s = options[_random.nextInt(options.length)];
    _last[r] = s;
    return s;
  }
}
