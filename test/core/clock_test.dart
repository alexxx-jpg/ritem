import 'package:fake_async/fake_async.dart';
import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/clock.dart';
import 'package:ritem/core/day.dart';

import '../helpers.dart';

/// Ura, ki teče skladno z `FakeAsync.elapsed`.
class _ElapsedClock implements Clock {
  _ElapsedClock(this.start, this.fa);
  final DateTime start;
  final FakeAsync fa;
  @override
  DateTime now() => start.add(fa.elapsed);
}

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

  test('midnight timer fires, re-arms, and is cancelled on dispose', () {
    fakeAsync((fa) {
      final clock = _ElapsedClock(DateTime(2026, 12, 9, 23, 58), fa);
      final c = ProviderContainer(
        overrides: [clockProvider.overrideWithValue(clock)],
      );
      expect(c.read(todayProvider), const Day(2026, 12, 9));

      fa.elapse(const Duration(minutes: 2)); // 00:00:00 - not yet (+1s)
      expect(c.read(todayProvider), const Day(2026, 12, 9));
      fa.elapse(const Duration(seconds: 2)); // 00:00:02
      expect(c.read(todayProvider), const Day(2026, 12, 10));

      fa.elapse(const Duration(days: 1)); // re-armed timer fired again
      expect(c.read(todayProvider), const Day(2026, 12, 11));

      c.dispose();
      expect(fa.pendingTimers, isEmpty);
    });
  });

  testWidgets('today refreshes when app resumes', (t) async {
    final clock = FakeClock(DateTime(2026, 12, 9, 20));
    final c = ProviderContainer(
      overrides: [clockProvider.overrideWithValue(clock)],
    );
    addTearDown(c.dispose);
    expect(c.read(todayProvider), const Day(2026, 12, 9));
    clock.time = DateTime(2026, 12, 10, 8);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.paused);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.hidden);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.inactive);
    t.binding.handleAppLifecycleStateChanged(AppLifecycleState.resumed);
    expect(c.read(todayProvider), const Day(2026, 12, 10));
  });
}
