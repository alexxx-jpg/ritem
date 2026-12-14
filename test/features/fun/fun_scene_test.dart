import 'package:flutter_test/flutter_test.dart';
import 'package:material_ui/material_ui.dart';
import 'package:ritem/features/fun/scene/fun_scene.dart';
import 'package:ritem/features/fun/scene/scene_rules.dart';

Widget _host({
  required RaccoonScene scene,
  required Season season,
  required SkyTone sky,
  bool reduce = false,
  bool tickers = true,
}) {
  return MediaQuery(
    data: MediaQueryData(disableAnimations: reduce),
    child: Directionality(
      textDirection: TextDirection.ltr,
      child: TickerMode(
        enabled: tickers,
        child: SizedBox(
          width: 320,
          height: 380,
          child: FunSceneBackground(scene: scene, season: season, sky: sky),
        ),
      ),
    ),
  );
}

void main() {
  testWidgets('scene paints without semantics and stops snow under reduce '
      'motion', (t) async {
    final handle = t.ensureSemantics();
    for (final scene in RaccoonScene.values) {
      for (final season in Season.values) {
        for (final sky in SkyTone.values) {
          await t.pumpWidget(
            _host(scene: scene, season: season, sky: sky, reduce: true),
          );
          expect(t.takeException(), isNull);
        }
      }
    }
    await t.pumpWidget(
      _host(
        scene: RaccoonScene.outdoor,
        season: Season.winter,
        sky: SkyTone.night,
        reduce: true,
      ),
    );
    expect(t.binding.transientCallbackCount, 0);
    await t.pumpAndSettle();
    expect(find.byType(CustomPaint), findsWidgets);
    expect(
      find.descendant(
        of: find.byType(FunSceneBackground),
        matching: find.byType(ExcludeSemantics),
      ),
      findsOneWidget,
    );
    expect(
      t.getSemantics(find.byType(FunSceneBackground).first).childrenCount,
      0,
    );
    handle.dispose();
  });

  testWidgets('snow ticks only when motion and tab allow it', (t) async {
    await t.pumpWidget(
      _host(
        scene: RaccoonScene.outdoor,
        season: Season.winter,
        sky: SkyTone.night,
      ),
    );
    expect(t.binding.transientCallbackCount, greaterThan(0));

    await t.pumpWidget(
      _host(
        scene: RaccoonScene.outdoor,
        season: Season.winter,
        sky: SkyTone.night,
        tickers: false,
      ),
    );
    expect(t.binding.transientCallbackCount, 0);

    await t.pumpWidget(
      _host(
        scene: RaccoonScene.outdoor,
        season: Season.neutral,
        sky: SkyTone.night,
      ),
    );
    expect(t.binding.transientCallbackCount, 0);

    await t.pumpWidget(
      _host(
        scene: RaccoonScene.homeCozy,
        season: Season.winter,
        sky: SkyTone.night,
      ),
    );
    expect(t.binding.transientCallbackCount, 0);
  });
  testWidgets('toggling reduce motion after mount stops and restarts snow', (
    t,
  ) async {
    Widget host(bool reduce) => _host(
      scene: RaccoonScene.outdoor,
      season: Season.winter,
      sky: SkyTone.night,
      reduce: reduce,
    );
    await t.pumpWidget(host(false));
    expect(t.binding.transientCallbackCount, greaterThan(0));
    await t.pumpWidget(host(true));
    expect(t.binding.transientCallbackCount, 0);
    await t.pumpWidget(host(false));
    expect(t.binding.transientCallbackCount, greaterThan(0));
  });

  test('moon sits below the week strip on common phones', () {
    // Scena je min(420, max(300, 0.45 * višina zaslona)) visoka.
    for (final size in const [
      Size(360, 351),
      Size(393, 383),
      Size(412, 405),
      Size(430, 420),
    ]) {
      expect(sceneMoonTop(size, room: false), greaterThan(75), reason: '$size');
      expect(sceneMoonTop(size, room: true), greaterThan(75), reason: '$size');
    }
  });
}
