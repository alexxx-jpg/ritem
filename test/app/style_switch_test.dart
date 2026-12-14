import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/user_settings.dart';
import 'package:ritem/features/fun/raccoon/raccoon_frames.dart';
import 'package:ritem/features/fun/raccoon/raccoon_stage.dart';
import 'package:ritem/features/today/cycle_ring.dart';

import '../fakes/fake_raccoon_frames.dart';
import '../helpers.dart';

Future<void> _choose(WidgetTester t, String style) async {
  await t.tap(find.text('Nastavitve'));
  await settle(t);
  await t.tap(find.byKey(const Key('set-style')));
  await t.pumpAndSettle();
  await t.tap(find.text(style).last);
  await settle(t);
  await t.tap(find.text('Danes'));
  await settle(t);
}

void main() {
  testWidgets('switching style in Settings swaps the Today body', (t) async {
    reduceMotion(t);
    t.view.physicalSize = const Size(1080, 3600);
    t.view.devicePixelRatio = 3;
    addTearDown(t.view.reset);
    await pumpTestApp(
      t,
      settings: const UserSettings(
        onboardingDone: true,
        style: VisualStyle.fun,
      ),
      overrides: (_) => [
        raccoonFramesProvider.overrideWithValue(FakeRaccoonFrames()),
      ],
    );
    expect(find.byType(RaccoonStage), findsOneWidget);
    expect(find.byType(CycleRing), findsNothing);

    await _choose(t, 'Classic');
    expect(find.byType(RaccoonStage), findsNothing);
    expect(find.byType(CycleRing), findsOneWidget);

    await _choose(t, 'Fun');
    expect(find.byType(RaccoonStage), findsOneWidget);
    expect(find.byType(CycleRing), findsNothing);
    expect(t.takeException(), isNull);
  });
}
