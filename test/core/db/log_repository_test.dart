import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/db/database.dart';
import 'package:ritem/core/db/log_repository.dart';
import 'package:ritem/core/model/log_category.dart';

void main() {
  const today = Day(2026, 12, 9);
  late AppDatabase db;
  late LogRepository logs;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    logs = LogRepository(db);
  });
  tearDown(() => db.close());

  Future<Map<LogCategory, List<String>>> dayMap([Day day = today]) =>
      logs.watchDay(day).first;

  test('single-kind toggle replaces value', () async {
    await logs.toggle(today, LogCategory.flow, 'light');
    await logs.toggle(today, LogCategory.flow, 'heavy');
    expect((await dayMap())[LogCategory.flow], ['heavy']);
    await logs.toggle(today, LogCategory.flow, 'heavy');
    expect((await dayMap())[LogCategory.flow], isNull);
  });

  test('multi-kind toggle adds and removes', () async {
    await logs.toggle(today, LogCategory.pain, 'cramps');
    await logs.toggle(today, LogCategory.pain, 'back');
    expect(
      (await dayMap())[LogCategory.pain],
      unorderedEquals(['cramps', 'back']),
    );
    await logs.toggle(today, LogCategory.pain, 'cramps');
    expect((await dayMap())[LogCategory.pain], ['back']);
  });

  test('toggle rejects unknown values and non-choice categories', () async {
    expect(
      () => logs.toggle(today, LogCategory.flow, 'torrential'),
      throwsArgumentError,
    );
    expect(
      () => logs.toggle(today, LogCategory.temperature, '36.6'),
      throwsArgumentError,
    );
    expect(
      () => logs.toggle(today, LogCategory.notes, 'hi'),
      throwsArgumentError,
    );
  });

  test('temperature bounds', () async {
    expect(() => logs.setTemperature(today, 33.9), throwsArgumentError);
    expect(() => logs.setTemperature(today, 42.1), throwsArgumentError);
    expect(() => logs.setTemperature(today, double.nan), throwsArgumentError);
    await logs.setTemperature(today, 36.55);
    expect((await dayMap())[LogCategory.temperature], ['36.55']);
  });

  test('temperature replaces and null clears', () async {
    await logs.setTemperature(today, 36.5);
    await logs.setTemperature(today, 37.1);
    expect((await dayMap())[LogCategory.temperature], ['37.10']);
    await logs.setTemperature(today, null);
    expect((await dayMap())[LogCategory.temperature], isNull);
  });

  test('note is a single row; empty clears', () async {
    await logs.setNote(today, 'prvi');
    await logs.setNote(today, 'drugi zapis');
    expect((await dayMap())[LogCategory.notes], ['drugi zapis']);
    await logs.setNote(today, '   ');
    expect((await dayMap())[LogCategory.notes], isNull);
    await logs.setNote(today, 'x');
    await logs.setNote(today, null);
    expect((await dayMap())[LogCategory.notes], isNull);
  });

  test(
    'days are independent; watchDaysWithEntries lists logged days',
    () async {
      const yesterday = Day(2026, 12, 8);
      await logs.toggle(yesterday, LogCategory.mood, 'calm');
      await logs.toggle(today, LogCategory.pain, 'back');
      await logs.toggle(today, LogCategory.mood, 'happy');
      expect((await dayMap(yesterday)).keys, [LogCategory.mood]);
      expect(await logs.watchDaysWithEntries().first, {yesterday, today});
      await logs.toggle(yesterday, LogCategory.mood, 'calm');
      expect(await logs.watchDaysWithEntries().first, {today});
    },
  );

  test('watchDaysWithCategory lists only days with that category', () async {
    const other = Day(2026, 12, 8);
    await logs.toggle(today, LogCategory.sex, 'protected');
    await logs.toggle(other, LogCategory.pain, 'cramps');
    expect(await logs.watchDaysWithCategory(LogCategory.sex).first, {today});
    await logs.toggle(today, LogCategory.sex, 'protected');
    expect(await logs.watchDaysWithCategory(LogCategory.sex).first, isEmpty);
  });

  test('watchAll returns all records ordered by day', () async {
    const yesterday = Day(2026, 12, 8);
    await logs.toggle(today, LogCategory.pain, 'back');
    await logs.toggle(yesterday, LogCategory.mood, 'calm');
    await logs.setNote(yesterday, 'x');
    final all = await logs.watchAll().first;
    expect(all.length, 3);
    expect(all.map((r) => r.day).toList(), [yesterday, yesterday, today]);
  });
}
