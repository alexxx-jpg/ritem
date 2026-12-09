import '../day.dart';

/// Razlike (v dneh) med zaporednimi začetki. [sortedStarts] mora biti urejen.
List<int> cycleLengths(List<Day> sortedStarts) => [
  for (var i = 1; i < sortedStarts.length; i++)
    sortedStarts[i].differenceInDays(sortedStarts[i - 1]),
];

/// Samo cikli dolžine 15..90 (vključno).
List<int> validCycles(List<int> lengths) =>
    lengths.where((l) => l >= 15 && l <= 90).toList();

/// Uteženo povprečje zadnjih do 6 veljavnih ciklov (uteži 1..n, najnovejši
/// ima največjo), zaokroženo na najbližje celo število.
int weightedCycleLength(List<int> validLengths) {
  assert(validLengths.isNotEmpty);
  final recent = validLengths.length > 6
      ? validLengths.sublist(validLengths.length - 6)
      : validLengths;
  var sum = 0;
  var weights = 0;
  for (var i = 0; i < recent.length; i++) {
    sum += recent[i] * (i + 1);
    weights += i + 1;
  }
  return (sum / weights).round();
}
