import 'package:drift/drift.dart';

import '../day.dart';
import '../model/enums.dart';
import '../model/log_category.dart';
import '../model/user_settings.dart';
import 'database.dart';

/// Nastavitve, shranjene v tabeli `Prefs` (en ključ na polje).
///
/// Neznani ključi se ignorirajo; manjkajoče ali neberljive vrednosti dobijo
/// privzeto vrednost iz [UserSettings].
class SettingsRepository {
  SettingsRepository(this._db);

  final AppDatabase _db;

  static const _name = 'name';
  static const _mode = 'mode';
  static const _cycleLength = 'cycleLength';
  static const _periodLength = 'periodLength';
  static const _regularity = 'regularity';
  static const _categories = 'categories';
  static const _showPredictions = 'showPredictions';
  static const _birthDate = 'birthDate';
  static const _onboardingDone = 'onboardingDone';
  static const _periodReminder = 'periodReminder';
  static const _theme = 'theme';
  static const _localeCode = 'localeCode';
  static const _fertileDisclaimerSeen = 'fertileDisclaimerSeen';
  static const _periodReminderDays = 'periodReminderDays';
  static const _periodReminderMinutes = 'periodReminderMinutes';
  static const _dailyReminder = 'dailyReminder';
  static const _dailyReminderMinutes = 'dailyReminderMinutes';
  static const _pillReminder = 'pillReminder';
  static const _pillReminderMinutes = 'pillReminderMinutes';
  static const _descriptiveReminders = 'descriptiveReminders';
  static const _lockEnabled = 'lockEnabled';
  static const _biometricUnlock = 'biometricUnlock';
  static const _style = 'style';

  static const _allKeys = [
    _name,
    _mode,
    _cycleLength,
    _periodLength,
    _regularity,
    _categories,
    _showPredictions,
    _birthDate,
    _onboardingDone,
    _periodReminder,
    _theme,
    _localeCode,
    _fertileDisclaimerSeen,
    _periodReminderDays,
    _periodReminderMinutes,
    _dailyReminder,
    _dailyReminderMinutes,
    _pillReminder,
    _pillReminderMinutes,
    _descriptiveReminders,
    _lockEnabled,
    _biometricUnlock,
    _style,
  ];

  Stream<UserSettings> watch() =>
      _db.select(_db.prefs).watch().map(_fromRows).distinct();

  Future<UserSettings> load() async =>
      _fromRows(await _db.select(_db.prefs).get());

  Future<void> save(UserSettings s) {
    final values = <String, String?>{
      _name: s.name,
      _mode: s.mode.name,
      _cycleLength: '${s.cycleLength}',
      _periodLength: '${s.periodLength}',
      _regularity: s.regularity.name,
      // Stable order (catalog order) so the stored value is deterministic.
      _categories: LogCategory.values
          .where(s.categories.contains)
          .map((c) => c.name)
          .join(','),
      _showPredictions: '${s.showPredictions}',
      _birthDate: s.birthDate?.toIso(),
      _onboardingDone: '${s.onboardingDone}',
      _periodReminder: '${s.periodReminder}',
      _theme: s.theme.name,
      _localeCode: s.localeCode,
      _fertileDisclaimerSeen: '${s.fertileDisclaimerSeen}',
      _periodReminderDays: '${s.periodReminderDays}',
      _periodReminderMinutes: '${s.periodReminderMinutes}',
      _dailyReminder: '${s.dailyReminder}',
      _dailyReminderMinutes: '${s.dailyReminderMinutes}',
      _pillReminder: '${s.pillReminder}',
      _pillReminderMinutes: '${s.pillReminderMinutes}',
      _descriptiveReminders: '${s.descriptiveReminders}',
      _lockEnabled: '${s.lockEnabled}',
      _biometricUnlock: '${s.biometricUnlock}',
      _style: s.style.name,
    };
    return _db.transaction(() async {
      final toDelete = [
        for (final e in values.entries)
          if (e.value == null) e.key,
      ];
      if (toDelete.isNotEmpty) {
        await (_db.delete(_db.prefs)..where((t) => t.key.isIn(toDelete))).go();
      }
      await _db.batch((b) {
        for (final e in values.entries) {
          final v = e.value;
          if (v == null) continue;
          b.insert(
            _db.prefs,
            PrefsCompanion.insert(key: e.key, value: v),
            mode: InsertMode.insertOrReplace,
          );
        }
      });
    });
  }

  static UserSettings _fromRows(List<PrefRow> rows) {
    final m = {
      for (final r in rows)
        if (_allKeys.contains(r.key)) r.key: r.value,
    };
    const d = UserSettings();

    T enumOr<T extends Enum>(List<T> values, String key, T fallback) =>
        values.asNameMap()[m[key]] ?? fallback;
    bool boolOr(String key, bool fallback) => switch (m[key]) {
      'true' => true,
      'false' => false,
      _ => fallback,
    };
    int intOr(String key, int fallback, int min, int max) {
      final v = int.tryParse(m[key] ?? '');
      return (v != null && v >= min && v <= max) ? v : fallback;
    }

    Day? birthDate;
    final rawBirth = m[_birthDate];
    if (rawBirth != null) {
      try {
        birthDate = Day.parse(rawBirth);
      } on FormatException {
        birthDate = null;
      }
    }

    final rawCategories = m[_categories];
    final byName = LogCategory.values.asNameMap();
    final categories = rawCategories == null
        ? d.categories
        : {
            for (final n in rawCategories.split(','))
              if (byName[n] != null) byName[n]!,
          };

    return UserSettings(
      name: m[_name],
      mode: enumOr(LifeMode.values, _mode, d.mode),
      cycleLength: intOr(_cycleLength, d.cycleLength, 15, 90),
      periodLength: intOr(_periodLength, d.periodLength, 1, 14),
      regularity: enumOr(Regularity.values, _regularity, d.regularity),
      categories: categories,
      showPredictions: boolOr(_showPredictions, d.showPredictions),
      birthDate: birthDate,
      onboardingDone: boolOr(_onboardingDone, d.onboardingDone),
      periodReminder: boolOr(_periodReminder, d.periodReminder),
      theme: enumOr(ThemePref.values, _theme, d.theme),
      localeCode: m[_localeCode],
      fertileDisclaimerSeen: boolOr(
        _fertileDisclaimerSeen,
        d.fertileDisclaimerSeen,
      ),
      periodReminderDays: intOr(
        _periodReminderDays,
        d.periodReminderDays,
        1,
        7,
      ),
      periodReminderMinutes: intOr(
        _periodReminderMinutes,
        d.periodReminderMinutes,
        0,
        1439,
      ),
      dailyReminder: boolOr(_dailyReminder, d.dailyReminder),
      dailyReminderMinutes: intOr(
        _dailyReminderMinutes,
        d.dailyReminderMinutes,
        0,
        1439,
      ),
      pillReminder: boolOr(_pillReminder, d.pillReminder),
      pillReminderMinutes: intOr(
        _pillReminderMinutes,
        d.pillReminderMinutes,
        0,
        1439,
      ),
      descriptiveReminders: boolOr(
        _descriptiveReminders,
        d.descriptiveReminders,
      ),
      lockEnabled: boolOr(_lockEnabled, d.lockEnabled),
      biometricUnlock: boolOr(_biometricUnlock, d.biometricUnlock),
      // Existing and fresh installs without the key get the Fun style.
      style: enumOr(VisualStyle.values, _style, VisualStyle.fun),
    );
  }
}
