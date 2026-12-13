import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter_local_notifications/flutter_local_notifications.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_timezone/flutter_timezone.dart';
import 'package:timezone/data/latest_10y.dart' as tzdata;
import 'package:timezone/timezone.dart' as tz;

import '../../core/db/providers.dart';
import '../../l10n/app_locale.dart';
import '../../l10n/app_localizations.dart';
import 'reminder_plan.dart';

/// Razporeja lokalna obvestila na napravi.
abstract interface class ReminderScheduler {
  /// Vpraša za dovoljenje za obvestila. Vrne, ali je dovoljenje dano.
  Future<bool> requestPermission();

  /// Prekliče opomnike z ID-ji 1–3, ki jih ni v [reminders], in (ponovno)
  /// razporedi podane. Idempotentno.
  Future<void> sync(List<PlannedReminder> reminders);
}

const _managedIds = [kPeriodReminderId, kDailyReminderId, kPillReminderId];
const _channelId = 'reminders';
const _icon = 'ic_stat_ritem';

/// Veljavna IANA lokacija s fiksnim zamikom [offset]: `Etc/GMT∓h` za cele ure
/// (predznak v `Etc` je obrnjen: +1 h je `Etc/GMT-1`), sicer [tz.UTC].
/// Zahteva naloženo bazo časovnih pasov.
tz.Location fixedOffsetLocation(Duration offset) {
  if (offset == Duration.zero || offset.inMinutes % 60 != 0) return tz.UTC;
  final h = offset.inHours;
  try {
    return tz.getLocation('Etc/GMT${h > 0 ? '-' : '+'}${h.abs()}');
  } catch (_) {
    return tz.UTC;
  }
}

/// [ReminderScheduler] na osnovi `flutter_local_notifications`.
///
/// Na Androidu uporablja netočne alarme (`inexactAllowWhileIdle`), zato ne
/// potrebuje dovoljenja za točne alarme. Tap na obvestilo samo odpre
/// aplikacijo.
class LocalNotificationsScheduler implements ReminderScheduler {
  LocalNotificationsScheduler({String Function()? channelName})
    : _channelName = channelName ?? (() => 'Reminders');

  final String Function() _channelName;
  final _plugin = FlutterLocalNotificationsPlugin();
  Future<void>? _ready;
  Future<void> _queue = Future.value();

  Future<void> _ensureReady() => _ready ??= _init().catchError((Object e) {
    _ready = null;
    throw e;
  });

  Future<void> _init() async {
    tzdata.initializeTimeZones();
    tz.setLocalLocation(await _localLocation());
    await _plugin.initialize(
      settings: const InitializationSettings(
        android: AndroidInitializationSettings(_icon),
        iOS: DarwinInitializationSettings(
          requestAlertPermission: false,
          requestBadgePermission: false,
          requestSoundPermission: false,
        ),
      ),
    );
  }

  /// Lokacija iz sistemskega časovnega pasu. Če je ni v bazi, fiksni zamik
  /// ([fixedOffsetLocation]).
  static Future<tz.Location> _localLocation() async {
    try {
      final info = await FlutterTimezone.getLocalTimezone();
      return tz.getLocation(info.identifier);
    } catch (_) {
      return fixedOffsetLocation(DateTime.now().timeZoneOffset);
    }
  }

  @override
  Future<bool> requestPermission() async {
    await _ensureReady();
    switch (defaultTargetPlatform) {
      case TargetPlatform.android:
        final android = _plugin
            .resolvePlatformSpecificImplementation<
              AndroidFlutterLocalNotificationsPlugin
            >();
        return await android?.requestNotificationsPermission() ?? false;
      case TargetPlatform.iOS:
        final ios = _plugin
            .resolvePlatformSpecificImplementation<
              IOSFlutterLocalNotificationsPlugin
            >();
        return await ios?.requestPermissions(alert: true, sound: true) ?? false;
      default:
        return false;
    }
  }

  @override
  Future<void> sync(List<PlannedReminder> reminders) {
    // Klici se izvedejo zaporedno, da se razporejanja ne prepletajo.
    final next = _queue.then((_) => _sync(reminders));
    _queue = next.catchError((Object _) {});
    return next;
  }

  Future<void> _sync(List<PlannedReminder> reminders) async {
    await _ensureReady();
    final wanted = {for (final r in reminders) r.id};
    for (final id in _managedIds) {
      if (!wanted.contains(id)) await _plugin.cancel(id: id);
    }
    final details = NotificationDetails(
      android: AndroidNotificationDetails(
        _channelId,
        _channelName(),
        icon: _icon,
        visibility: NotificationVisibility.private,
      ),
      iOS: const DarwinNotificationDetails(),
    );
    for (final r in reminders) {
      final (at, repeat) = switch (r.when) {
        OnceAt(:final day, :final minutes) => (
          _at(day.year, day.month, day.day, minutes),
          null,
        ),
        DailyAt(:final minutes) => (
          _nextDaily(minutes),
          DateTimeComponents.time,
        ),
      };
      await _plugin.zonedSchedule(
        id: r.id,
        title: r.title,
        body: r.body,
        scheduledDate: at,
        notificationDetails: details,
        androidScheduleMode: AndroidScheduleMode.inexactAllowWhileIdle,
        matchDateTimeComponents: repeat,
      );
    }
  }

  static tz.TZDateTime _at(int year, int month, int day, int minutes) =>
      tz.TZDateTime(tz.local, year, month, day, minutes ~/ 60, minutes % 60);

  static tz.TZDateTime _nextDaily(int minutes) {
    final now = tz.TZDateTime.now(tz.local);
    final today = _at(now.year, now.month, now.day, minutes);
    return today.isAfter(now)
        ? today
        : _at(now.year, now.month, now.day + 1, minutes);
  }
}

final reminderSchedulerProvider = Provider<ReminderScheduler>(
  (ref) => LocalNotificationsScheduler(
    channelName: () => lookupAppLocalizations(
      appLocaleFor(ref.read(settingsProvider).value?.localeCode),
    ).notifChannel,
  ),
);
