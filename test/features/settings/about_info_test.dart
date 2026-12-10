import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';

import '../../helpers.dart';
import 'settings_screen_test.dart' show openSettings;

Map<String, String> _arb(String lang) {
  final json = jsonDecode(
    File('lib/l10n/app_$lang.arb').readAsStringSync(),
  ) as Map<String, dynamic>;
  return {
    for (final e in json.entries)
      if (!e.key.startsWith('@') && e.value is String) e.key: e.value as String,
  };
}

void main() {
  testWidgets('about shows version, disclaimer, privacy and licenses', (
    t,
  ) async {
    await openSettings(t);
    await t.tap(find.byKey(const Key('set-about')));
    await settle(t);
    expect(find.text('Ritem'), findsWidgets);
    expect(find.text('Različica 1.0.0'), findsOneWidget);
    expect(find.textContaining('ni medicinski pripomoček'), findsNothing);
    expect(
      find.text(
        'Ritem je orodje za samospremljanje, ne medicinski pripomoček. '
        'Napovedi in ocene so izračunane iz tvojih vnosov in so lahko netočne.',
      ),
      findsOneWidget,
    );
    expect(find.textContaining('Ritem ne zbira ničesar.'), findsOneWidget);
    expect(
      find.text('Ocena plodnih dni ni metoda preprečevanja nosečnosti.'),
      findsOneWidget,
    );
    await t.tap(find.byKey(const Key('about-licenses')));
    await settle(t);
    expect(find.byType(LicensePage), findsOneWidget);
  });

  testWidgets('info shows six cards and sources', (t) async {
    await openSettings(t);
    await t.tap(find.byKey(const Key('set-info')));
    await settle(t);
    for (final title in [
      'Cikel',
      'Menstruacija',
      'Folikularna faza',
      'Ovulacija (ocena)',
      'Lutealna faza',
      'Kdaj se posvetovati z zdravnikom',
    ]) {
      expect(
        find.text(title, skipOffstage: false),
        findsOneWidget,
        reason: title,
      );
    }
    await t.scrollUntilVisible(find.textContaining('Viri: NIJZ'), 300);
    expect(
      find.text(
        'Viri: NIJZ, ACOG, NHS. Splošne informacije ne nadomestijo nasveta zdravnika.',
      ),
      findsOneWidget,
    );
  });

  for (final route in ['set-about', 'set-info']) {
    testWidgets('$route has no overflow at text scale 2.0', (t) async {
      t.view.physicalSize = const Size(1080, 2340);
      t.view.devicePixelRatio = 3;
      addTearDown(t.view.reset);
      t.platformDispatcher.textScaleFactorTestValue = 2.0;
      addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
      await openSettings(t, tall: false);
      await t.scrollUntilVisible(
        find.byKey(Key(route)),
        200,
        scrollable: find.byType(Scrollable).first,
      );
      await t.drag(find.byType(Scrollable).first, const Offset(0, -200));
      await settle(t);
      await t.tap(find.byKey(Key(route)));
      await settle(t);
      expect(t.takeException(), isNull);
    });
  }

  group('copy rules over ARB files', () {
    final forbidden = ['varen dan', 'ne moreš zanositi', 'ni normalno'];
    for (final lang in ['sl', 'en']) {
      final strings = _arb(lang);
      test('$lang: no exclamation marks or forbidden phrases', () {
        for (final e in strings.entries) {
          expect(e.value.contains('!'), isFalse, reason: e.key);
          for (final p in forbidden) {
            expect(
              e.value.toLowerCase().contains(p),
              isFalse,
              reason: '${e.key}: $p',
            );
          }
        }
      });
      test('$lang: ovulation/fertile mentions are marked as estimates', () {
        final trigger = lang == 'sl'
            ? RegExp('ovulac|plodn', caseSensitive: false)
            : RegExp('ovulat|fertile', caseSensitive: false);
        final stem = lang == 'sl' ? 'ocen' : 'estimat';
        // cat_ovulationTest is the name of a physical ovulation (LH) test the
        // user logs, not the app's ovulation or fertile-window estimate.
        //
        // infoFollicularBody only names ovulation as the end of the phase
        // (verbatim approved copy), as does infoLutealBody; it states no date or fertile-day claim.
        const notAnEstimate = {
          'cat_ovulationTest',
          'infoFollicularBody',
          'infoLutealBody',
        };
        for (final e in strings.entries) {
          if (notAnEstimate.contains(e.key)) continue;
          if (trigger.hasMatch(e.value)) {
            expect(
              e.value.toLowerCase().contains(stem),
              isTrue,
              reason: '${e.key}: ${e.value}',
            );
          }
        }
      });
    }
  });
}
