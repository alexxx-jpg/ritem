import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/app.dart';
import 'package:ritem/core/db/providers.dart';
import 'package:ritem/core/model/user_settings.dart';

import '../helpers.dart';
import '../features/onboarding/reduce_motion.dart';

void main() {
  testWidgets('fresh install goes to onboarding', (t) async {
    reduceMotion(t); // korak 1 kaže rakunčka, ki brez tega teče ves čas
    await pumpTestApp(t);
    expect(find.text('Tvoj cikel, tvoja pravila.'), findsOneWidget);
  });

  testWidgets('completed onboarding shows Today with 4 tabs', (t) async {
    await pumpTestApp(t, settings: const UserSettings(onboardingDone: true));
    for (final l in ['Danes', 'Koledar', 'Vpogledi', 'Nastavitve']) {
      expect(find.text(l), findsWidgets);
    }
  });

  testWidgets('finishing onboarding moves to Today', (t) async {
    final h = await pumpTestApp(t);
    await t.runAsync(
      () => h.settings.save(const UserSettings(onboardingDone: true)),
    );
    await settle(t);
    expect(find.text('Tvoj cikel, tvoja pravila.'), findsNothing);
    expect(find.text('Koledar'), findsWidgets);
  });

  testWidgets('settings load failure shows the error screen', (t) async {
    t.platformDispatcher.localesTestValue = const [Locale('sl')];
    addTearDown(t.platformDispatcher.clearLocalesTestValue);
    await t.pumpWidget(
      ProviderScope(
        overrides: [
          settingsProvider.overrideWith(
            (ref) => Stream.error(StateError('broken')),
          ),
        ],
        child: const RitemApp(),
      ),
    );
    await t.pumpAndSettle();
    expect(find.text('Podatkov ni bilo mogoče naložiti.'), findsOneWidget);
  });
}
