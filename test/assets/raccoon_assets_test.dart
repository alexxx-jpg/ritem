import 'dart:convert';
import 'dart:io';

import 'package:flutter_test/flutter_test.dart';

const _root = 'assets/raccoon';

const _outdoor = [
  'idle',
  'blink',
  'wave',
  'head',
  'nose',
  'belly',
  'tail',
  'hop',
  'hit',
];
const _home = ['bedIdle', 'bedSip', 'cozyIdle', 'cozySip', 'cozyWave'];
const _motions = [..._outdoor, ..._home];

/// True when [bytes] start with a RIFF....WEBP header.
bool _isWebp(List<int> bytes) =>
    bytes.length > 12 &&
    ascii.decode(bytes.sublist(0, 4)) == 'RIFF' &&
    ascii.decode(bytes.sublist(8, 12)) == 'WEBP';

/// True when a WebP file declares an alpha channel (VP8X with the alpha
/// flag, or a lossless VP8L stream with the alpha hint bit).
bool _webpHasAlpha(List<int> bytes) {
  final chunk = ascii.decode(bytes.sublist(12, 16));
  if (chunk == 'VP8X') return (bytes[20] & 0x10) != 0;
  if (chunk == 'VP8L') return (bytes[24] & 0x10) != 0;
  return false;
}

void main() {
  test('raccoon manifest lists every motion with existing frames', () {
    final m = jsonDecode(
      File('$_root/manifest.json').readAsStringSync(),
    ) as Map<String, dynamic>;
    expect(m['fps'], inInclusiveRange(12, 24));
    expect(m['size'], 440);
    final motions = m['motions'] as Map<String, dynamic>;
    for (final name in _motions) {
      expect(motions, contains(name), reason: name);
      final mo = motions[name] as Map<String, dynamic>;
      final frames = mo['frames'] as int;
      expect(frames, greaterThan(0), reason: name);
      expect(mo['loop'], isA<bool>(), reason: name);
      expect(mo['pingPong'], isA<bool>(), reason: name);
      final layers = (mo['layers'] as List).cast<String>();
      expect(
        layers,
        _outdoor.contains(name) ? ['body', 'outfit'] : ['body'],
        reason: name,
      );
      for (final layer in layers) {
        final dir = Directory('$_root/$name');
        final files = dir
            .listSync()
            .whereType<File>()
            .where((f) => f.uri.pathSegments.last.startsWith('${layer}_'))
            .toList();
        expect(files, hasLength(frames), reason: '$name/$layer');
        for (var i = 0; i < frames; i++) {
          final n = i.toString().padLeft(3, '0');
          expect(
            File('$_root/$name/${layer}_$n.webp').existsSync(),
            isTrue,
            reason: '$name/${layer}_$n.webp',
          );
        }
        final first = File('$_root/$name/${layer}_000.webp').readAsBytesSync();
        expect(_isWebp(first), isTrue, reason: '$name/$layer is WebP');
        expect(_webpHasAlpha(first), isTrue, reason: '$name/$layer has alpha');
      }
    }
    expect(motions['idle']['loop'], isTrue);
    expect(motions['idle']['pingPong'], isTrue);
    expect(motions['bedIdle']['loop'], isTrue);
    expect(motions['cozyIdle']['loop'], isTrue);
    final hitboxes = m['hitboxes'] as Map<String, dynamic>;
    for (final z in ['head', 'nose', 'belly', 'tail']) {
      final box = (hitboxes[z] as List).cast<num>();
      expect(box, hasLength(4), reason: z);
      for (final v in box) {
        expect(v, inInclusiveRange(0, 1), reason: z);
      }
      expect(box[0] + box[2], lessThanOrEqualTo(1.0001), reason: z);
      expect(box[1] + box[3], lessThanOrEqualTo(1.0001), reason: z);
    }
  });

  test('raccoon assets stay within 20 MB', () {
    final total = Directory(_root)
        .listSync(recursive: true)
        .whereType<File>()
        .fold<int>(0, (sum, f) => sum + f.lengthSync());
    expect(total, greaterThan(0));
    expect(total, lessThanOrEqualTo(20 * 1024 * 1024));
  });

  test('pubspec lists every raccoon asset directory', () {
    final pubspec = File('pubspec.yaml').readAsStringSync();
    expect(pubspec, contains('- $_root/\n'));
    final dirs = Directory(_root).listSync().whereType<Directory>().toList();
    expect(dirs, isNotEmpty);
    for (final d in dirs) {
      final name = d.uri.pathSegments.where((s) => s.isNotEmpty).last;
      expect(pubspec, contains('- $_root/$name/\n'), reason: name);
    }
  });
}
