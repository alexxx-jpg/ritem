import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/features/tips/tip.dart';
import 'package:ritem/features/tips/tips_repository.dart';

/// In-memory bundle: asset key -> file contents. Missing keys throw, like the
/// real bundle does.
class _FakeBundle extends AssetBundle {
  _FakeBundle(this.files);
  final Map<String, String> files;

  @override
  Future<ByteData> load(String key) async {
    final s = files[key];
    if (s == null) throw FlutterError('missing asset $key');
    return ByteData.sublistView(Uint8List.fromList(utf8.encode(s)));
  }

  @override
  Future<String> loadString(String key, {bool cache = true}) async {
    final s = files[key];
    if (s == null) throw FlutterError('missing asset $key');
    return s;
  }
}

Map<String, Object?> _tip(String id, String title) => {
  'id': id,
  'title': title,
  'tag': 'tag',
  'paragraphs': ['p'],
  'bullets': <String>[],
  'seeDoctor': false,
  'calm': true,
  'source': {
    'name': 'NHS',
    'title': 'Page',
    'url': 'https://www.nhs.uk/conditions/period-pain/',
  },
  'topics': ['cramps'],
  'when': ['inPeriod', 'any'],
  'color': 1,
  'icon': 'drop',
};

String _json(String prefix) => jsonEncode([
  for (final id in ['a', 'b', 'c']) _tip(id, '$prefix-$id'),
]);

void main() {
  final bundle = _FakeBundle({
    'assets/tips/tips_sl.json': _json('sl'),
    'assets/tips/tips_en.json': _json('en'),
  });

  test('sl loads the Slovenian file', () async {
    final tips = await loadTips(bundle, 'sl');
    expect(tips.map((t) => t.title), ['sl-a', 'sl-b', 'sl-c']);
  });

  test('en loads the English file', () async {
    final tips = await loadTips(bundle, 'en');
    expect(tips.map((t) => t.title), ['en-a', 'en-b', 'en-c']);
  });

  test('any other language falls back to English', () async {
    final tips = await loadTips(bundle, 'de');
    expect(tips.map((t) => t.title), ['en-a', 'en-b', 'en-c']);
  });

  test('fromJson parses every field', () async {
    final t = (await loadTips(bundle, 'en')).first;
    expect(t.id, 'a');
    expect(t.paragraphs, ['p']);
    expect(t.bullets, isEmpty);
    expect(t.seeDoctor, isFalse);
    expect(t.calm, isTrue);
    expect(t.source.name, 'NHS');
    expect(t.source.title, 'Page');
    expect(t.source.url, 'https://www.nhs.uk/conditions/period-pain/');
    expect(t.topics, {'cramps'});
    expect(t.when, {TipWhen.inPeriod, TipWhen.any});
    expect(t.color, 1);
    expect(t.icon, 'drop');
  });

  test('broken JSON gives an empty list without throwing', () async {
    final broken = _FakeBundle({'assets/tips/tips_en.json': '[{"id": '});
    expect(await loadTips(broken, 'en'), isEmpty);
  });

  test('wrong shape gives an empty list without throwing', () async {
    final wrong = _FakeBundle({
      'assets/tips/tips_en.json': '[{"id": "x", "when": ["someday"]}]',
    });
    expect(await loadTips(wrong, 'en'), isEmpty);
  });

  test('missing file gives an empty list without throwing', () async {
    expect(await loadTips(_FakeBundle({}), 'sl'), isEmpty);
  });
}
