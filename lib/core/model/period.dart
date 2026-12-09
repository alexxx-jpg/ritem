import '../day.dart';

const Object _unset = Object();

class Period {
  const Period({this.id, required this.start, this.end});

  final int? id;
  final Day start;
  final Day? end;

  bool get isOpen => end == null;

  /// Pass `end: null` explicitly to reopen the period.
  Period copyWith({Object? id = _unset, Day? start, Object? end = _unset}) =>
      Period(
        id: identical(id, _unset) ? this.id : id as int?,
        start: start ?? this.start,
        end: identical(end, _unset) ? this.end : end as Day?,
      );

  @override
  bool operator ==(Object other) =>
      other is Period &&
      other.id == id &&
      other.start == start &&
      other.end == end;

  @override
  int get hashCode => Object.hash(id, start, end);

  @override
  String toString() => 'Period($id, $start, $end)';
}
