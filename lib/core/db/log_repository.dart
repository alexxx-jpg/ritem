import 'package:drift/drift.dart';

import '../day.dart';
import '../model/enums.dart';
import '../model/log_category.dart';
import 'database.dart';

/// Vsi zapisi enega dne in kategorije, za vpoglede.
typedef LogRecord = ({Day day, LogCategory category, String value});

/// Dnevni vnosi (simptomi, temperatura, opombe).
class LogRepository {
  LogRepository(this._db);

  final AppDatabase _db;

  /// Vnosi za [day], po kategorijah; vrednosti v vrstnem redu kataloga.
  /// Kategorije brez vnosov v slovarju ne nastopajo.
  Stream<Map<LogCategory, List<String>>> watchDay(Day day) {
    final iso = day.toIso();
    return (_db.select(
      _db.logEntries,
    )..where((t) => t.day.equals(iso))).watch().map(_group);
  }

  /// Vsi zapisi, urejeni po dnevu. Neznane kategorije so izpuščene.
  Stream<List<LogRecord>> watchAll() {
    final byName = LogCategory.values.asNameMap();
    return (_db.select(
      _db.logEntries,
    )..orderBy([(t) => OrderingTerm.asc(t.day)])).watch().map(
      (rows) => [
        for (final r in rows)
          if (byName[r.category] case final c?)
            (day: Day.parse(r.day), category: c, value: r.value),
      ],
    );
  }

  Stream<Set<Day>> watchDaysWithEntries() {
    final q = _db.selectOnly(_db.logEntries, distinct: true)
      ..addColumns([_db.logEntries.day]);
    return q.watch().map(
      (rows) => {for (final r in rows) Day.parse(r.read(_db.logEntries.day)!)},
    );
  }

  /// Dnevi z vsaj enim zapisom kategorije [c].
  Stream<Set<Day>> watchDaysWithCategory(LogCategory c) {
    final q = _db.selectOnly(_db.logEntries, distinct: true)
      ..addColumns([_db.logEntries.day])
      ..where(_db.logEntries.category.equals(c.name));
    return q.watch().map(
      (rows) => {for (final r in rows) Day.parse(r.read(_db.logEntries.day)!)},
    );
  }

  /// `single`: nastavi [value] (zamenja prejšnjo) ali jo odstrani, če je že
  /// izbrana. `multi`: doda ali odstrani [value].
  Future<void> toggle(Day day, LogCategory c, String value) async {
    if (c.kind != LogCategoryKind.single && c.kind != LogCategoryKind.multi) {
      throw ArgumentError.value(c, 'c', 'not a single/multi category');
    }
    if (!c.options.contains(value)) {
      throw ArgumentError.value(value, 'value', 'unknown option for $c');
    }
    final iso = day.toIso();
    return _db.transaction(() async {
      final existing = await (_db.select(
        _db.logEntries,
      )..where((t) => t.day.equals(iso) & t.category.equals(c.name))).get();
      final selected = existing.any((r) => r.value == value);
      if (selected) {
        await _deleteValue(iso, c, value);
        return;
      }
      if (c.kind == LogCategoryKind.single) await _deleteCategory(iso, c);
      await _insert(iso, c, value);
    });
  }

  /// Nastavi bazalno temperaturo ([kMinTemperature]–[kMaxTemperature]);
  /// `null` jo izbriše.
  Future<void> setTemperature(Day day, double? celsius) async {
    if (celsius != null &&
        (celsius.isNaN ||
            celsius < kMinTemperature ||
            celsius > kMaxTemperature)) {
      throw ArgumentError.value(
        celsius,
        'celsius',
        'must be between $kMinTemperature and $kMaxTemperature',
      );
    }
    return _replace(
      day.toIso(),
      LogCategory.temperature,
      celsius?.toStringAsFixed(2),
    );
  }

  /// Nastavi opombo; prazno ali samo presledki jo izbriše.
  Future<void> setNote(Day day, String? text) => _replace(
    day.toIso(),
    LogCategory.notes,
    (text == null || text.trim().isEmpty) ? null : text,
  );

  Future<void> _replace(String iso, LogCategory c, String? value) =>
      _db.transaction(() async {
        await _deleteCategory(iso, c);
        if (value != null) await _insert(iso, c, value);
      });

  Future<void> _insert(String iso, LogCategory c, String value) => _db
      .into(_db.logEntries)
      .insert(
        LogEntriesCompanion.insert(day: iso, category: c.name, value: value),
        mode: InsertMode.insertOrIgnore,
      );

  Future<int> _deleteCategory(String iso, LogCategory c) => (_db.delete(
    _db.logEntries,
  )..where((t) => t.day.equals(iso) & t.category.equals(c.name))).go();

  Future<int> _deleteValue(String iso, LogCategory c, String value) =>
      (_db.delete(_db.logEntries)..where(
            (t) =>
                t.day.equals(iso) &
                t.category.equals(c.name) &
                t.value.equals(value),
          ))
          .go();

  static Map<LogCategory, List<String>> _group(List<LogEntryRow> rows) {
    final byName = LogCategory.values.asNameMap();
    final out = <LogCategory, List<String>>{};
    for (final r in rows) {
      final c = byName[r.category];
      if (c == null) continue; // unknown category from a newer version
      out.putIfAbsent(c, () => []).add(r.value);
    }
    for (final e in out.entries) {
      final order = e.key.options;
      if (order.isEmpty) continue;
      int rank(String v) {
        final i = order.indexOf(v);
        return i < 0 ? order.length : i;
      }

      e.value.sort((a, b) => rank(a).compareTo(rank(b)));
    }
    return out;
  }
}
