import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/prediction/cycle_status.dart';
import 'package:ritem/features/today/status_text.dart';
import 'package:ritem/l10n/app_localizations.dart';

void main() {
  setUpAll(() async {
    await initializeDateFormatting('sl');
    await initializeDateFormatting('en');
  });

  test('predicted day itself reads "today", not "in 0 days"', () {
    const s = Upcoming(
      cycleDay: 28,
      expectedCycleLength: 28,
      next: DatePrediction(Day(2026, 12, 9), 0),
      phase: CyclePhase.luteal,
    );
    final sl = describeStatus(
      s,
      lookupAppLocalizations(const Locale('sl')),
      'sl',
    );
    expect(sl, (
      headline: 'Menstruacija je pričakovana danes',
      accentPart: 'danes',
      chip: 'Lutealna faza',
    ));
    expect(sl.headline, contains(sl.accentPart!));
    final en = describeStatus(
      s,
      lookupAppLocalizations(const Locale('en')),
      'en',
    );
    expect(en.headline, 'Period expected today');
    expect(en.accentPart, 'today');
    expect(en.headline, contains(en.accentPart!));
  });

  test('describeStatus covers every status type', () {
    final l = lookupAppLocalizations(const Locale('sl'));
    expect(
      describeStatus(const NoData(), l, 'sl').headline,
      'Zabeleži, ko se menstruacija začne',
    );
    expect(
      describeStatus(
        const Upcoming(
          cycleDay: 12,
          expectedCycleLength: 28,
          next: DatePrediction(Day(2026, 12, 26), 17),
          phase: CyclePhase.follicular,
        ),
        l,
        'sl',
      ),
      (
        headline: 'Menstruacija čez 17 dni',
        accentPart: '17 dni',
        chip: 'Folikularna faza',
      ),
    );
    expect(
      describeStatus(
        const Upcoming(
          cycleDay: 30,
          expectedCycleLength: 32,
          next: RangePrediction(
            Day(2026, 12, 4),
            Day(2026, 12, 20),
            rough: false,
          ),
        ),
        l,
        'sl',
      ).headline,
      'Menstruacija pričakovana med 4. 12. in 20. 12.',
    );
    expect(
      describeStatus(
        const InPeriod(dayOfPeriod: 3, cycleDay: 3, expectedCycleLength: 28),
        l,
        'sl',
      ).headline,
      '3. dan menstruacije',
    );
    expect(
      describeStatus(const Late(daysLate: 2, cycleDay: 31), l, 'sl').headline,
      'Menstruacija zamuja 2 dneva',
    );
  });

  test('describeStatus: remaining states and details', () {
    final l = lookupAppLocalizations(const Locale('sl'));
    expect(
      describeStatus(const PostpartumWaiting(), l, 'sl').headline,
      'Beleži, ko se menstruacija vrne',
    );
    final off = describeStatus(const PredictionsOff(cycleDay: 9), l, 'sl');
    expect(off.headline, isEmpty);
    expect(off.chip, isNull);
    expect(
      describeStatus(
        const InPeriod(dayOfPeriod: 3, cycleDay: 3, expectedCycleLength: 28),
        l,
        'sl',
      ).chip,
      'Menstruacija',
    );
    expect(
      describeStatus(
        const Upcoming(
          cycleDay: 30,
          expectedCycleLength: 32,
          next: RangePrediction(
            Day(2026, 12, 4),
            Day(2026, 12, 20),
            rough: true,
          ),
        ),
        l,
        'sl',
      ).headline,
      'Menstruacija pričakovana med 4. 12. in 20. 12. · groba ocena',
    );
    expect(
      describeStatus(
        const Upcoming(
          cycleDay: 27,
          expectedCycleLength: 28,
          next: DatePrediction(Day(2026, 12, 10), 1),
          phase: CyclePhase.luteal,
        ),
        l,
        'sl',
      ),
      (
        headline: 'Menstruacija čez 1 dan',
        accentPart: '1 dan',
        chip: 'Lutealna faza',
      ),
    );
    final late = describeStatus(const Late(daysLate: 2, cycleDay: 31), l, 'sl');
    expect(late.accentPart, isNull);
  });

  test('describeStatus in English uses MMM d for ranges', () {
    final l = lookupAppLocalizations(const Locale('en'));
    expect(
      describeStatus(
        const Upcoming(
          cycleDay: 30,
          expectedCycleLength: 32,
          next: RangePrediction(
            Day(2026, 12, 4),
            Day(2026, 12, 20),
            rough: false,
          ),
        ),
        l,
        'en',
      ).headline,
      'Period expected between Dec 4 and Dec 20',
    );
  });
}
