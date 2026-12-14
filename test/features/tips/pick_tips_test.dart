import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/core/prediction/cycle_status.dart';
import 'package:ritem/features/fun/scene/scene_rules.dart';
import 'package:ritem/features/tips/pick_tips.dart';
import 'package:ritem/features/tips/tip.dart';

Tip tip(
  String id, {
  Set<String> topics = const {'general'},
  Set<TipWhen> when = const {TipWhen.any},
  bool calm = false,
}) => Tip(
  id: id,
  title: id,
  tag: 'tag',
  paragraphs: const [],
  bullets: const [],
  seeDoctor: false,
  calm: calm,
  source: const TipSource(name: 'n', title: 't', url: 'https://nhs.uk/x'),
  topics: topics,
  when: when,
  color: 0,
  icon: 'circle',
);

const luteal = Upcoming(
  cycleDay: 22,
  expectedCycleLength: 28,
  next: DatePrediction(Day(2026, 12, 20), 6),
  phase: CyclePhase.luteal,
);
const inPeriod = InPeriod(dayOfPeriod: 2, cycleDay: 2, expectedCycleLength: 28);
const late = Late(daysLate: 2, cycleDay: 30);
const today = Day(2026, 12, 14);

List<String> ids(List<Tip> t) => [for (final x in t) x.id];

void main() {
  group('tipWhenFor', () {
    test('maps statuses and mode', () {
      expect(tipWhenFor(inPeriod, LifeMode.tracking), {
        TipWhen.inPeriod,
        TipWhen.any,
      });
      expect(tipWhenFor(luteal, LifeMode.tracking), {
        TipWhen.luteal,
        TipWhen.any,
      });
      expect(tipWhenFor(late, LifeMode.tracking), {TipWhen.late, TipWhen.any});
      expect(tipWhenFor(const PostpartumWaiting(), LifeMode.postpartum), {
        TipWhen.postpartum,
        TipWhen.any,
      });
      expect(tipWhenFor(const NoData(), LifeMode.perimenopause), {
        TipWhen.perimenopause,
        TipWhen.any,
      });
    });
  });

  group('calm tips mirror the homeCalm scene', () {
    final cases = <(CycleStatus, Map<LogCategory, List<String>>)>[
      (late, const {}),
      (const PostpartumWaiting(), const {}),
      (luteal, const {}),
      (inPeriod, const {}),
      (
        luteal,
        const {
          LogCategory.mood: ['sad'],
        },
      ),
      (
        inPeriod,
        const {
          LogCategory.mood: ['anxious', 'calm'],
        },
      ),
      (
        luteal,
        const {
          LogCategory.mood: ['happy'],
        },
      ),
      (
        const NoData(),
        const {
          LogCategory.mood: ['irritable'],
        },
      ),
    ];
    test('pickTips is calm-only exactly on homeCalm scene days', () {
      final all = [tip('calm', calm: true), tip('lively')];
      for (final (s, l) in cases) {
        final got = ids(
          pickTips(
            all,
            status: s,
            mode: LifeMode.tracking,
            logs: l,
            today: today,
          ),
        );
        expect(got, contains('calm'), reason: '$s $l');
        final calmOnly = !got.contains('lively');
        expect(
          calmOnly,
          raccoonSceneFor(s, l) == RaccoonScene.homeCalm,
          reason: '$s $l',
        );
      }
    });
  });

  test('topicsFromLogs maps logs to topics', () {
    expect(
      topicsFromLogs({
        LogCategory.pain: ['cramps', 'back', 'joints'],
        LogCategory.energy: ['low'],
        LogCategory.sleep: ['poor'],
        LogCategory.mood: ['sad', 'irritable'],
        LogCategory.skin: ['acne'],
        LogCategory.hotFlashes: ['mild'],
        LogCategory.nightSweats: ['present'],
        LogCategory.discharge: ['creamy'],
      }),
      {
        'cramps', 'back', 'fatigue', 'sleep', 'mood', 'pms', 'skin', //
        'hotFlashes', 'nightSweats', 'discharge',
      },
    );
    expect(
      topicsFromLogs({
        LogCategory.discharge: ['none'],
        LogCategory.energy: ['high'],
      }),
      isEmpty,
    );
  });

  group('pickTips', () {
    final any6 = [for (var i = 0; i < 6; i++) tip('any$i')];

    test('cramps logged -> cramps tip first', () {
      final all = [
        ...any6,
        tip('c', topics: {'cramps'}),
      ];
      final r = pickTips(
        all,
        status: luteal,
        mode: LifeMode.tracking,
        logs: {
          LogCategory.pain: ['cramps'],
        },
        today: today,
      );
      expect(r.first.id, 'c');
    });

    test('luteal -> luteal tips before any', () {
      final all = [
        ...any6,
        tip('l1', when: {TipWhen.luteal}),
        tip('l2', when: {TipWhen.luteal}),
        tip('p', when: {TipWhen.inPeriod}),
      ];
      final r = pickTips(
        all,
        status: luteal,
        mode: LifeMode.tracking,
        logs: const {},
        today: today,
      );
      expect(ids(r).take(2).toSet(), {'l1', 'l2'});
      expect(ids(r), isNot(contains('p')));
    });

    test('late -> only calm tips', () {
      final all = [
        tip('a', calm: true),
        tip('b', calm: true, when: {TipWhen.late}),
        tip('c'),
        tip('d', when: {TipWhen.late}),
      ];
      final r = pickTips(
        all,
        status: late,
        mode: LifeMode.tracking,
        logs: const {},
        today: today,
      );
      expect(ids(r).toSet(), {'a', 'b'});
    });

    test('postpartum waiting -> only calm tips', () {
      final all = [
        tip('a', calm: true),
        tip('b', calm: true, when: {TipWhen.postpartum}),
        tip('c'),
        tip('d', when: {TipWhen.postpartum}),
      ];
      final got = pickTips(
        all,
        status: const PostpartumWaiting(),
        mode: LifeMode.postpartum,
        logs: const {},
        today: today,
      );
      expect(ids(got).toSet(), {'a', 'b'});
      expect(ids(got).first, 'b', reason: 'state-specific first');
    });

    test('sad mood -> only calm tips', () {
      final all = [tip('a', calm: true), tip('c'), tip('d', calm: true)];
      final r = pickTips(
        all,
        status: luteal,
        mode: LifeMode.tracking,
        logs: {
          LogCategory.mood: ['sad'],
        },
        today: today,
      );
      expect(ids(r).toSet(), {'a', 'd'});
    });

    test('perimenopause mode adds hot flashes tips', () {
      final all = [
        ...any6,
        tip('h', topics: {'hotFlashes'}, when: {TipWhen.perimenopause}),
      ];
      final off = pickTips(
        all,
        status: luteal,
        mode: LifeMode.tracking,
        logs: const {},
        today: today,
        max: 10,
      );
      final on = pickTips(
        all,
        status: luteal,
        mode: LifeMode.perimenopause,
        logs: const {},
        today: today,
        max: 10,
      );
      expect(ids(off), isNot(contains('h')));
      expect(ids(on).first, 'h');
    });

    test('same day same order, other days differ', () {
      final all = [for (var i = 0; i < 8; i++) tip('t$i')];
      List<String> run(Day d) => ids(
        pickTips(
          all,
          status: luteal,
          mode: LifeMode.tracking,
          logs: const {},
          today: d,
          max: 8,
        ),
      );
      expect(run(today), run(today));
      final orders = {
        for (var i = 0; i < 7; i++) run(Day(2026, 12, 14 + i)).join(','),
      };
      expect(orders.length, greaterThan(1));
    });

    test('never more than max', () {
      final all = [for (var i = 0; i < 10; i++) tip('t$i')];
      for (final m in [1, 3, 4]) {
        expect(
          pickTips(
            all,
            status: luteal,
            mode: LifeMode.tracking,
            logs: const {},
            today: today,
            max: m,
          ),
          hasLength(m),
        );
      }
    });

    test('empty list -> empty', () {
      expect(
        pickTips(
          const [],
          status: luteal,
          mode: LifeMode.tracking,
          logs: const {},
          today: today,
        ),
        isEmpty,
      );
    });
  });
}
