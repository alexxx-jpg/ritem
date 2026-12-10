import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/app_info.dart';

void main() {
  test('kAppVersion matches pubspec version', () {
    final line = File('pubspec.yaml')
        .readAsLinesSync()
        .firstWhere((l) => l.startsWith('version:'));
    final version = line.substring('version:'.length).trim().split('+').first;
    expect(kAppVersion, version);
  });
}
