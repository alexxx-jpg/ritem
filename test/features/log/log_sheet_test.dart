import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/core/model/user_settings.dart';
import 'package:ritem/l10n/date_format.dart';

import '../../helpers.dart';

/// Odpre aplikacijo na zaslonu Danes in tapne »Zabeleži dan«.
Future<TestHarness> openSheet(
  WidgetTester t, {
  required Set<LogCategory> categories,
  List<Period> periods = const [],
}) async {
  final h = await pumpTestApp(
    t,
    settings: UserSettings(onboardingDone: true, categories: categories),
    periods: periods,
  );
  await t.tap(find.text('Zabeleži dan'));
  await settle(t);
  return h;
}

Future<Map<LogCategory, List<String>>> logsOf(WidgetTester t, TestHarness h) =>
    t.runAsync(() => h.logs.watchDay(h.today).first).then((v) => v!);

Future<List<Period>> periodsOf(WidgetTester t, TestHarness h) =>
    t.runAsync(() => h.periods.watchAll().first).then((v) => v!);

/// Zapre list s tapom na pregrado nad njim.
Future<void> closeSheet(WidgetTester t) async {
  await t.tapAt(const Offset(20, 20));
  await settle(t);
}

void main() {
  testWidgets('only selected categories are shown', (t) async {
    await openSheet(t, categories: {LogCategory.flow, LogCategory.mood});
    expect(find.text('sreda, 9. december'), findsNWidgets(2));
    expect(find.text('Pretok'), findsOneWidget);
    expect(find.text('Razpoloženje'), findsOneWidget);
    expect(find.text('Bolečine'), findsNothing);
    expect(find.text('Opombe'), findsOneWidget);
  });

  testWidgets('one tap saves a value', (t) async {
    final h = await openSheet(t, categories: {LogCategory.flow});
    await t.tap(find.text('Srednji'));
    await settle(t);
    expect((await logsOf(t, h))[LogCategory.flow], ['medium']);
    expect(find.byIcon(Icons.check), findsOneWidget);
  });

  testWidgets(
    'heavy flow outside a period offers start, does not auto-create',
    (t) async {
      final h = await openSheet(t, categories: {LogCategory.flow}, periods: []);
      await t.tap(find.text('Močan'));
      await settle(t);
      expect(find.text('Označi kot začetek menstruacije?'), findsOneWidget);
      expect(await periodsOf(t, h), isEmpty);
      await t.tap(find.byKey(const Key('mark-period-start')));
      await settle(t);
      expect((await periodsOf(t, h)).single.start, h.today);
      expect(find.text('Označi kot začetek menstruacije?'), findsNothing);
    },
  );

  testWidgets('heavy flow inside an open period does not offer start', (
    t,
  ) async {
    await openSheet(
      t,
      categories: {LogCategory.flow},
      periods: [const Period(start: Day(2026, 12, 7))],
    );
    await t.tap(find.text('Močan'));
    await settle(t);
    expect(find.text('Označi kot začetek menstruacije?'), findsNothing);
  });

  testWidgets('spotting does not offer period start', (t) async {
    final h = await openSheet(t, categories: {LogCategory.flow}, periods: []);
    await t.tap(find.text('Madeži'));
    await settle(t);
    expect((await logsOf(t, h))[LogCategory.flow], ['spotting']);
    expect(find.text('Označi kot začetek menstruacije?'), findsNothing);
    expect(find.byKey(const Key('mark-period-start')), findsNothing);
  });

  testWidgets('temperature accepts comma and rejects out of range', (t) async {
    final h = await openSheet(t, categories: {LogCategory.temperature});
    final field = find.byKey(const Key('temperature-field'));

    await t.enterText(field, '36,55');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect((await logsOf(t, h))[LogCategory.temperature], ['36.55']);

    await t.enterText(field, '45');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(find.text('Vnesi temperaturo med 34,0 in 42,0 °C.'), findsOneWidget);
    expect((await logsOf(t, h))[LogCategory.temperature], ['36.55']);

    await t.enterText(field, 'abc');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(find.text('Vnesi temperaturo med 34,0 in 42,0 °C.'), findsOneWidget);
    expect((await logsOf(t, h))[LogCategory.temperature], ['36.55']);

    await t.enterText(field, '36.7');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect(find.text('Vnesi temperaturo med 34,0 in 42,0 °C.'), findsNothing);
    expect((await logsOf(t, h))[LogCategory.temperature], ['36.70']);

    await t.enterText(field, '');
    await t.testTextInput.receiveAction(TextInputAction.done);
    await settle(t);
    expect((await logsOf(t, h))[LogCategory.temperature], isNull);
  });

  testWidgets('summary on Today reflects logged values', (t) async {
    await openSheet(t, categories: {LogCategory.flow, LogCategory.pain});
    await t.tap(find.text('Krči'));
    await settle(t);
    await t.tap(find.text('Srednji'));
    await settle(t);
    await closeSheet(t);
    expect(find.text('Pretok'), findsNothing);
    expect(find.text('Srednji · Krči'), findsOneWidget);
  });

  testWidgets('note is saved after debounce and on close', (t) async {
    final h = await openSheet(t, categories: {LogCategory.flow});
    final notes = find.byKey(const Key('notes-field'));
    await t.ensureVisible(notes);
    await t.enterText(notes, 'Dolg dan');
    await t.pump(const Duration(milliseconds: 600));
    await settle(t);
    expect((await logsOf(t, h))[LogCategory.notes], ['Dolg dan']);

    // Zapri prej, kot poteče zamik: shrani se ob zaprtju.
    await t.enterText(notes, 'Dolg dan, utrujena');
    await t.tapAt(const Offset(20, 20));
    await t.pump();
    await t.pump(const Duration(milliseconds: 400));
    expect(notes, findsNothing);
    // Brez premikanja lažne ure (zamik ne poteče), le prava asinhronost za drift.
    for (var i = 0; i < 3; i++) {
      await t.runAsync(
        () => Future<void>.delayed(const Duration(milliseconds: 20)),
      );
      await t.pump();
    }
    expect((await logsOf(t, h))[LogCategory.notes], ['Dolg dan, utrujena']);
  });

  test('long date header follows the locale', () {
    expect(longDateFormatPattern('sl'), 'EEEE, d. MMMM');
    expect(longDateFormatPattern('en'), 'EEEE, MMMM d');
  });
}
