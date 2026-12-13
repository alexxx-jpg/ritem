import 'package:flutter/semantics.dart' show SemanticsAction;
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/clock.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/db/providers.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/core/model/user_settings.dart';
import 'package:ritem/features/calendar/calendar_marks.dart';
import 'package:ritem/features/fun/fun_palette.dart';
import 'package:ritem/features/fun/week_strip.dart';
import 'package:ritem/l10n/app_localizations.dart';
import 'package:ritem/l10n/app_locale.dart';

import '../../helpers.dart';

const _mon = Day(2026, 12, 7);

Future<void> _pump(
  WidgetTester t, {
  required void Function(Day) onOpen,
  Map<Day, DayMarks>? marks,
  List<Period> periods = const [],
}) async {
  await t.runAsync(() => initializeDateFormatting('sl'));
  await t.pumpWidget(
    ProviderScope(
      overrides: <Override>[
        clockProvider.overrideWithValue(FakeClock(DateTime(2026, 12, 9, 20))),
        periodsProvider.overrideWith((ref) => Stream.value(periods)),
        settingsProvider.overrideWith(
          (ref) => Stream.value(const UserSettings()),
        ),
        if (marks != null) weekMarksProvider.overrideWithValue(marks),
      ],
      child: MaterialApp(
        locale: const Locale('sl'),
        localizationsDelegates: const [
          AppLocalizations.delegate,
          ...GlobalMaterialLocalizations.delegates,
        ],
        supportedLocales: kSupportedLocales,
        home: Scaffold(body: WeekStrip(onOpenDay: onOpen)),
      ),
    ),
  );
  await t.pump();
  await t.pump();
}

BoxDecoration _deco(WidgetTester t, Day d) {
  final box = t.widget<DecoratedBox>(
    find.descendant(
      of: find.byKey(Key('week-${d.toIso()}')),
      matching: find.byType(DecoratedBox),
    ),
  );
  return box.decoration as BoxDecoration;
}

void main() {
  testWidgets(
    'week strip marks period, predicted and today; no fertile marks',
    (t) async {
      await _pump(
        t,
        onOpen: (_) {},
        marks: {
          _mon: const DayMarks(period: true),
          _mon.addDays(1): const DayMarks(period: true),
          _mon.addDays(6): const DayMarks(predictedPeriod: true),
          _mon.addDays(3): const DayMarks(fertile: true, ovulation: true),
        },
      );
      final period = _deco(t, _mon).border! as Border;
      expect(period.top.color, FunPalette.coral);
      expect(period.top.width, 2);
      final predicted = _deco(t, _mon.addDays(6)).border! as Border;
      expect(predicted.top.color, FunPalette.coral.withValues(alpha: 0.5));
      expect(_deco(t, _mon.addDays(3)).border, isNull);
      expect(_deco(t, _mon.addDays(4)).border, isNull);
      // Danes (sreda 9. 12.): zapolnjeno.
      expect(_deco(t, _mon.addDays(2)).color, FunPalette.snow);
      expect(_deco(t, _mon.addDays(1)).color, FunPalette.tileBacking);
      expect(find.text('7'), findsOneWidget);
      expect(find.text('13'), findsOneWidget);
    },
  );

  testWidgets('weekMarksProvider covers Monday to Sunday of this week', (
    t,
  ) async {
    await _pump(
      t,
      onOpen: (_) {},
      periods: [Period(start: _mon, end: _mon.addDays(1))],
    );
    final c = ProviderScope.containerOf(t.element(find.byType(WeekStrip)));
    final m = c.read(weekMarksProvider);
    expect(m[_mon]?.period, isTrue);
    expect(m[_mon.addDays(1)]?.period, isTrue);
    expect(m.keys.every((d) => d.isSameOrAfter(_mon)), isTrue);
    expect(m.keys.every((d) => d.isSameOrBefore(_mon.addDays(6))), isTrue);
  });

  testWidgets('tapping past/today opens, future does nothing', (t) async {
    final opened = <Day>[];
    await _pump(t, onOpen: opened.add, marks: const {});
    await t.tap(find.byKey(const Key('week-2026-12-08')));
    await t.tap(find.byKey(const Key('week-2026-12-09')));
    await t.tap(find.byKey(const Key('week-2026-12-10')));
    expect(opened, [_mon.addDays(1), _mon.addDays(2)]);
  });

  testWidgets('semantics labels include date and state', (t) async {
    final handle = t.ensureSemantics();
    await _pump(
      t,
      onOpen: (_) {},
      marks: {
        _mon: const DayMarks(period: true),
        _mon.addDays(6): const DayMarks(predictedPeriod: true),
      },
    );
    expect(
      find.bySemanticsLabel(RegExp('ponedeljek, 7. december.*Menstruacija')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('sreda, 9. december.*danes')),
      findsOneWidget,
    );
    expect(
      find.bySemanticsLabel(RegExp('nedelja, 13. december.*Napovedana')),
      findsOneWidget,
    );
    final past = t.getSemantics(find.byKey(const Key('week-2026-12-08')));
    expect(past.flagsCollection.isButton, isTrue);
    expect(past.getSemanticsData().hasAction(SemanticsAction.tap), isTrue);
    final future = t.getSemantics(find.byKey(const Key('week-2026-12-10')));
    expect(future.flagsCollection.isButton, isFalse);
    handle.dispose();
  });
}
