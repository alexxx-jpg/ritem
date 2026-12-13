import 'dart:convert';
import 'dart:io';

import 'package:flutter/widgets.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/l10n/app_localizations.dart';
import 'package:ritem/l10n/labels.dart';

void main() {
  testWidgets('Slovenian plural forms', (t) async {
    final l = await AppLocalizations.delegate.load(const Locale('sl'));
    expect(l.periodInDays(1), 'Menstruacija čez 1 dan');
    expect(l.periodInDays(2), 'Menstruacija čez 2 dneva');
    expect(l.periodInDays(3), 'Menstruacija čez 3 dni');
    expect(l.periodInDays(4), 'Menstruacija čez 4 dni');
    expect(l.periodInDays(5), 'Menstruacija čez 5 dni');
    expect(l.periodInDays(101), 'Menstruacija čez 101 dan');
    expect(l.periodInDays(102), 'Menstruacija čez 102 dneva');
    expect(l.periodLate(2), 'Menstruacija zamuja 2 dneva');
    expect(l.daysCount(17), '17 dni');
    expect(l.daysCount(1), '1 dan');
    expect(l.daysCount(2), '2 dneva');
  });

  testWidgets('English plural forms', (t) async {
    final l = await AppLocalizations.delegate.load(const Locale('en'));
    expect(l.daysCount(1), '1 day');
    expect(l.daysCount(2), '2 days');
  });

  test('no exclamation marks and no forbidden phrases in ARB', () {
    for (final f in ['lib/l10n/app_sl.arb', 'lib/l10n/app_en.arb']) {
      final s = File(f).readAsStringSync();
      expect(s.contains('!'), isFalse, reason: f);
      for (final bad in [
        'varen dan',
        'varni dnevi',
        'ne moreš zanositi',
        'safe day',
        "can't get pregnant",
      ]) {
        expect(s.toLowerCase().contains(bad), isFalse, reason: '$f: $bad');
      }
    }
  });

  test('raccoon lines in ARB avoid medical, body and guilt words', () {
    const bad = [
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
    for (final f in ['lib/l10n/app_sl.arb', 'lib/l10n/app_en.arb']) {
      final arb =
          jsonDecode(File(f).readAsStringSync()) as Map<String, dynamic>;
      final lines = {
        for (final e in arb.entries)
          if (e.key.startsWith('raccoon') || e.key == 'throwSnowball')
            e.key: e.value as String,
      };
      expect(lines.length, greaterThanOrEqualTo(24), reason: f);
      for (final MapEntry(:key, :value) in lines.entries) {
        expect(value.contains('!'), isFalse, reason: '$f $key');
        for (final b in bad) {
          expect(
            value.toLowerCase().contains(b),
            isFalse,
            reason: '$f $key: $b',
          );
        }
      }
    }
  });

  testWidgets('every category and option has a label in sl and en', (t) async {
    for (final loc in ['sl', 'en']) {
      final l = await AppLocalizations.delegate.load(Locale(loc));
      for (final c in LogCategory.values) {
        expect(
          categoryLabel(l, c).trim(),
          isNotEmpty,
          reason: '$loc ${c.name}',
        );
        for (final o in c.options) {
          expect(
            valueLabel(l, c, o).trim(),
            isNotEmpty,
            reason: '$loc ${c.name}.$o',
          );
        }
      }
    }
    final sl = await AppLocalizations.delegate.load(const Locale('sl'));
    expect(categoryLabel(sl, LogCategory.flow), 'Pretok');
    expect(categoryLabel(sl, LogCategory.notes), 'Opombe');
    expect(valueLabel(sl, LogCategory.flow, 'heavy'), 'Močan');
    expect(valueLabel(sl, LogCategory.pain, 'cramps'), 'Krči');
  });
}
