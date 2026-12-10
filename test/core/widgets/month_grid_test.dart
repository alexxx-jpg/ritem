import 'package:flutter_test/flutter_test.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/theme/theme.dart';
import 'package:ritem/core/widgets/month_grid.dart';

Future<void> _pump(WidgetTester t, Widget child) async {
  await t.runAsync(() => initializeDateFormatting('sl'));
  await t.pumpWidget(
    MaterialApp(
      theme: buildTheme(Brightness.dark),
      locale: const Locale('sl'),
      supportedLocales: const [Locale('sl')],
      localizationsDelegates: GlobalMaterialLocalizations.delegates,
      home: Scaffold(body: child),
    ),
  );
}

void main() {
  testWidgets('grid builds only days of the month, Monday first', (t) async {
    await _pump(
      t,
      MonthGrid(
        month: const Day(2026, 12, 1),
        cellBuilder: (_, d) => Text('${d.day}', key: Key('c-${d.toIso()}')),
      ),
    );
    for (var d = 1; d <= 31; d++) {
      expect(
        find.byKey(Key('c-2026-12-${d.toString().padLeft(2, '0')}')),
        findsOneWidget,
      );
    }
    expect(find.byKey(const Key('c-2026-11-30')), findsNothing);
    expect(find.byKey(const Key('c-2027-01-01')), findsNothing);
    final first = t.getTopLeft(find.byKey(const Key('c-2026-12-01'))).dx;
    final monday = t.getTopLeft(find.byKey(const Key('c-2026-12-07'))).dx;
    expect(first, greaterThan(monday));
  });

  testWidgets('header shows month title and disabled next', (t) async {
    await _pump(
      t,
      const MonthHeader(month: Day(2026, 12, 9), onPrev: _noop, onNext: null),
    );
    expect(find.text('December 2026'), findsOneWidget);
    expect(
      t.widget<IconButton>(find.byKey(const Key('cal-next'))).onPressed,
      isNull,
    );
    expect(
      t.widget<IconButton>(find.byKey(const Key('cal-prev'))).onPressed,
      isNotNull,
    );
  });
}

void _noop() {}
