import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/model/user_settings.dart';

import '../helpers.dart';

void main() {
  testWidgets('fresh install goes to onboarding', (t) async {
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
}
