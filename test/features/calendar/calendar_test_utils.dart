import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/db/database.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/core/model/user_settings.dart';

import '../../helpers.dart';

/// Zaprte 5-dnevne menstruacije z danimi začetki.
List<Period> closed(List<Day> starts) => [
  for (final d in starts) Period(start: d, end: d.addDays(4)),
];

final done = const UserSettings().copyWith(onboardingDone: true);

/// Zažene aplikacijo in odpre zavihek Koledar.
Future<TestHarness> openCalendar(
  WidgetTester t, {
  UserSettings? settings,
  List<Period> periods = const [],
  List<Override> Function(AppDatabase db)? overrides,
}) async {
  final h = await pumpTestApp(
    t,
    settings: settings ?? done.copyWith(regularity: Regularity.mostly),
    periods: periods,
    overrides: overrides,
  );
  await t.tap(find.text('Koledar'));
  await settle(t);
  return h;
}

/// Tapne celico dneva [d] v prikazanem mesecu.
Future<void> tapDay(WidgetTester t, Day d) async {
  await t.tap(find.byKey(Key('cal-day-${d.toIso()}')));
  await settle(t);
}
