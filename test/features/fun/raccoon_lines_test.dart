import 'dart:math';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/features/fun/raccoon/raccoon_lines.dart';
import 'package:ritem/l10n/app_localizations.dart';

const forbidden = [
  'plod',
  'ovulac',
  'nosečn',
  'zanosi',
  'fertil',
  'ovulat',
  'pregnan',
  'period',
  'menstrua',
  'teža',
  'weight',
  'diet',
  'pogreša',
  'missed you',
  'spet nisi',
];

void main() {
  test('LinePicker never repeats consecutively', () {
    final picker = LinePicker(Random(1));
    const lines = ['a', 'b', 'c'];
    String? last;
    final seen = <String>{};
    for (var i = 0; i < 200; i++) {
      final s = picker.pick(RaccoonReaction.nose, lines);
      expect(s, isNot(last), reason: 'pick $i');
      expect(lines, contains(s));
      seen.add(s);
      last = s;
    }
    expect(seen, lines.toSet());
  });

  test('LinePicker remembers the last line per reaction', () {
    final picker = LinePicker(Random(2));
    for (var i = 0; i < 50; i++) {
      final a = picker.pick(RaccoonReaction.head, const ['x', 'y']);
      picker.pick(RaccoonReaction.tail, const ['x', 'y']);
      final b = picker.pick(RaccoonReaction.head, const ['x', 'y']);
      expect(b, isNot(a));
    }
    // En sam stavek se sme ponoviti.
    expect(picker.pick(RaccoonReaction.cozyLogged, const ['z']), 'z');
    expect(picker.pick(RaccoonReaction.cozyLogged, const ['z']), 'z');
  });

  test('every reaction has 3–4 lines, cozyLogged 1–2', () {
    for (final code in ['sl', 'en']) {
      final l = lookupAppLocalizations(Locale(code));
      for (final outfit in [true, false]) {
        for (final r in RaccoonReaction.values) {
          final lines = raccoonLines(l, r, outfit: outfit);
          final range = r == RaccoonReaction.cozyLogged ? (1, 2) : (3, 4);
          expect(
            lines.length,
            inInclusiveRange(range.$1, range.$2),
            reason: '$code $r outfit=$outfit',
          );
          expect(lines.toSet().length, lines.length, reason: '$code $r');
          for (final s in lines) {
            expect(s.trim(), isNotEmpty, reason: '$code $r');
          }
        }
      }
    }
  });

  test('head lines without the outfit never mention the hat', () {
    final sl = lookupAppLocalizations(const Locale('sl'));
    final en = lookupAppLocalizations(const Locale('en'));
    final slBare = raccoonLines(sl, RaccoonReaction.head, outfit: false);
    final enBare = raccoonLines(en, RaccoonReaction.head, outfit: false);
    for (final s in slBare) {
      expect(s.toLowerCase(), isNot(contains('kap')), reason: s);
    }
    for (final s in enBare) {
      expect(s.toLowerCase(), isNot(contains('hat')), reason: s);
    }
    final slHat = raccoonLines(sl, RaccoonReaction.head);
    expect(slHat, contains('hihi, kapa mi bo zdrsnila'));
  });

  test('raccoon lines obey copy rules in sl and en', () {
    for (final code in ['sl', 'en']) {
      final l = lookupAppLocalizations(Locale(code));
      final all = [
        for (final outfit in [true, false])
          for (final r in RaccoonReaction.values)
            ...raccoonLines(l, r, outfit: outfit),
        l.raccoonLabel,
        l.raccoonPet,
        l.throwSnowball,
      ];
      for (final s in all) {
        expect(s.contains('!'), isFalse, reason: '$code: $s');
        for (final bad in forbidden) {
          expect(
            s.toLowerCase().contains(bad),
            isFalse,
            reason: '$code: "$s" contains $bad',
          );
        }
      }
    }
  });

  test('label, pet action and snowball names', () {
    final sl = lookupAppLocalizations(const Locale('sl'));
    final en = lookupAppLocalizations(const Locale('en'));
    expect(sl.raccoonLabel, 'Rakunček');
    expect(en.raccoonLabel, 'Raccoon');
    expect(sl.raccoonPet, 'Pobožaj');
    expect(en.raccoonPet, 'Pet');
    expect(sl.throwSnowball, 'Vrzi kepo');
    expect(en.throwSnowball, 'Throw a snowball');
    expect(sl.raccoonLogged1, 'zabeleženo');
    expect(sl.raccoonCozyLogged1, 'zabeleženo');
  });
}
