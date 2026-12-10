import '../../core/day.dart';
import '../../core/model/user_settings.dart';
import '../../core/prediction/cycle_status.dart';
import '../../l10n/app_localizations.dart';

/// ID-ji obvestil. 4 je rezerviran za mesečni izvoz (načrt 4).
const kPeriodReminderId = 1;
const kDailyReminderId = 2;
const kPillReminderId = 3;

/// Kdaj se opomnik sproži; ura je v minutah od polnoči (lokalni čas).
sealed class ReminderWhen {
  const ReminderWhen();
}

/// Enkrat, na dan [day] ob [minutes].
class OnceAt extends ReminderWhen {
  const OnceAt(this.day, this.minutes);
  final Day day;
  final int minutes;

  @override
  bool operator ==(Object other) =>
      other is OnceAt && other.day == day && other.minutes == minutes;

  @override
  int get hashCode => Object.hash(OnceAt, day, minutes);

  @override
  String toString() => 'OnceAt($day, $minutes)';
}

/// Vsak dan ob [minutes].
class DailyAt extends ReminderWhen {
  const DailyAt(this.minutes);
  final int minutes;

  @override
  bool operator ==(Object other) =>
      other is DailyAt && other.minutes == minutes;

  @override
  int get hashCode => Object.hash(DailyAt, minutes);

  @override
  String toString() => 'DailyAt($minutes)';
}

class PlannedReminder {
  const PlannedReminder({
    required this.id,
    required this.title,
    required this.body,
    required this.when,
  });

  final int id;
  final String title;
  final String body;
  final ReminderWhen when;

  @override
  bool operator ==(Object other) =>
      other is PlannedReminder &&
      other.id == id &&
      other.title == title &&
      other.body == body &&
      other.when == when;

  @override
  int get hashCode => Object.hash(id, title, body, when);

  @override
  String toString() =>
      'PlannedReminder(id: $id, title: $title, body: $body, when: $when)';
}

/// Besedila obvestil v enem jeziku.
class ReminderTexts {
  ReminderTexts(this._l);
  final AppLocalizations _l;

  String get title => _l.notifTitle;
  String get periodDiscreet => _l.notifPeriodDiscreet;
  String periodDescriptive(int days) =>
      _l.notifPeriodDescriptive(_l.daysCount(days));
  String get dailyDiscreet => _l.notifDailyDiscreet;
  String get dailyDescriptive => _l.notifDailyDescriptive;
  String get pillDiscreet => _l.notifPillDiscreet;
  String get pillDescriptive => _l.notifPillDescriptive;
  String get channel => _l.notifChannel;
}

/// Iz nastavitev in stanja cikla izračuna opomnike, ki naj bodo razporejeni.
List<PlannedReminder> planReminders({
  required UserSettings settings,
  required CycleStatus status,
  required DateTime now,
  required ReminderTexts texts,
}) {
  final descriptive = settings.descriptiveReminders;
  final result = <PlannedReminder>[];

  if (settings.periodReminder && status is Upcoming) {
    final start = switch (status.next) {
      DatePrediction(:final day) => day,
      RangePrediction(:final from) => from,
    };
    final day = start.addDays(-settings.periodReminderDays);
    final minutes = settings.periodReminderMinutes;
    final at = DateTime(day.year, day.month, day.day, 0, minutes);
    if (at.isAfter(now)) {
      result.add(
        PlannedReminder(
          id: kPeriodReminderId,
          title: texts.title,
          body: descriptive
              ? texts.periodDescriptive(settings.periodReminderDays)
              : texts.periodDiscreet,
          when: OnceAt(day, minutes),
        ),
      );
    }
  }

  if (settings.dailyReminder) {
    result.add(
      PlannedReminder(
        id: kDailyReminderId,
        title: texts.title,
        body: descriptive ? texts.dailyDescriptive : texts.dailyDiscreet,
        when: DailyAt(settings.dailyReminderMinutes),
      ),
    );
  }

  if (settings.pillReminder) {
    result.add(
      PlannedReminder(
        id: kPillReminderId,
        title: texts.title,
        body: descriptive ? texts.pillDescriptive : texts.pillDiscreet,
        when: DailyAt(settings.pillReminderMinutes),
      ),
    );
  }

  return result;
}
