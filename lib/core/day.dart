/// Koledarski datum brez časa in časovnega pasu.
///
/// Interno računanje poteka prek `DateTime.utc`, zato DST prehodi ne vplivajo
/// na razlike in premike dni.
class Day implements Comparable<Day> {
  const Day(this.year, this.month, this.day)
    : assert(month >= 1 && month <= 12),
      assert(day >= 1 && day <= 31);

  /// Lokalni koledarski dan, ki ustreza [local] (čas se zavrže).
  factory Day.fromDateTime(DateTime local) =>
      Day(local.year, local.month, local.day);

  /// Razčleni `yyyy-MM-dd`. Vrne [FormatException] za neveljaven vnos.
  factory Day.parse(String iso) {
    final match = _isoPattern.firstMatch(iso);
    if (match == null) {
      throw FormatException('Neveljaven datum (pričakovano yyyy-MM-dd)', iso);
    }
    final year = int.parse(match.group(1)!);
    final month = int.parse(match.group(2)!);
    final day = int.parse(match.group(3)!);
    final candidate = DateTime.utc(year, month, day);
    if (candidate.year != year ||
        candidate.month != month ||
        candidate.day != day) {
      throw FormatException('Neveljaven koledarski datum', iso);
    }
    return Day(year, month, day);
  }

  static final RegExp _isoPattern = RegExp(r'^(\d{4})-(\d{2})-(\d{2})$');

  final int year;
  final int month;
  final int day;

  /// Dan, ki je [n] dni po tem (n je lahko negativen).
  Day addDays(int n) {
    final shifted = DateTime.utc(year, month, day + n);
    return Day(shifted.year, shifted.month, shifted.day);
  }

  /// Dan v tednu: 1 = ponedeljek … 7 = nedelja.
  int get weekday => _utc.weekday;

  /// Število dni v tem mesecu.
  int get daysInMonth => DateTime.utc(year, month + 1, 0).day;

  /// Prvi dan tega meseca.
  Day get firstOfMonth => Day(year, month, 1);

  /// Isti dan v mesecu [n] mesecev stran, omejen na dolžino ciljnega meseca.
  Day plusMonths(int n) {
    final target = DateTime.utc(year, month + n, 1);
    final last = DateTime.utc(target.year, target.month + 1, 0).day;
    return Day(target.year, target.month, day > last ? last : day);
  }

  /// Število dni `this − other` (lahko negativno).
  int differenceInDays(Day other) {
    final ms = _utc.difference(other._utc).inMilliseconds;
    return (ms / Duration.millisecondsPerDay).round();
  }

  bool isBefore(Day other) => compareTo(other) < 0;
  bool isAfter(Day other) => compareTo(other) > 0;
  bool isSameOrBefore(Day other) => compareTo(other) <= 0;
  bool isSameOrAfter(Day other) => compareTo(other) >= 0;

  /// Lokalna polnoč tega dne. Uporabljajte samo za prikaz.
  DateTime toDateTime() => DateTime(year, month, day);

  /// ISO zapis `yyyy-MM-dd`.
  String toIso() =>
      '${year.toString().padLeft(4, '0')}-'
      '${month.toString().padLeft(2, '0')}-'
      '${day.toString().padLeft(2, '0')}';

  DateTime get _utc => DateTime.utc(year, month, day);

  @override
  int compareTo(Day other) {
    if (year != other.year) return year.compareTo(other.year);
    if (month != other.month) return month.compareTo(other.month);
    return day.compareTo(other.day);
  }

  @override
  bool operator ==(Object other) =>
      other is Day &&
      other.year == year &&
      other.month == month &&
      other.day == day;

  @override
  int get hashCode => Object.hash(year, month, day);

  @override
  String toString() => toIso();
}
