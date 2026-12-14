import 'dart:convert';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';

import 'tip.dart';

/// Loads the bundled tips for [languageCode]: `sl` reads `tips_sl.json`,
/// every other language `tips_en.json`. A missing or broken file yields an
/// empty list (the tips section then simply does not show).
Future<List<Tip>> loadTips(AssetBundle bundle, String languageCode) async {
  final file = languageCode == 'sl' ? 'tips_sl.json' : 'tips_en.json';
  try {
    final raw = await bundle.loadString('assets/tips/$file');
    return [
      for (final e in jsonDecode(raw) as List<Object?>)
        Tip.fromJson(e! as Map<String, Object?>),
    ];
  } catch (e) {
    if (kDebugMode) debugPrint('loadTips($file) failed: $e');
    return const [];
  }
}

final tipsProvider = FutureProvider.autoDispose.family<List<Tip>, String>(
  (ref, lang) => loadTips(rootBundle, lang),
);
