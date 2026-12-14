import 'package:flutter/widgets.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_riverpod/misc.dart' show Override;
import 'package:flutter_test/flutter_test.dart';
import 'package:drift/drift.dart';
import 'package:drift/native.dart';
import 'package:intl/date_symbol_data_local.dart';
import 'package:ritem/app.dart';
import 'package:ritem/core/clock.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/db/database.dart';
import 'package:ritem/core/db/log_repository.dart';
import 'package:ritem/core/db/period_repository.dart';
import 'package:ritem/core/db/providers.dart';
import 'package:ritem/core/db/settings_repository.dart';
import 'package:ritem/core/model/period.dart';
import 'package:ritem/core/model/user_settings.dart';
import 'package:ritem/features/lock/authenticator.dart';
import 'package:ritem/features/lock/pin_store.dart';
import 'package:ritem/features/reminders/reminder_plan.dart';
import 'package:ritem/features/reminders/reminder_scheduler.dart';

class FakeClock implements Clock {
  FakeClock(this.time);
  DateTime time;
  @override
  DateTime now() => time;
}

/// Ponaredek razporejevalnika: hrani zadnji razporejeni seznam opomnikov.
class FakeReminderScheduler implements ReminderScheduler {
  List<PlannedReminder> current = const [];
  bool permissionGranted = true;
  int permissionRequests = 0;
  int syncCalls = 0;

  @override
  Future<bool> requestPermission() async {
    permissionRequests++;
    return permissionGranted;
  }

  @override
  Future<void> sync(List<PlannedReminder> reminders) async {
    syncCalls++;
    current = List.unmodifiable(reminders);
  }
}

/// Ponaredek shrambe PIN-a v pomnilniku. Z [error] vsaka metoda vrže.
class FakePinStore implements PinStore {
  String? pin;
  Object? error;

  void _check() {
    if (error case final e?) throw e;
  }

  @override
  Future<bool> hasPin() async {
    _check();
    return pin != null;
  }

  @override
  Future<void> setPin(String pin) async {
    _check();
    this.pin = pin;
  }

  @override
  Future<bool> verify(String pin) async {
    _check();
    return this.pin != null && this.pin == pin;
  }

  @override
  Future<void> clear() async {
    _check();
    pin = null;
  }
}

/// Ponaredek preverjanja na napravi. [calls] šteje klice `authenticate`.
class FakeAuthenticator implements Authenticator {
  bool deviceSecure = true;
  bool biometrics = false;
  bool nextResult = true;
  int calls = 0;
  bool? lastBiometricOnly;
  AuthStrings? lastStrings;

  @override
  Future<bool> isDeviceSecure() async => deviceSecure;

  @override
  Future<bool> canUseBiometrics() async => biometrics;

  @override
  Future<bool> authenticate({
    required AuthStrings strings,
    required bool biometricOnly,
  }) async {
    calls++;
    lastBiometricOnly = biometricOnly;
    lastStrings = strings;
    return nextResult;
  }
}

class TestHarness {
  TestHarness({
    required this.db,
    required this.clock,
    FakePinStore? pins,
    FakeAuthenticator? auth,
  }) : pins = pins ?? FakePinStore(),
       auth = auth ?? FakeAuthenticator(),
       settings = SettingsRepository(db),
       logs = LogRepository(db) {
    periods = PeriodRepository(db, settings);
  }

  final AppDatabase db;
  final FakeClock clock;
  final FakeReminderScheduler reminders = FakeReminderScheduler();
  final FakePinStore pins;
  final FakeAuthenticator auth;
  final SettingsRepository settings;
  final LogRepository logs;
  late final PeriodRepository periods;

  Day get today => Day.fromDateTime(clock.now());
}

/// Zgradi `RitemApp` z bazo v pomnilniku, vnaprej shranjenimi nastavitvami in
/// obdobji ter FakeClock (privzeto 2026-12-09 20:00). Počaka, da se pomiri.
/// [pins] in [auth] zamenjata privzeta ponaredka (npr. vnaprej nastavljen PIN).
Future<TestHarness> pumpTestApp(
  WidgetTester t, {
  UserSettings settings = const UserSettings(),
  List<Period> periods = const [],
  DateTime? now,
  FakePinStore? pins,
  FakeAuthenticator? auth,
  List<Override> Function(AppDatabase db)? overrides,
  bool settleAfterPump = true,
}) async {
  driftRuntimeOptions.dontWarnAboutMultipleDatabases = true;
  t.platformDispatcher.localesTestValue = const [Locale('sl')];
  addTearDown(t.platformDispatcher.clearLocalesTestValue);
  final clock = FakeClock(now ?? DateTime(2026, 12, 9, 20));
  final db = AppDatabase(NativeDatabase.memory());
  final h = TestHarness(db: db, clock: clock, pins: pins, auth: auth);
  await t.runAsync(() async {
    await initializeDateFormatting('sl');
    await initializeDateFormatting('en');
    await h.settings.save(settings);
    for (final p in periods) {
      await h.periods.upsert(p, today: h.today);
    }
  });
  addTearDown(() async {
    await t.pumpWidget(const SizedBox.shrink());
    final closed = db.close();
    await t.pump(const Duration(milliseconds: 1));
    await closed;
  });
  await t.pumpWidget(
    ProviderScope(
      overrides: [
        databaseProvider.overrideWithValue(db),
        clockProvider.overrideWithValue(clock),
        reminderSchedulerProvider.overrideWithValue(h.reminders),
        pinStoreProvider.overrideWithValue(h.pins),
        authenticatorProvider.overrideWithValue(h.auth),
        ...?overrides?.call(db),
      ],
      child: const RitemApp(),
    ),
  );
  // Z živo animacijo (rakunček) se pumpAndSettle ne konča; test sam črpa.
  if (settleAfterPump) {
    await settle(t);
  } else {
    await t.pump(const Duration(milliseconds: 100));
  }
  return h;
}

/// [SettingsRepository], ki ob [failSave] vrže napako pri shranjevanju
/// (za preverjanje obravnave napak).
class FailingSettingsRepository extends SettingsRepository {
  FailingSettingsRepository(super.db);

  bool failSave = true;

  @override
  Future<void> save(UserSettings s) async {
    if (failSave) throw StateError('simulated save failure');
    return super.save(s);
  }
}

/// Drift stream-i potrebujejo pravo asinhronost; pumpAndSettle jih sam ne sproži.
Future<void> settle(WidgetTester t) async {
  for (var i = 0; i < 4; i++) {
    await t.runAsync(
      () => Future<void>.delayed(const Duration(milliseconds: 20)),
    );
    await t.pumpAndSettle();
  }
}

/// Čarovnik na prvem koraku kaže rakunčka, ki brez »zmanjšaj gibanje« teče
/// ves čas, zato bi se `pumpAndSettle` nikoli ne končal.
void reduceMotion(WidgetTester t) {
  t.platformDispatcher.accessibilityFeaturesTestValue =
      const FakeAccessibilityFeatures(disableAnimations: true);
  addTearDown(t.platformDispatcher.clearAccessibilityFeaturesTestValue);
}

/// Isto za vse teste v datoteki; pokliči iz `main()`.
void reduceMotionForWizardTests() {
  setUp(() {
    final d = TestWidgetsFlutterBinding.ensureInitialized().platformDispatcher;
    d.accessibilityFeaturesTestValue = const FakeAccessibilityFeatures(
      disableAnimations: true,
    );
    addTearDown(d.clearAccessibilityFeaturesTestValue);
  });
}
