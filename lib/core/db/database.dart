import 'package:drift/drift.dart';

part 'database.g.dart';

/// Menstruacije. `start`/`end` sta ISO datuma (`yyyy-MM-dd`).
@DataClassName('PeriodRow')
class Periods extends Table {
  IntColumn get id => integer().autoIncrement()();
  TextColumn get start => text().unique()();
  TextColumn get end => text().nullable()();
}

/// Dnevni vnosi. `category` je ime enuma [LogCategory]; temperatura je
/// zapisana kot npr. `"36.55"`, opomba kot ena vrstica z besedilom.
@DataClassName('LogEntryRow')
class LogEntries extends Table {
  TextColumn get day => text()();
  TextColumn get category => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {day, category, value};
}

/// Nastavitve kot pari ključ/vrednost.
@DataClassName('PrefRow')
class Prefs extends Table {
  TextColumn get key => text()();
  TextColumn get value => text()();

  @override
  Set<Column<Object>> get primaryKey => {key};
}

@DriftDatabase(tables: [Periods, LogEntries, Prefs])
class AppDatabase extends _$AppDatabase {
  AppDatabase(super.e);

  @override
  int get schemaVersion => 1;
}
