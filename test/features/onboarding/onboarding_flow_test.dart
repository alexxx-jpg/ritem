import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/db/providers.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/core/widgets/category_chip.dart';

import '../../helpers.dart';
import 'reduce_motion.dart';

/// Testna aplikacija s privzetimi (nedokončanimi) nastavitvami.
Future<TestHarness> pumpOnboarding(WidgetTester t) => pumpTestApp(t);

extension on TestHarness {
  /// Izbere [day] v koledarju koraka 4 (po potrebi se premakne nazaj po
  /// mesecih).
  Future<void> pickDay(WidgetTester t, Day day) async {
    final cell = find.byKey(Key('day-${day.toIso()}'));
    for (var i = 0; i < 36 && cell.evaluate().isEmpty; i++) {
      final prev = find.byKey(const Key('cal-prev'));
      await t.ensureVisible(prev);
      await t.tap(prev);
      await t.pumpAndSettle();
    }
    await t.ensureVisible(cell);
    await t.pumpAndSettle();
    await t.tap(cell);
    await t.pumpAndSettle();
  }
}

bool chipSelected(WidgetTester t, LogCategory c) =>
    t.widget<CategoryChip>(find.byKey(Key('chip-${c.name}'))).selected;

Future<void> tapText(WidgetTester t, String text) async {
  await t.ensureVisible(find.text(text));
  await t.pumpAndSettle();
  await t.tap(find.text(text));
  await t.pumpAndSettle();
}

const modes = {
  LifeMode.tracking: 'Spremljam svoj cikel',
  LifeMode.conceiving: 'Poskušam zanositi',
  LifeMode.postpartum: 'Po porodu ali dojim',
  LifeMode.perimenopause: 'Perimenopavza',
};

void main() {
  reduceMotionForWizardTests();

  testWidgets('happy path saves settings and last period', (t) async {
    final h = await pumpOnboarding(t);
    await tapText(t, 'Classic');
    await tapText(t, 'Classic');
    await tapText(t, 'Začni');
    await t.enterText(find.byType(TextField), 'Ana');
    await tapText(t, 'Naprej');
    await tapText(t, 'Spremljam svoj cikel');
    await tapText(t, 'Naprej');
    await h.pickDay(t, const Day(2026, 11, 28));
    await tapText(t, 'Naprej');
    await tapText(t, 'Večinoma');
    await tapText(t, 'Naprej');
    await tapText(t, 'Naprej');
    await tapText(t, 'Pripravljeno');
    await settle(t);
    final s = (await t.runAsync(h.settings.load))!;
    expect(s.onboardingDone, isTrue);
    expect(s.name, 'Ana');
    expect(s.regularity, Regularity.mostly);
    final periods = (await t.runAsync(() => h.periods.watchAll().first))!;
    expect(periods.single.start, const Day(2026, 11, 28));
    // Brez izbranega konca in že mimo: zaprta na začetek + 5 − 1.
    expect(periods.single.end, const Day(2026, 12, 2));
    expect(find.text('Dober večer, Ana'), findsOneWidget);
  });

  testWidgets('skipping every step keeps defaults and no period', (t) async {
    final h = await pumpOnboarding(t);
    await tapText(t, 'Classic');
    await tapText(t, 'Classic');
    await tapText(t, 'Začni');
    for (var i = 0; i < 5; i++) {
      await tapText(t, 'Preskoči');
    }
    await tapText(t, 'Pripravljeno');
    await settle(t);
    final s = (await t.runAsync(h.settings.load))!;
    expect(s.onboardingDone, isTrue);
    expect(s.name, isNull);
    expect(s.cycleLength, 28);
    expect(s.periodLength, 5);
    expect(s.categories, {
      LogCategory.flow,
      LogCategory.pain,
      LogCategory.mood,
    });
    expect(await t.runAsync(() => h.periods.watchAll().first), isEmpty);
    expect(find.text('Zabeleži, ko se menstruacija začne'), findsOneWidget);
  });

  testWidgets('finishing with the period reminder on asks for permission', (
    t,
  ) async {
    final h = await pumpOnboarding(t);
    h.reminders.permissionGranted = false; // zavrnitev ne ustavi čarovnika
    await tapText(t, 'Classic');
    await tapText(t, 'Classic');
    await tapText(t, 'Začni');
    for (var i = 0; i < 5; i++) {
      await tapText(t, 'Preskoči');
    }
    await tapText(t, 'Pripravljeno');
    await settle(t);
    expect(h.reminders.permissionRequests, 1);
    final s = (await t.runAsync(h.settings.load))!;
    expect(s.onboardingDone, isTrue);
    expect(s.periodReminder, isTrue);
  });

  testWidgets('finishing with the period reminder off does not ask', (t) async {
    final h = await pumpOnboarding(t);
    await tapText(t, 'Classic');
    await tapText(t, 'Classic');
    await tapText(t, 'Začni');
    for (var i = 0; i < 5; i++) {
      await tapText(t, 'Preskoči');
    }
    await t.tap(find.text('Opomni me pred menstruacijo'));
    await t.pumpAndSettle();
    await tapText(t, 'Pripravljeno');
    await settle(t);
    expect(h.reminders.permissionRequests, 0);
    expect((await t.runAsync(h.settings.load))!.onboardingDone, isTrue);
  });

  testWidgets('failed save shows a generic error and stays in the wizard', (
    t,
  ) async {
    late FailingSettingsRepository failing;
    final h = await pumpTestApp(
      t,
      overrides: (db) => [
        settingsRepositoryProvider.overrideWithValue(
          failing = FailingSettingsRepository(db),
        ),
      ],
    );
    await tapText(t, 'Classic');
    await tapText(t, 'Classic');
    await tapText(t, 'Začni');
    await tapText(t, 'Preskoči');
    await tapText(t, 'Preskoči');
    await h.pickDay(t, const Day(2026, 11, 28));
    await tapText(t, 'Naprej');
    await tapText(t, 'Preskoči');
    await tapText(t, 'Preskoči');
    await tapText(t, 'Pripravljeno');
    await settle(t);
    expect(t.takeException(), isNull);
    expect(find.text('Nekaj ni uspelo. Poskusi znova.'), findsOneWidget);
    expect(find.text('Pripravljeno'), findsOneWidget);
    expect(await t.runAsync(() => h.periods.watchAll().first), isEmpty);

    // Ponovni poskus uspe (brez napake »prekriva«).
    failing.failSave = false;
    await tapText(t, 'Pripravljeno');
    await settle(t);
    final s = (await t.runAsync(h.settings.load))!;
    expect(s.onboardingDone, isTrue);
    final periods = (await t.runAsync(() => h.periods.watchAll().first))!;
    expect(periods.single.start, const Day(2026, 11, 28));
  });

  testWidgets('perimenopause preselects hot flashes and sleep', (t) async {
    final h = await pumpOnboarding(t);
    await tapText(t, 'Classic');
    await tapText(t, 'Classic');
    await tapText(t, 'Začni');
    await tapText(t, 'Preskoči');
    await tapText(t, 'Perimenopavza');
    await tapText(t, 'Naprej');
    await tapText(t, 'Preskoči');
    await tapText(t, 'Preskoči');
    expect(find.text('Kaj želiš beležiti?'), findsOneWidget);
    expect(chipSelected(t, LogCategory.hotFlashes), isTrue);
    expect(chipSelected(t, LogCategory.sleep), isTrue);
    expect(chipSelected(t, LogCategory.flow), isTrue);
    expect(chipSelected(t, LogCategory.sex), isFalse);
    expect(find.byKey(const Key('chip-notes')), findsNothing);
    await tapText(t, 'Naprej');
    await tapText(t, 'Pripravljeno');
    await settle(t);
    final s = (await t.runAsync(h.settings.load))!;
    expect(s.mode, LifeMode.perimenopause);
    expect(s.categories, defaultCategoriesFor(LifeMode.perimenopause));
  });

  testWidgets('postpartum without return skips cycle step and stores birth '
      'date', (t) async {
    final h = await pumpOnboarding(t);
    await tapText(t, 'Classic');
    await tapText(t, 'Classic');
    await tapText(t, 'Začni');
    await tapText(t, 'Preskoči');
    await tapText(t, 'Po porodu ali dojim');
    await tapText(t, 'Naprej');
    expect(find.text('Se je menstruacija že vrnila?'), findsOneWidget);
    await tapText(t, 'Ne');
    expect(find.text('Rodila sem'), findsOneWidget);
    await h.pickDay(t, const Day(2026, 10, 3));
    await tapText(t, 'Naprej');
    expect(find.text('Kakšen je tvoj cikel?'), findsNothing);
    expect(find.text('Kaj želiš beležiti?'), findsOneWidget);
    await tapText(t, 'Naprej');
    await tapText(t, 'Pripravljeno');
    await settle(t);
    final s = (await t.runAsync(h.settings.load))!;
    expect(s.onboardingDone, isTrue);
    expect(s.mode, LifeMode.postpartum);
    expect(s.birthDate, const Day(2026, 10, 3));
    expect(await t.runAsync(() => h.periods.watchAll().first), isEmpty);
    expect(find.text('Beleži, ko se menstruacija vrne'), findsOneWidget);
  });

  testWidgets('welcome step has no skip', (t) async {
    await pumpOnboarding(t);
    expect(find.text('Tvoj cikel, tvoja pravila.'), findsOneWidget);
    expect(find.text('Začni'), findsOneWidget);
    expect(find.text('Preskoči'), findsNothing);
  });

  testWidgets('sex chip is never preselected', (t) async {
    await pumpOnboarding(t);
    await tapText(t, 'Classic');
    await tapText(t, 'Classic');
    await tapText(t, 'Začni');
    await tapText(t, 'Preskoči');
    for (final entry in modes.entries) {
      expect(find.text('Kaj ti je zdaj pomembno?'), findsOneWidget);
      await tapText(t, entry.value);
      await tapText(t, 'Naprej'); // korak 4
      await tapText(t, 'Preskoči'); // korak 5
      await tapText(t, 'Preskoči'); // korak 6
      expect(find.text('Kaj želiš beležiti?'), findsOneWidget);
      expect(chipSelected(t, LogCategory.sex), isFalse, reason: '${entry.key}');
      for (var i = 0; i < 3; i++) {
        await t.tap(find.byType(BackButton));
        await t.pumpAndSettle();
      }
    }
  });
}
