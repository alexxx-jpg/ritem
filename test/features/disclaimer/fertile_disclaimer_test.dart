import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/features/shell/home_shell.dart';

import '../../helpers.dart';
import '../calendar/calendar_test_utils.dart';

Finder razumem() => find.text('Razumem', skipOffstage: false);

void main() {
  testWidgets('switching to Calendar while the Today sheet is open shows no '
      'second sheet', (t) async {
    final h = await pumpTestApp(
      t,
      settings: done.copyWith(regularity: Regularity.mostly),
      periods: [const Period(start: Day(2026, 11, 28), end: Day(2026, 12, 2))],
    );
    expect(find.text('Ocena ovulacije'), findsOneWidget);
    expect(razumem(), findsOneWidget);

    // List prekrije zavihke, zato zavihek zamenjamo neposredno prek lupine.
    t.widget<HomeShell>(find.byType(HomeShell)).shell.goBranch(1);
    await settle(t);
    expect(find.text('December 2026'), findsOneWidget);
    expect(razumem(), findsOneWidget);

    await t.tap(find.text('Razumem'));
    await settle(t);
    expect(razumem(), findsNothing);
    expect((await t.runAsync(h.settings.load))!.fertileDisclaimerSeen, isTrue);

    t.widget<HomeShell>(find.byType(HomeShell)).shell.goBranch(0);
    await settle(t);
    expect(razumem(), findsNothing);
    t.widget<HomeShell>(find.byType(HomeShell)).shell.goBranch(1);
    await settle(t);
    expect(razumem(), findsNothing);
  });

  testWidgets('the sheet covers the tab bar', (t) async {
    await pumpTestApp(
      t,
      settings: done.copyWith(regularity: Regularity.mostly),
      periods: [const Period(start: Day(2026, 11, 28), end: Day(2026, 12, 2))],
    );
    expect(razumem(), findsOneWidget);
    final sheetNavigator = Navigator.of(t.element(find.text('Razumem')));
    final rootNavigator = Navigator.of(
      t.element(find.byType(HomeShell)),
      rootNavigator: true,
    );
    expect(sheetNavigator, same(rootNavigator));
  });

  testWidgets('Calendar opened with the disclaimer already seen shows none', (
    t,
  ) async {
    await openCalendar(
      t,
      settings: done.copyWith(
        regularity: Regularity.mostly,
        fertileDisclaimerSeen: true,
      ),
      periods: closed(const [
        Day(2026, 8, 1),
        Day(2026, 8, 29),
        Day(2026, 9, 27),
        Day(2026, 10, 25),
        Day(2026, 11, 22),
      ]),
    );
    expect(find.text('Ocena plodnih dni'), findsOneWidget);
    expect(razumem(), findsNothing);
  });
}
