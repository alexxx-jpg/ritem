import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/model/user_settings.dart';
import 'package:ritem/features/reminders/reminder_plan.dart';

import '../../helpers.dart';

const _done = UserSettings(onboardingDone: true);

Future<TestHarness> openReminders(
  WidgetTester t, {
  UserSettings settings = _done,
  bool granted = true,
  double textScale = 1,
}) async {
  t.view.physicalSize = const Size(1080, 2340);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  if (textScale != 1) {
    t.platformDispatcher.textScaleFactorTestValue = textScale;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
  }
  final h = await pumpTestApp(t, settings: settings);
  h.reminders.permissionGranted = granted;
  await t.tap(find.text('Nastavitve'));
  await settle(t);
  await t.ensureVisible(find.byKey(const Key('set-reminders')));
  await t.pumpAndSettle();
  await t.tap(find.byKey(const Key('set-reminders')));
  await settle(t);
  return h;
}

Future<UserSettings> current(WidgetTester t, TestHarness h) async =>
    (await t.runAsync(() => h.settings.load()))!;

void main() {
  testWidgets('enabling daily reminder asks permission and schedules id 2', (
    t,
  ) async {
    final h = await openReminders(t);
    await t.tap(find.byKey(const Key('rem-daily')));
    await settle(t);
    expect((await current(t, h)).dailyReminder, isTrue);
    expect(h.reminders.permissionRequests, 1);
    expect(h.reminders.current.map((r) => r.id), contains(kDailyReminderId));
  });

  testWidgets('denied permission keeps the switch off and shows a snackbar', (
    t,
  ) async {
    final h = await openReminders(t, granted: false);
    await t.tap(find.byKey(const Key('rem-daily')));
    await settle(t);
    expect((await current(t, h)).dailyReminder, isFalse);
    expect(
      find.text('Obvestila so izklopljena v nastavitvah telefona.'),
      findsOneWidget,
    );
    expect(
      t
          .widget<Switch>(
            find.descendant(
              of: find.byKey(const Key('rem-daily')),
              matching: find.byType(Switch),
            ),
          )
          .value,
      isFalse,
    );
  });

  testWidgets('time picker input 07:30 saves 450 and reschedules', (t) async {
    final h = await openReminders(
      t,
      settings: _done.copyWith(dailyReminder: true),
    );
    expect(find.text('20:00'), findsOneWidget);
    await t.tap(find.byKey(const Key('rem-daily-time')));
    await t.pumpAndSettle();
    // Preklop na vnos s tipkovnico (ikona s tipkovnico v pogovornem oknu).
    await t.tap(find.byIcon(Icons.keyboard_outlined));
    await t.pumpAndSettle();
    final fields = find.byType(TextField);
    await t.enterText(fields.at(0), '07');
    await t.enterText(fields.at(1), '30');
    await t.tap(find.text('V REDU'));
    await settle(t);
    expect((await current(t, h)).dailyReminderMinutes, 450);
    expect(
      h.reminders.current.singleWhere((r) => r.id == kDailyReminderId).when,
      const DailyAt(450),
    );
    expect(find.text('07:30'), findsOneWidget);
  });

  testWidgets('days before stepper changes periodReminderDays', (t) async {
    final h = await openReminders(t);
    await t.tap(
      find.descendant(
        of: find.byKey(const Key('rem-period-days')),
        matching: find.byIcon(Icons.add),
      ),
    );
    await settle(t);
    expect((await current(t, h)).periodReminderDays, 3);
  });

  testWidgets('descriptive switch changes the preview', (t) async {
    final h = await openReminders(t);
    expect(find.text('Primer: Ritem — Nov dan je tu.'), findsOneWidget);
    await t.tap(find.byKey(const Key('rem-descriptive')));
    await settle(t);
    expect(
      find.text(
        'Primer: Ritem — Kako je bil tvoj dan? Zabeleži ga v nekaj dotikih.',
      ),
      findsOneWidget,
    );
    expect((await current(t, h)).descriptiveReminders, isTrue);
    expect(h.reminders.permissionRequests, 0);
  });

  testWidgets('large text scale does not throw', (t) async {
    await openReminders(
      t,
      settings: _done.copyWith(dailyReminder: true, pillReminder: true),
      textScale: 2,
    );
    expect(t.takeException(), isNull);
  });
}
