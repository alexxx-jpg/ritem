import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/prediction/cycle_status.dart';
import 'package:ritem/features/fun/raccoon/raccoon_motion.dart';
import 'package:ritem/features/fun/scene/scene_rules.dart';

void main() {
  const upcoming = Upcoming(
    cycleDay: 10,
    expectedCycleLength: 28,
    next: DatePrediction(Day(2026, 12, 20), 7),
  );
  const inPeriod = InPeriod(
    dayOfPeriod: 2,
    cycleDay: 2,
    expectedCycleLength: 28,
  );

  test('scene table', () {
    expect(
      raccoonSceneFor(const Late(daysLate: 3, cycleDay: 31), {}),
      RaccoonScene.homeCalm,
    );
    expect(
      raccoonSceneFor(const PostpartumWaiting(), {}),
      RaccoonScene.homeCalm,
    );
    expect(raccoonSceneFor(inPeriod, {}), RaccoonScene.homeCozy);
    expect(
      raccoonSceneFor(upcoming, {
        LogCategory.mood: ['sad'],
      }),
      RaccoonScene.homeCalm,
    );
    expect(
      raccoonSceneFor(upcoming, {
        LogCategory.mood: ['anxious'],
      }),
      RaccoonScene.homeCalm,
    );
    expect(
      raccoonSceneFor(inPeriod, {
        LogCategory.mood: ['sad'],
      }),
      RaccoonScene.homeCalm,
    );
    expect(raccoonSceneFor(upcoming, {}), RaccoonScene.outdoor);
    expect(
      raccoonSceneFor(upcoming, {
        LogCategory.mood: ['happy'],
      }),
      RaccoonScene.outdoor,
    );
    expect(
      raccoonSceneFor(const PredictionsOff(cycleDay: 5), {}),
      RaccoonScene.outdoor,
    );
    expect(raccoonSceneFor(const NoData(), {}), RaccoonScene.outdoor);
    expect(
      raccoonSceneFor(
        const Upcoming(
          cycleDay: 14,
          expectedCycleLength: 28,
          next: DatePrediction(Day(2026, 12, 27), 14),
          phase: CyclePhase.ovulationEstimate,
        ),
        {},
      ),
      RaccoonScene.outdoor,
    );
  });

  test('isCalmState: late, postpartum waiting, sad or anxious mood', () {
    final table = <(CycleStatus, Map<LogCategory, List<String>>, bool)>[
      (const Late(daysLate: 3, cycleDay: 31), {}, true),
      (const PostpartumWaiting(), {}, true),
      (inPeriod, {}, false),
      (upcoming, {}, false),
      (const NoData(), {}, false),
      (
        upcoming,
        {
          LogCategory.mood: ['sad'],
        },
        true,
      ),
      (
        inPeriod,
        {
          LogCategory.mood: ['calm', 'anxious'],
        },
        true,
      ),
      (
        upcoming,
        {
          LogCategory.mood: ['happy', 'irritable'],
        },
        false,
      ),
      (
        upcoming,
        {
          LogCategory.pain: ['sad'],
        },
        false,
      ),
    ];
    for (final (s, l, calm) in table) {
      expect(isCalmState(s, l), calm, reason: '$s $l');
      if (calm) {
        expect(raccoonSceneFor(s, l), RaccoonScene.homeCalm, reason: '$s $l');
      } else {
        expect(
          raccoonSceneFor(s, l),
          isNot(RaccoonScene.homeCalm),
          reason: '$s $l',
        );
      }
    }
  });

  test('season boundaries', () {
    expect(seasonOf(const Day(2026, 11, 30)), Season.neutral);
    expect(seasonOf(const Day(2026, 12, 1)), Season.winter);
    expect(seasonOf(const Day(2027, 1, 15)), Season.winter);
    expect(seasonOf(const Day(2027, 2, 28)), Season.winter);
    expect(seasonOf(const Day(2027, 3, 1)), Season.neutral);
  });

  test('sky tone boundaries', () {
    expect(skyToneFor(4), SkyTone.night);
    expect(skyToneFor(5), SkyTone.morning);
    expect(skyToneFor(9), SkyTone.morning);
    expect(skyToneFor(10), SkyTone.day);
    expect(skyToneFor(16), SkyTone.day);
    expect(skyToneFor(17), SkyTone.evening);
    expect(skyToneFor(20), SkyTone.evening);
    expect(skyToneFor(21), SkyTone.night);
    expect(skyToneFor(0), SkyTone.night);
  });

  test('loops per scene', () {
    expect(loopFor(RaccoonScene.outdoor), RaccoonMotion.idle);
    expect(loopFor(RaccoonScene.homeCalm), RaccoonMotion.bedIdle);
    expect(loopFor(RaccoonScene.homeCozy), RaccoonMotion.cozyIdle);
  });

  test('outfit only outdoors in winter', () {
    expect(outfitFor(RaccoonScene.outdoor, Season.winter), isTrue);
    expect(outfitFor(RaccoonScene.outdoor, Season.neutral), isFalse);
    expect(outfitFor(RaccoonScene.homeCalm, Season.winter), isFalse);
    expect(outfitFor(RaccoonScene.homeCozy, Season.winter), isFalse);
    expect(outfitFor(RaccoonScene.homeCozy, Season.neutral), isFalse);
  });
}
