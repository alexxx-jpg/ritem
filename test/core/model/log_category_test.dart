import 'package:flutter/foundation.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/core/model/user_settings.dart';

void main() {
  test('defaults never include sex', () {
    for (final m in LifeMode.values) {
      expect(defaultCategoriesFor(m), isNot(contains(LogCategory.sex)));
      expect(
        defaultCategoriesFor(m),
        containsAll([LogCategory.flow, LogCategory.pain, LogCategory.mood]),
      );
    }
  });
  test('perimenopause suggests hot flashes and sleep', () {
    expect(
      defaultCategoriesFor(LifeMode.perimenopause),
      containsAll([LogCategory.hotFlashes, LogCategory.sleep]),
    );
    expect(
      defaultCategoriesFor(LifeMode.perimenopause),
      contains(LogCategory.nightSweats),
    );
  });
  test('conceiving suggests tests', () {
    expect(
      defaultCategoriesFor(LifeMode.conceiving),
      containsAll([LogCategory.ovulationTest, LogCategory.pregnancyTest]),
    );
  });
  test('flow values in order', () {
    expect(LogCategory.flow.options, ['spotting', 'light', 'medium', 'heavy']);
    expect(LogCategory.flow.kind, LogCategoryKind.single);
  });
  test('catalog kinds', () {
    expect(LogCategory.temperature.kind, LogCategoryKind.temperature);
    expect(LogCategory.temperature.options, isEmpty);
    expect(LogCategory.notes.kind, LogCategoryKind.text);
    expect(LogCategory.discharge.options.last, 'eggWhite');
    expect(LogCategory.nightSweats.options, ['present']);
    expect(kMinTemperature, 34.0);
    expect(kMaxTemperature, 42.0);
  });

  group('UserSettings', () {
    test('defaults', () {
      const s = UserSettings();
      expect(s.mode, LifeMode.tracking);
      expect(s.cycleLength, 28);
      expect(s.periodLength, 5);
      expect(s.regularity, Regularity.unknown);
      expect(s.showPredictions, isTrue);
      expect(s.onboardingDone, isFalse);
      expect(s.periodReminder, isTrue);
      expect(s.theme, ThemePref.dark);
      expect(s.fertileDisclaimerSeen, isFalse);
      expect(s.name, isNull);
    });
    test('default categories equal tracking defaults', () {
      expect(
        setEquals(
          const UserSettings().categories,
          defaultCategoriesFor(LifeMode.tracking),
        ),
        isTrue,
      );
    });
    test('equality is order-independent for categories', () {
      final a = const UserSettings(
        categories: {LogCategory.flow, LogCategory.mood},
      );
      final b = const UserSettings(
        categories: {LogCategory.mood, LogCategory.flow},
      );
      expect(a, b);
      expect(a.hashCode, b.hashCode);
      expect(a, isNot(a.copyWith(cycleLength: 30)));
    });
    test('copyWith can clear nullable fields', () {
      final s = const UserSettings(
        name: 'A',
        birthDate: Day(1990, 1, 1),
        localeCode: 'sl',
      );
      expect(s.copyWith(cycleLength: 30).name, 'A');
      final c = s.copyWith(name: null, birthDate: null, localeCode: null);
      expect(c.name, isNull);
      expect(c.birthDate, isNull);
      expect(c.localeCode, isNull);
      expect(c.cycleLength, 28);
    });
    test('range asserts', () {
      expect(() => UserSettings(cycleLength: 14), throwsAssertionError);
      expect(() => UserSettings(cycleLength: 91), throwsAssertionError);
      expect(() => UserSettings(periodLength: 0), throwsAssertionError);
      expect(() => UserSettings(periodLength: 15), throwsAssertionError);
      expect(
        const UserSettings(cycleLength: 15, periodLength: 14).cycleLength,
        15,
      );
    });
  });
}
