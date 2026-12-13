import '../../../core/day.dart';
import '../../../core/model/log_category.dart';
import '../../../core/prediction/cycle_status.dart';
import '../raccoon/raccoon_motion.dart';

/// Prizor, v katerem stoji rakunček (spec §5.3).
enum RaccoonScene { outdoor, homeCalm, homeCozy }

enum Season { winter, neutral }

enum SkyTone { morning, day, evening, night }

/// Izbira prizora. Mirna stanja imajo prednost pred menstruacijo.
RaccoonScene raccoonSceneFor(
  CycleStatus status,
  Map<LogCategory, List<String>> todayLogs,
) {
  if (status is Late || status is PostpartumWaiting) {
    return RaccoonScene.homeCalm;
  }
  final mood = todayLogs[LogCategory.mood] ?? const <String>[];
  if (mood.contains('sad') || mood.contains('anxious')) {
    return RaccoonScene.homeCalm;
  }
  if (status is InPeriod) return RaccoonScene.homeCozy;
  return RaccoonScene.outdoor;
}

Season seasonOf(Day d) => (d.month == 12 || d.month == 1 || d.month == 2)
    ? Season.winter
    : Season.neutral;

SkyTone skyToneFor(int hour) {
  if (hour >= 5 && hour <= 9) return SkyTone.morning;
  if (hour >= 10 && hour <= 16) return SkyTone.day;
  if (hour >= 17 && hour <= 20) return SkyTone.evening;
  return SkyTone.night;
}

RaccoonMotion loopFor(RaccoonScene s) => switch (s) {
  RaccoonScene.outdoor => RaccoonMotion.idle,
  RaccoonScene.homeCalm => RaccoonMotion.bedIdle,
  RaccoonScene.homeCozy => RaccoonMotion.cozyIdle,
};

/// Kapa in šal samo zunaj pozimi.
bool outfitFor(RaccoonScene s, Season season) =>
    s == RaccoonScene.outdoor && season == Season.winter;
