import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/features/calendar/period_edit_controller.dart';

void main() {
  const today = Day(2026, 12, 9);

  test('begin covers closed and open periods up to today; dirty tracks '
      'changes; future days are ignored', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final sub = c.listen(periodEditProvider, (_, _) {});
    addTearDown(sub.close);
    final n = c.read(periodEditProvider.notifier);
    expect(c.read(periodEditProvider), isNull);

    n.begin(
      const [
        Period(start: Day(2026, 11, 22), end: Day(2026, 11, 24)),
        Period(start: Day(2026, 12, 8)),
      ],
      5,
      today,
    );
    final draft = c.read(periodEditProvider)!;
    expect(draft.days, {
      const Day(2026, 11, 22),
      const Day(2026, 11, 23),
      const Day(2026, 11, 24),
      const Day(2026, 12, 8),
      today,
    });
    expect(draft.dirty, isFalse);

    n.toggle(const Day(2026, 12, 10));
    expect(c.read(periodEditProvider)!.dirty, isFalse);

    n.toggle(const Day(2026, 11, 24));
    expect(c.read(periodEditProvider)!.dirty, isTrue);
    n.toggle(const Day(2026, 11, 24));
    expect(c.read(periodEditProvider)!.dirty, isFalse);

    n.cancel();
    expect(c.read(periodEditProvider), isNull);
  });

  test('draft remembers the periods it began from', () {
    final c = ProviderContainer();
    addTearDown(c.dispose);
    final sub = c.listen(periodEditProvider, (_, _) {});
    addTearDown(sub.close);
    const periods = [Period(start: Day(2026, 11, 22), end: Day(2026, 11, 24))];
    c.read(periodEditProvider.notifier).begin(periods, 5, today);
    c.read(periodEditProvider.notifier).toggle(const Day(2026, 12, 1));
    final draft = c.read(periodEditProvider)!;
    expect(draft.periods, periods);
    expect(draft.today, today);
  });
}
