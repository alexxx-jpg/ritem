import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/features/tips/tip.dart';

/// Reads bundled tips straight from disk (not through the asset bundle), so
/// the content rules are checked on the exact files that ship.
List<Tip> _read(String lang) {
  final raw = File('assets/tips/tips_$lang.json').readAsStringSync();
  return (jsonDecode(raw) as List<Object?>)
      .map((e) => Tip.fromJson(e! as Map<String, Object?>))
      .toList();
}

/// Every user-visible string of a tip.
Iterable<String> _texts(Tip t) => [
  t.title,
  t.tag,
  ...t.paragraphs,
  ...t.bullets,
  t.source.name,
  t.source.title,
];

/// Banned substrings (case-insensitive); excluded topics and cure promises.
const _forbidden = [
  'nosečn',
  'plodn',
  'kontracep',
  'spolni odnos',
  'spolnost',
  'zanosi',
  'ozdravi',
  'pregnan',
  'fertil',
  'contracep',
  'intercourse',
];

/// Whole words only, so "secure" and "Sussex" stay allowed.
final _forbiddenWords = RegExp(r'\b(cures?|sex)\b', caseSensitive: false);

/// The banned term found in [s], or null when [s] is clean.
String? _bannedIn(String s) {
  final lower = s.toLowerCase();
  for (final f in _forbidden) {
    if (lower.contains(f)) return f;
  }
  return _forbiddenWords.firstMatch(s)?.group(0);
}

/// Text that already sends the reader to a doctor.
final _doctorLine = RegExp(
  r'zdravni(k|šk)|doctor|medical help|\bGP\b',
  caseSensitive: false,
);

void main() {
  final byLang = {'sl': _read('sl'), 'en': _read('en')};

  test('banned-word check is precise', () {
    for (final ok in [
      'zdravila',
      'zdravnik',
      'Secure storage',
      'zdravih',
      'Sussex',
      'sextet',
    ]) {
      expect(_bannedIn(ok), isNull, reason: ok);
    }
    for (final bad in [
      'to ozdravi krče',
      'Heat cures cramps',
      'a CURE',
      'Spolnost',
      'lahko zanosiš',
      'intercourse',
      'safe sex',
      'Sex.',
    ]) {
      expect(_bannedIn(bad), isNotNull, reason: bad);
    }
  });

  test('both languages have the same set of ids, without duplicates', () {
    final sl = byLang['sl']!.map((t) => t.id).toList();
    final en = byLang['en']!.map((t) => t.id).toList();
    expect(sl, isNotEmpty);
    expect(sl.toSet().length, sl.length, reason: 'duplicate id in sl');
    expect(en.toSet().length, en.length, reason: 'duplicate id in en');
    expect(sl.toSet(), en.toSet());
  });

  test('seeDoctor is the same in both languages', () {
    final en = {for (final t in byLang['en']!) t.id: t.seeDoctor};
    for (final t in byLang['sl']!) {
      expect(en[t.id], t.seeDoctor, reason: t.id);
    }
  });

  for (final MapEntry(key: lang, value: tips) in byLang.entries) {
    group(lang, () {
      test('every tip has a title, a tag and at least one paragraph', () {
        for (final t in tips) {
          expect(t.title.trim(), isNotEmpty, reason: t.id);
          expect(t.tag.trim(), isNotEmpty, reason: t.id);
          expect(t.paragraphs, isNotEmpty, reason: t.id);
          for (final p in t.paragraphs) {
            expect(p.trim(), isNotEmpty, reason: t.id);
          }
        }
      });

      test('topics, icon, color and when use known values', () {
        for (final t in tips) {
          expect(t.topics, isNotEmpty, reason: t.id);
          expect(
            kTipTopics.containsAll(t.topics),
            isTrue,
            reason: '${t.id}: ${t.topics.difference(kTipTopics)}',
          );
          expect(kTipIcons, contains(t.icon), reason: t.id);
          expect(t.color, inInclusiveRange(0, 3), reason: t.id);
          expect(t.when, isNotEmpty, reason: t.id);
        }
      });

      test('source url is https on an allowed health domain', () {
        for (final t in tips) {
          final uri = Uri.parse(t.source.url);
          expect(uri.scheme, 'https', reason: t.id);
          final ok = kTipDomains.any(
            (d) => uri.host == d || uri.host == 'www.$d',
          );
          expect(ok, isTrue, reason: '${t.id}: ${uri.host}');
          expect(t.source.name.trim(), isNotEmpty, reason: t.id);
          expect(t.source.title.trim(), isNotEmpty, reason: t.id);
        }
      });

      test('copy has no exclamation marks and no excluded topics', () {
        for (final t in tips) {
          for (final s in _texts(t)) {
            expect(s, isNot(contains('!')), reason: '${t.id}: $s');
            expect(_bannedIn(s), isNull, reason: '${t.id}: $s');
          }
        }
      });

      test('seeDoctor note only when the text has no doctor line', () {
        for (final t in tips) {
          final says = [
            ...t.paragraphs,
            ...t.bullets,
          ].any(_doctorLine.hasMatch);
          if (says) expect(t.seeDoctor, isFalse, reason: t.id);
        }
        expect(tips.where((t) => t.seeDoctor), isNotEmpty);
      });

      test('calm states are covered', () {
        bool calmFor(TipWhen w) =>
            tips.any((t) => t.calm && t.when.contains(w));
        expect(calmFor(TipWhen.late), isTrue, reason: 'late');
        expect(calmFor(TipWhen.postpartum), isTrue, reason: 'postpartum');
        expect(
          tips.any(
            (t) =>
                t.calm &&
                (t.topics.contains('mood') || t.topics.contains('anxiety')),
          ),
          isTrue,
          reason: 'calm mood/anxiety',
        );
      });
    });
  }
}
