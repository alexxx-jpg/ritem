import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/db/database.dart';
import 'package:ritem/core/db/log_repository.dart';
import 'package:ritem/core/db/period_repository.dart';
import 'package:ritem/core/db/settings_repository.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/core/model/user_settings.dart';

void main() {
  const today = Day(2026, 12, 9);
  late AppDatabase db;
  late SettingsRepository settings;
  late PeriodRepository repo;
  late LogRepository logs;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    settings = SettingsRepository(db);
    repo = PeriodRepository(db, settings);
    logs = LogRepository(db);
  });
  tearDown(() => db.close());

  Future<List<Period>> all() => repo.watchAll().first;

  test('startPeriod rejects future date', () async {
    expect(
      () => repo.startPeriod(const Day(2026, 12, 10), today: today),
      throwsA(isA<FutureDate>()),
    );
  });

  test('startPeriod inside existing period is rejected', () async {
    final p = await repo.startPeriod(const Day(2026, 12, 5), today: today);
    await repo.endPeriod(p.id!, const Day(2026, 12, 9), today: today);
    expect(
      () => repo.startPeriod(const Day(2026, 12, 7), today: today),
      throwsA(isA<Overlaps>()),
    );
  });

  test('double start on same day is rejected, data unchanged', () async {
    await repo.startPeriod(today, today: today);
    await expectLater(
      repo.startPeriod(today, today: today),
      throwsA(isA<Overlaps>()),
    );
    expect((await all()).length, 1);
  });

  test('end before start rejected', () async {
    final p = await repo.startPeriod(const Day(2026, 12, 5), today: today);
    expect(
      () => repo.endPeriod(p.id!, const Day(2026, 12, 4), today: today),
      throwsA(isA<EndBeforeStart>()),
    );
  });

  test('open period blocks a new start within 14 days only', () async {
    await repo.upsert(const Period(start: Day(2026, 11, 1)), today: today);
    await repo.startPeriod(
      const Day(2026, 11, 29),
      today: today,
    ); // ok: old open one is stale
    expect((await all()).length, 2);
  });

  test('stale open period is closed at start + periodLength - 1', () async {
    await settings.save(const UserSettings().copyWith(periodLength: 6));
    await repo.upsert(const Period(start: Day(2026, 11, 1)), today: today);
    await repo.startPeriod(const Day(2026, 11, 29), today: today);
    final ps = await all();
    expect(ps[0].start, const Day(2026, 11, 1));
    expect(ps[0].end, const Day(2026, 11, 6));
    expect(ps[1].start, const Day(2026, 11, 29));
    expect(ps[1].end, const Day(2026, 12, 4));
  });

  test('fresh open period blocks a later start', () async {
    await repo.upsert(const Period(start: Day(2026, 12, 1)), today: today);
    await expectLater(
      repo.startPeriod(const Day(2026, 12, 8), today: today),
      throwsA(
        isA<Overlaps>().having(
          (e) => e.existing.start,
          'existing.start',
          const Day(2026, 12, 1),
        ),
      ),
    );
    expect((await all()).length, 1);
  });

  test('stale open period stays open when the new start is rejected', () async {
    await repo.upsert(const Period(start: Day(2026, 10, 1)), today: today);
    await repo.upsert(
      const Period(start: Day(2026, 12, 1), end: Day(2026, 12, 5)),
      today: today,
    );
    await expectLater(
      repo.startPeriod(const Day(2026, 12, 3), today: today),
      throwsA(isA<Overlaps>()),
    );
    final ps = await all();
    expect(ps.length, 2);
    expect(ps.first.isOpen, isTrue, reason: 'transaction rolled back');
  });

  test('watchAll is ordered by start', () async {
    await repo.upsert(
      const Period(start: Day(2026, 10, 1), end: Day(2026, 10, 5)),
      today: today,
    );
    await repo.upsert(
      const Period(start: Day(2026, 8, 1), end: Day(2026, 8, 5)),
      today: today,
    );
    await repo.upsert(
      const Period(start: Day(2026, 9, 1), end: Day(2026, 9, 5)),
      today: today,
    );
    expect((await all()).map((p) => p.start.month), [8, 9, 10]);
  });

  group('upsert', () {
    test('insert validates future, end-before-start and overlap', () async {
      await expectLater(
        repo.upsert(const Period(start: Day(2026, 12, 10)), today: today),
        throwsA(isA<FutureDate>()),
      );
      await expectLater(
        repo.upsert(
          const Period(start: Day(2026, 12, 1), end: Day(2026, 12, 10)),
          today: today,
        ),
        throwsA(isA<FutureDate>()),
      );
      await expectLater(
        repo.upsert(
          const Period(start: Day(2026, 12, 5), end: Day(2026, 12, 4)),
          today: today,
        ),
        throwsA(isA<EndBeforeStart>()),
      );
      await repo.upsert(
        const Period(start: Day(2026, 11, 1), end: Day(2026, 11, 5)),
        today: today,
      );
      await expectLater(
        repo.upsert(
          const Period(start: Day(2026, 10, 30), end: Day(2026, 11, 1)),
          today: today,
        ),
        throwsA(isA<Overlaps>()),
      );
      expect((await all()).length, 1);
    });

    test('update with id changes the row and excludes itself', () async {
      await repo.upsert(
        const Period(start: Day(2026, 11, 1), end: Day(2026, 11, 5)),
        today: today,
      );
      final p = (await all()).single;
      await repo.upsert(
        p.copyWith(start: const Day(2026, 11, 2), end: const Day(2026, 11, 6)),
        today: today,
      );
      expect(
        (await all()).single,
        Period(
          id: p.id,
          start: const Day(2026, 11, 2),
          end: const Day(2026, 11, 6),
        ),
      );
    });

    test('update overlapping another period is rejected', () async {
      await repo.upsert(
        const Period(start: Day(2026, 10, 1), end: Day(2026, 10, 5)),
        today: today,
      );
      await repo.upsert(
        const Period(start: Day(2026, 11, 1), end: Day(2026, 11, 5)),
        today: today,
      );
      final second = (await all())[1];
      await expectLater(
        repo.upsert(
          second.copyWith(start: const Day(2026, 10, 5)),
          today: today,
        ),
        throwsA(isA<Overlaps>()),
      );
      expect((await all())[1], second);
    });
  });

  group('endPeriod', () {
    test('future end is rejected', () async {
      final p = await repo.startPeriod(const Day(2026, 12, 5), today: today);
      expect(
        () => repo.endPeriod(p.id!, const Day(2026, 12, 10), today: today),
        throwsA(isA<FutureDate>()),
      );
    });

    test('end overlapping the next period is rejected', () async {
      await repo.upsert(const Period(start: Day(2026, 10, 1)), today: today);
      final first = (await all()).first;
      await repo.upsert(
        const Period(start: Day(2026, 10, 20), end: Day(2026, 10, 24)),
        today: today,
      );
      await expectLater(
        repo.endPeriod(first.id!, const Day(2026, 10, 21), today: today),
        throwsA(isA<Overlaps>()),
      );
      await repo.endPeriod(first.id!, const Day(2026, 10, 6), today: today);
      expect((await all()).first.end, const Day(2026, 10, 6));
    });
  });

  test('delete removes the period', () async {
    final p = await repo.startPeriod(const Day(2026, 12, 5), today: today);
    await repo.delete(p.id!);
    expect(await all(), isEmpty);
  });

  test(
    'past-day start becomes closed, clamped before a later period',
    () async {
      await repo.upsert(
        const Period(start: Day(2026, 11, 22), end: Day(2026, 11, 26)),
        today: today,
      );
      await repo.startPeriod(const Day(2026, 11, 19), today: today);
      expect(
        (await repo.watchAll().first).first,
        isA<Period>()
            .having((p) => p.start, 'start', const Day(2026, 11, 19))
            .having((p) => p.end, 'end', const Day(2026, 11, 21)),
      );
    },
  );
  test('past-day start without later period uses periodLength', () async {
    await repo.startPeriod(const Day(2026, 11, 20), today: today);
    expect((await repo.watchAll().first).single.end, const Day(2026, 11, 24));
  });
  test('replaceAllFromDays keeps logs and fresh open period', () async {
    await repo.startPeriod(const Day(2026, 12, 7), today: today);
    await logs.toggle(const Day(2026, 12, 7), LogCategory.pain, 'cramps');
    await repo.replaceAllFromDays({
      const Day(2026, 12, 6),
      const Day(2026, 12, 7),
      const Day(2026, 12, 8),
      const Day(2026, 12, 9),
    }, today: today);
    expect(
      (await repo.watchAll().first).single,
      isA<Period>()
          .having((p) => p.start, 'start', const Day(2026, 12, 6))
          .having((p) => p.isOpen, 'open', isTrue),
    );
    expect(
      (await logs.watchDay(const Day(2026, 12, 7)).first)[LogCategory.pain],
      ['cramps'],
    );
    await repo.replaceAllFromDays({}, today: today);
    expect(await repo.watchAll().first, isEmpty);
  });
  test('replaceAllFromDays rejects future days and changes nothing', () async {
    await repo.startPeriod(const Day(2026, 12, 7), today: today);
    await expectLater(
      repo.replaceAllFromDays({const Day(2026, 12, 10)}, today: today),
      throwsA(isA<FutureDate>()),
    );
    expect((await repo.watchAll().first).single.start, const Day(2026, 12, 7));
  });
  test('replaceAllFromDays leaves a fresh run ending today open', () async {
    await repo.replaceAllFromDays({
      const Day(2026, 12, 7),
      const Day(2026, 12, 8),
      const Day(2026, 12, 9),
    }, today: today);
    expect(await all(), [const Period(id: 1, start: Day(2026, 12, 7))]);
  });
  test('replaceAllFromDays keeps a period ended today closed', () async {
    final p = await repo.startPeriod(const Day(2026, 12, 5), today: today);
    await repo.endPeriod(p.id!, today, today: today);
    await repo.replaceAllFromDays({
      for (var i = 5; i <= 9; i++) Day(2026, 12, i),
    }, today: today);
    final stored = (await all()).single;
    expect((stored.start, stored.end), (const Day(2026, 12, 5), today));
  });
}
