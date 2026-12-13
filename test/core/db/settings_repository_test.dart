import 'package:drift/native.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:ritem/core/day.dart';
import 'package:ritem/core/db/database.dart';
import 'package:ritem/core/db/settings_repository.dart';
import 'package:ritem/core/model/enums.dart';
import 'package:ritem/core/model/log_category.dart';
import 'package:ritem/core/model/user_settings.dart';

void main() {
  late AppDatabase db;
  late SettingsRepository settings;

  setUp(() {
    db = AppDatabase(NativeDatabase.memory());
    settings = SettingsRepository(db);
  });
  tearDown(() => db.close());

  Future<void> putPref(String key, String value) => db
      .into(db.prefs)
      .insertOnConflictUpdate(PrefsCompanion.insert(key: key, value: value));

  test('style round-trips and a missing key loads as fun', () async {
    await settings.save(
      const UserSettings().copyWith(style: VisualStyle.classic),
    );
    expect((await settings.load()).style, VisualStyle.classic);
    await settings.save(const UserSettings().copyWith(style: VisualStyle.fun));
    expect((await settings.load()).style, VisualStyle.fun);
    await (db.delete(db.prefs)..where((t) => t.key.equals('style'))).go();
    expect((await settings.load()).style, VisualStyle.fun);
  });

  test('settings round trip keeps all fields', () async {
    final s = const UserSettings().copyWith(
      name: 'Ana',
      mode: LifeMode.perimenopause,
      cycleLength: 31,
      categories: {LogCategory.flow, LogCategory.hotFlashes},
      birthDate: const Day(2026, 1, 2),
    );
    await settings.save(s);
    expect(await settings.load(), s);
  });

  test('round trip of every non-default field', () async {
    const s = UserSettings(
      name: 'Maja',
      mode: LifeMode.conceiving,
      cycleLength: 90,
      periodLength: 14,
      regularity: Regularity.no,
      categories: {},
      showPredictions: false,
      birthDate: Day(1990, 2, 28),
      onboardingDone: true,
      periodReminder: false,
      theme: ThemePref.light,
      localeCode: 'en',
      fertileDisclaimerSeen: true,
    );
    await settings.save(s);
    expect(await settings.load(), s);
    // Clearing nullable fields removes them.
    final cleared = s.copyWith(name: null, birthDate: null, localeCode: null);
    await settings.save(cleared);
    expect(await settings.load(), cleared);
  });

  test('empty store yields defaults', () async {
    expect(await settings.load(), const UserSettings(style: VisualStyle.fun));
  });

  test('unknown keys ignored, bad values fall back to defaults', () async {
    await putPref('somethingElse', 'whatever');
    await putPref('cycleLength', 'abc');
    await putPref('periodLength', '99');
    await putPref('mode', 'astronaut');
    await putPref('birthDate', '2026-02-30');
    await putPref('showPredictions', 'maybe');
    await putPref('categories', 'flow,bogus,sleep');
    await putPref('name', 'Eva');
    final loaded = await settings.load();
    expect(
      loaded,
      const UserSettings(
        name: 'Eva',
        categories: {LogCategory.flow, LogCategory.sleep},
        style: VisualStyle.fun,
      ),
    );
  });

  test('watch emits updates', () async {
    final stream = settings.watch();
    expect(await stream.first, const UserSettings(style: VisualStyle.fun));
    await settings.save(const UserSettings(cycleLength: 30));
    expect((await settings.watch().first).cycleLength, 30);
  });

  test('stored representation is one key per field', () async {
    await settings.save(const UserSettings(cycleLength: 31));
    final rows = await db.select(db.prefs).get();
    final map = {for (final r in rows) r.key: r.value};
    expect(map['cycleLength'], '31');
    expect(map['categories'], 'flow,pain,mood');
    expect(map['showPredictions'], 'true');
    expect(map.containsKey('name'), isFalse);
    expect(map['mode'], 'tracking');
  });

  test('reminder and lock fields round trip', () async {
    const s = UserSettings(
      periodReminderDays: 7,
      periodReminderMinutes: 0,
      dailyReminder: true,
      dailyReminderMinutes: 1439,
      pillReminder: true,
      pillReminderMinutes: 600,
      descriptiveReminders: true,
      lockEnabled: true,
      biometricUnlock: true,
    );
    await settings.save(s);
    expect(await settings.load(), s);
  });

  test('bad reminder values fall back to defaults', () async {
    await putPref('periodReminderDays', '9');
    await putPref('periodReminderMinutes', '2000');
    await putPref('dailyReminderMinutes', 'abc');
    await putPref('pillReminderMinutes', '-1');
    await putPref('dailyReminder', 'maybe');
    expect(await settings.load(), const UserSettings(style: VisualStyle.fun));
  });
}
