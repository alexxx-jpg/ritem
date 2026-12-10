import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/theme/colors.dart';
import 'package:ritem/main.dart';
import 'package:ritem/startup_error_app.dart';

void main() {
  testWidgets('shows a calm Slovenian message by default', (t) async {
    t.platformDispatcher.localesTestValue = const [Locale('de')];
    addTearDown(t.platformDispatcher.clearLocalesTestValue);
    await t.pumpWidget(const StartupErrorApp());
    await t.pumpAndSettle();
    expect(find.text('Podatkov ni bilo mogoče odpreti.'), findsOneWidget);
    expect(find.textContaining('Nič ni izbrisano.'), findsOneWidget);
    final bg = Theme.of(t.element(find.byType(Scaffold)))
        .scaffoldBackgroundColor;
    expect(bg, RitemColors.dark.background);
  });

  testWidgets('follows an English system locale', (t) async {
    t.platformDispatcher.localesTestValue = const [Locale('en', 'US')];
    addTearDown(t.platformDispatcher.clearLocalesTestValue);
    await t.pumpWidget(const StartupErrorApp());
    await t.pumpAndSettle();
    expect(find.text("Your data couldn't be opened."), findsOneWidget);
    expect(find.textContaining('Nothing was deleted.'), findsOneWidget);
  });

  testWidgets('no text contains an exclamation mark', (t) async {
    await t.pumpWidget(const StartupErrorApp());
    await t.pumpAndSettle();
    for (final w in t.widgetList<Text>(find.byType(Text))) {
      expect(w.data, isNot(contains('!')));
    }
  });

  test('buildRoot falls back to StartupErrorApp when opening fails', () async {
    final root = await buildRoot(
      () async => throw StateError('SQLCipher is not available'),
    );
    expect(root, isA<StartupErrorApp>());
  });
}
