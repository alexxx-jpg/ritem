import 'dart:convert';
import 'dart:ui' as ui;

import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'raccoon_motion.dart';

abstract interface class RaccoonFrames {
  Future<RaccoonManifest> manifest();

  /// Dekodirana sličica; kličoči jo je dolžan sprostiti z `dispose()`.
  Future<ui.Image> frame(
    RaccoonMotion m,
    String layer,
    int index, {
    required int cacheWidth,
  });
}

class AssetRaccoonFrames implements RaccoonFrames {
  AssetRaccoonFrames({AssetBundle? bundle}) : _bundle = bundle ?? rootBundle;

  final AssetBundle _bundle;
  Future<RaccoonManifest>? _manifest;

  @override
  Future<RaccoonManifest> manifest() => _manifest ??= _bundle
      .loadString('assets/raccoon/manifest.json')
      .then(
        (s) => RaccoonManifest.fromJson(jsonDecode(s) as Map<String, dynamic>),
      );

  @override
  Future<ui.Image> frame(
    RaccoonMotion m,
    String layer,
    int index, {
    required int cacheWidth,
  }) async {
    final n = index.toString().padLeft(3, '0');
    final data = await _bundle.load(
      'assets/raccoon/${m.name}/${layer}_$n.webp',
    );
    final codec = await ui.instantiateImageCodec(
      data.buffer.asUint8List(data.offsetInBytes, data.lengthInBytes),
      targetWidth: cacheWidth,
    );
    try {
      return (await codec.getNextFrame()).image;
    } finally {
      codec.dispose();
    }
  }
}

final raccoonFramesProvider = Provider<RaccoonFrames>(
  (ref) => AssetRaccoonFrames(),
);
