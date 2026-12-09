import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/clock.dart';
import 'package:ritem/core/day.dart';

import '../helpers.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  test('today refreshes on resume after midnight', () {
    final clock = FakeClock(DateTime(2026, 12, 9, 23, 58));
    final c = ProviderContainer(
      overrides: [clockProvider.overrideWithValue(clock)],
    );
    addTearDown(c.dispose);
    expect(c.read(todayProvider), const Day(2026, 12, 9));
    clock.time = DateTime(2026, 12, 10, 7, 0);
    c.read(todayProvider.notifier).refresh();
    expect(c.read(todayProvider), const Day(2026, 12, 10));
  });
}
