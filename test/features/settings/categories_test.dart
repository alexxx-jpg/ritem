import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/core/model/user_settings.dart';
import 'package:ritem/core/widgets/category_chip.dart';

import '../../helpers.dart';

Future<TestHarness> openCategories(WidgetTester t) async {
  t.view.physicalSize = const Size(1080, 3600);
  t.view.devicePixelRatio = 3;
  addTearDown(t.view.reset);
  final h = await pumpTestApp(
    t,
    settings: const UserSettings(onboardingDone: true),
  );
  await t.tap(find.text('Nastavitve'));
  await settle(t);
  await t.tap(find.byKey(const Key('set-categories')));
  await settle(t);
  return h;
}

Future<UserSettings> current(WidgetTester t, TestHarness h) async =>
    (await t.runAsync(() => h.settings.load()))!;

void main() {
  testWidgets('chips follow enum order and show the selection', (t) async {
    await openCategories(t);
    final chips = t
        .widgetList<CategoryChip>(find.byType(CategoryChip))
        .map((c) => (c.key! as ValueKey<String>).value)
        .toList();
    expect(chips, [
      for (final c in LogCategory.values)
        if (c != LogCategory.notes) 'chip-${c.name}',
    ]);
    CategoryChip chip(String name) =>
        t.widget<CategoryChip>(find.byKey(Key('chip-$name')));
    expect(chip('pain').selected, isTrue);
    expect(chip('skin').selected, isFalse);
    expect(find.text('Pretok je vedno vklopljen.'), findsOneWidget);
  });

  testWidgets('turning on skin shows it in the day log', (t) async {
    final h = await openCategories(t);
    await t.tap(find.byKey(const Key('chip-skin')));
    await settle(t);
    expect((await current(t, h)).categories, contains(LogCategory.skin));
    expect(
      t.widget<CategoryChip>(find.byKey(const Key('chip-skin'))).selected,
      isTrue,
    );

    await t.tap(find.text('Danes'));
    await settle(t);
    await t.tap(find.text('Zabeleži dan'));
    await settle(t);
    expect(find.text('Koža'), findsOneWidget);
  });

  testWidgets('turning off a category saves immediately', (t) async {
    final h = await openCategories(t);
    await t.tap(find.byKey(const Key('chip-pain')));
    await settle(t);
    expect((await current(t, h)).categories, {
      LogCategory.flow,
      LogCategory.mood,
    });
  });

  testWidgets('flow chip is disabled and stays selected', (t) async {
    final h = await openCategories(t);
    final flow = t.widget<CategoryChip>(find.byKey(const Key('chip-flow')));
    expect(flow.selected, isTrue);
    expect(flow.onTap, isNull);
    await t.tap(find.byKey(const Key('chip-flow')));
    await settle(t);
    expect((await current(t, h)).categories, contains(LogCategory.flow));
  });
}
