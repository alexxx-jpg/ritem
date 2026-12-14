import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/db/database.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/user_settings.dart';
import 'package:ritem/features/fun/raccoon/raccoon_frames.dart';

import '../../fakes/fake_raccoon_frames.dart';
import '../../helpers.dart';

Future<TestHarness> openSettings(
  WidgetTester t, {
  UserSettings settings = const UserSettings(onboardingDone: true),
  bool tall = true,
  List<Override> Function(AppDatabase db)? overrides,
}) async {
  if (tall) {
    t.view.physicalSize = const Size(1080, 3600);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
  }
  final h = await pumpTestApp(t, settings: settings, overrides: overrides);
  await t.tap(find.text('Nastavitve'));
  await settle(t);
  return h;
}

Future<UserSettings> current(WidgetTester t, TestHarness h) async =>
    (await t.runAsync(() => h.settings.load()))!;

void main() {
  testWidgets('shows all sections and the data sentence', (t) async {
    await openSettings(t);
    for (final s in [
      'Ti',
      'Opomniki in zasebnost',
      'Videz',
      'Podatki',
      'Več',
    ]) {
      expect(find.text(s), findsWidgets, reason: s);
    }
    for (final k in [
      'set-profile',
      'set-categories',
      'set-reminders',
      'set-lock',
      'set-theme',
      'set-language',
      'set-info',
      'set-about',
    ]) {
      expect(
        find.byKey(Key(k), skipOffstage: false),
        findsOneWidget,
        reason: k,
      );
    }
    expect(
      find.text(
        'Podatki so samo na tem telefonu. Pred menjavo telefona jih izvozi.',
      ),
      findsOneWidget,
    );
    expect(find.text('Brez imena · Spremljam svoj cikel'), findsOneWidget);
    expect(find.text('3 kategorije'), findsOneWidget);
    expect(find.text('Izklopljen'), findsOneWidget);
  });

  testWidgets('theme choice is saved and applied', (t) async {
    final h = await openSettings(t);
    await t.tap(find.byKey(const Key('set-theme')));
    await t.pumpAndSettle();
    await t.tap(find.text('Svetel'));
    await settle(t);
    expect((await current(t, h)).theme, ThemePref.light);
    final ctx = t.element(find.byKey(const Key('set-theme')));
    expect(Theme.of(ctx).brightness, Brightness.light);
  });

  testWidgets('settings: Slog shows current style and switches to Classic', (
    t,
  ) async {
    // Danes v slogu Fun: brez »zmanjšaj gibanje« zanka rakunčka in sneg
    // tečeta ves čas in pumpAndSettle se ne konča.
    t.platformDispatcher.accessibilityFeaturesTestValue =
        const FakeAccessibilityFeatures(disableAnimations: true);
    addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
    final h = await openSettings(
      t,
      settings: const UserSettings(
        onboardingDone: true,
        style: VisualStyle.fun,
      ),
      overrides: (_) => [
        raccoonFramesProvider.overrideWithValue(FakeRaccoonFrames()),
      ],
    );
    expect(
      find.descendant(
        of: find.byKey(const Key('set-style')),
        matching: find.text('Fun'),
      ),
      findsOneWidget,
    );
    await t.tap(find.byKey(const Key('set-style')));
    await t.pumpAndSettle();
    expect(find.text('Classic'), findsOneWidget);
    expect(find.text('Miren videz'), findsOneWidget);
    expect(find.text('Z rakunčkom'), findsOneWidget);
    await t.tap(find.text('Classic'));
    await settle(t);
    expect((await current(t, h)).style, VisualStyle.classic);
    expect(
      find.descendant(
        of: find.byKey(const Key('set-style')),
        matching: find.text('Classic'),
      ),
      findsOneWidget,
    );
  });

  testWidgets('language choice switches the UI and back to system', (t) async {
    final h = await openSettings(t);
    await t.tap(find.byKey(const Key('set-language')));
    await t.pumpAndSettle();
    await t.tap(find.text('English'));
    await settle(t);
    expect((await current(t, h)).localeCode, 'en');
    expect(find.text('Settings'), findsWidgets);
    await t.tap(find.byKey(const Key('set-language')));
    await t.pumpAndSettle();
    await t.tap(find.text('System default'));
    await settle(t);
    expect((await current(t, h)).localeCode, isNull);
    expect(find.text('Nastavitve'), findsWidgets);
  });

  testWidgets('no exceptions with textScaler 2.0 on a phone', (t) async {
    t.view.physicalSize = const Size(1080, 2340);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    t.platformDispatcher.textScaleFactorTestValue = 2.0;
    addTearDown(t.platformDispatcher.clearTextScaleFactorTestValue);
    await openSettings(t, tall: false);
    await t.drag(find.byType(ListView), const Offset(0, -2000));
    await t.pumpAndSettle();
    expect(t.takeException(), isNull);
  });
}
