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

const _forbidden = [
  'nosečn',
  'plodn',
  'kontracep',
  'spolni odnos',
  'zdravi',
  'pregnan',
  'fertil',
  'contracep',
  'cure',
];

void main() {
  final byLang = {'sl': _read('sl'), 'en': _read('en')};

  test('both languages have the same set of ids, without duplicates', () {
    final sl = byLang['sl']!.map((t) => t.id).toList();
    final en = byLang['en']!.map((t) => t.id).toList();
    expect(sl, isNotEmpty);
    expect(sl.toSet().length, sl.length, reason: 'duplicate id in sl');
    expect(en.toSet().length, en.length, reason: 'duplicate id in en');
    expect(sl.toSet(), en.toSet());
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
            final lower = s.toLowerCase();
            for (final f in _forbidden) {
              expect(lower, isNot(contains(f)), reason: '${t.id}: "$f" in $s');
            }
          }
        }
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
