import 'package:drift/drift.dart';

import '../day.dart';
import '../model/period.dart';
import '../prediction/period_rules.dart';
import '../prediction/predictor.dart';
import 'database.dart';
import 'settings_repository.dart';

/// Napake pri urejanju menstruacij.
sealed class PeriodError implements Exception {
  const PeriodError();
}

/// Datum je v prihodnosti.
final class FutureDate extends PeriodError {
  const FutureDate();
  @override
  String toString() => 'FutureDate';
}

/// Konec je pred začetkom.
final class EndBeforeStart extends PeriodError {
  const EndBeforeStart();
  @override
  String toString() => 'EndBeforeStart';
}

/// Menstruacija bi se prekrivala z [existing].
final class Overlaps extends PeriodError {
  const Overlaps(this.existing);
  final Period existing;
  @override
  String toString() => 'Overlaps($existing)';
}

/// Shramba menstruacij.
///
/// Prekrivanje se preverja z učinkovitim obsegom obstoječih menstruacij
/// ([effectiveEnd]): zaprta `start..end`, odprta in sveža `start..today`,
/// odprta in stara (≥ [kOpenPeriodMaxDays]) `start..start+periodLength−1`.
/// Vse spremembe tečejo v transakciji, zato zavrnjena operacija bazo pusti
/// nespremenjeno.
class PeriodRepository {
  PeriodRepository(this._db, this._settings);

  final AppDatabase _db;
  final SettingsRepository _settings;

  Stream<List<Period>> watchAll() =>
      (_db.select(_db.periods)..orderBy([(t) => OrderingTerm.asc(t.start)]))
          .watch()
          .map((rows) => rows.map(_toPeriod).toList());

  /// Začne novo menstruacijo na dan [day].
  ///
  /// Konec je [assumedEnd], omejen pred najzgodnejšo kasnejšo menstruacijo;
  /// za današnji dan brez kasnejše menstruacije ostane odprta.
  ///
  /// Stare odprte menstruacije (≥ [kOpenPeriodMaxDays] dni) se ob tem zaprejo
  /// na `start + periodLength − 1`.
  Future<Period> startPeriod(Day day, {required Day today}) async {
    if (day.isAfter(today)) throw const FutureDate();
    return _db.transaction(() async {
      final periodLength = (await _settings.load()).periodLength;
      final existing = await _all();
      final later = existing
          .where((p) => p.start.isAfter(day))
          .map((p) => p.start);
      final nextStart = later.isEmpty
          ? null
          : later.reduce((a, b) => a.isBefore(b) ? a : b);
      final end = assumedEnd(day, periodLength, today, nextStart: nextStart);
      final candidate = Period(start: day, end: end);
      _checkOverlap(candidate, existing, periodLength, today);
      for (final p in existing) {
        if (p.isOpen && _isStale(p, today)) {
          await _update(p.copyWith(end: effectiveEnd(p, periodLength, today)));
        }
      }
      final id = await _db
          .into(_db.periods)
          .insert(
            PeriodsCompanion.insert(
              start: day.toIso(),
              end: Value(end?.toIso()),
            ),
          );
      return candidate.copyWith(id: id);
    });
  }

  /// Zaključi menstruacijo [id] na dan [day].
  Future<void> endPeriod(int id, Day day, {required Day today}) async {
    if (day.isAfter(today)) throw const FutureDate();
    return _db.transaction(() async {
      final periodLength = (await _settings.load()).periodLength;
      final existing = await _all();
      final p = existing.firstWhere(
        (e) => e.id == id,
        orElse: () => throw ArgumentError.value(id, 'id', 'no such period'),
      );
      if (day.isBefore(p.start)) throw const EndBeforeStart();
      final updated = p.copyWith(end: day);
      _checkOverlap(updated, existing, periodLength, today);
      await _update(updated);
    });
  }

  /// Vstavi ([Period.id] `null`) ali posodobi menstruacijo [p].
  Future<void> upsert(Period p, {required Day today}) async {
    final end = p.end;
    if (p.start.isAfter(today) || (end != null && end.isAfter(today))) {
      throw const FutureDate();
    }
    if (end != null && end.isBefore(p.start)) throw const EndBeforeStart();
    return _db.transaction(() async {
      final periodLength = (await _settings.load()).periodLength;
      final existing = await _all();
      if (p.id != null && !existing.any((e) => e.id == p.id)) {
        throw ArgumentError.value(p.id, 'p.id', 'no such period');
      }
      _checkOverlap(p, existing, periodLength, today);
      if (p.id == null) {
        await _db
            .into(_db.periods)
            .insert(
              PeriodsCompanion.insert(
                start: p.start.toIso(),
                end: Value(end?.toIso()),
              ),
            );
      } else {
        await _update(p);
      }
    });
  }

  /// Zamenja vse menstruacije z nizi dni iz [days] ([periodsFromDays]).
  ///
  /// Sveža odprta menstruacija ostane odprta, če njen niz seže do [today].
  /// Zapisov (`LogEntries`) ne spreminja. Zavrnitev pusti bazo nespremenjeno.
  Future<void> replaceAllFromDays(Set<Day> days, {required Day today}) async {
    if (days.any((d) => d.isAfter(today))) throw const FutureDate();
    return _db.transaction(() async {
      final existing = await _all();
      // Največ ena menstruacija je odprta in sveža; vzamemo prvo.
      final fresh = existing.where((p) => p.isOpen && !_isStale(p, today));
      final Day? openStart = fresh.isEmpty ? null : fresh.first.start;
      await _db.delete(_db.periods).go();
      for (final p in periodsFromDays(
        days,
        today: today,
        openStart: openStart,
        // Niz do danes ostane odprt, razen če je bila menstruacija danes
        // izrecno končana (»končala«).
        openRunEndingToday: !existing.any((p) => p.end == today),
      )) {
        await _db
            .into(_db.periods)
            .insert(
              PeriodsCompanion.insert(
                start: p.start.toIso(),
                end: Value(p.end?.toIso()),
              ),
            );
      }
    });
  }

  Future<void> delete(int id) =>
      (_db.delete(_db.periods)..where((t) => t.id.equals(id))).go();

  Future<List<Period>> _all() async =>
      (await _db.select(_db.periods).get()).map(_toPeriod).toList();

  Future<void> _update(Period p) =>
      (_db.update(_db.periods)..where((t) => t.id.equals(p.id!))).write(
        PeriodsCompanion(
          start: Value(p.start.toIso()),
          end: Value(p.end?.toIso()),
        ),
      );

  static bool _isStale(Period p, Day today) =>
      today.differenceInDays(p.start) >= kOpenPeriodMaxDays;

  /// Vrže [Overlaps], če se učinkoviti obseg [candidate] seka z učinkovitim
  /// obsegom katere koli druge menstruacije v [existing].
  static void _checkOverlap(
    Period candidate,
    List<Period> existing,
    int periodLength,
    Day today,
  ) {
    final cStart = candidate.start;
    final cEnd = effectiveEnd(candidate, periodLength, today);
    for (final other in existing) {
      if (candidate.id != null && other.id == candidate.id) continue;
      final oEnd = effectiveEnd(other, periodLength, today);
      if (cStart.isSameOrBefore(oEnd) && other.start.isSameOrBefore(cEnd)) {
        throw Overlaps(other);
      }
    }
  }

  static Period _toPeriod(PeriodRow r) => Period(
    id: r.id,
    start: Day.parse(r.start),
    end: r.end == null ? null : Day.parse(r.end!),
  );
}
