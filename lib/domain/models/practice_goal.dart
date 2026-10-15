/// Long-form commitments: Sadhana, Novena, Wird, Stoic habit.
/// Part of the frozen Phase 0 contract layer.
library;

import 'tradition_profile.dart';

/// One multi-day or total-count commitment.
class PracticeGoal {
  const PracticeGoal({
    required this.id,
    required this.title,
    required this.tradition,
    required this.instrumentId,
    required this.targetTotalBeads,
    this.accumulatedBeads = 0,
    this.targetDays = 0,
    this.completedDays = 0,
    this.lastCompletedDate,
    required this.createdAt,
    this.note = const LocalizedText.empty(),
  });

  final String id;

  /// e.g. *Sadhana: 108.000 Gayatri*, *Novena de 9 días*, *Wird nocturno*.
  final LocalizedText title;

  final TraditionType tradition;

  /// The instrument practiced toward this goal.
  final String instrumentId;

  /// Total beads promised (`0` when the goal is purely day-based).
  final int targetTotalBeads;

  final int accumulatedBeads;

  /// Days the commitment spans (`0` when the goal is purely count-based).
  final int targetDays;

  final int completedDays;

  /// Date-only stamp of the last day this goal was satisfied.
  final DateTime? lastCompletedDate;

  final DateTime createdAt;

  final LocalizedText note;

  /// 0.0 – 1.0 progress. When both targets are set the *lower* of the two is
  /// reported so the goal only reads as complete once both are satisfied.
  double get progress {
    final ratios = <double>[];
    if (targetTotalBeads > 0) {
      ratios.add((accumulatedBeads / targetTotalBeads).clamp(0.0, 1.0));
    }
    if (targetDays > 0) {
      ratios.add((completedDays / targetDays).clamp(0.0, 1.0));
    }
    if (ratios.isEmpty) return accumulatedBeads > 0 ? 1.0 : 0.0;
    return ratios.reduce((a, b) => a < b ? a : b);
  }

  bool get isComplete {
    final beadTargetMet = targetTotalBeads <= 0 || accumulatedBeads >= targetTotalBeads;
    final dayTargetMet = targetDays <= 0 || completedDays >= targetDays;
    return beadTargetMet && dayTargetMet && (targetTotalBeads > 0 || targetDays > 0);
  }

  int get remainingBeads {
    final left = targetTotalBeads - accumulatedBeads;
    return left < 0 ? 0 : left;
  }

  int get remainingDays {
    final left = targetDays - completedDays;
    return left < 0 ? 0 : left;
  }

  bool get isCountBased => targetTotalBeads > 0;
  bool get isDayBased => targetDays > 0;

  /// True when [date] is the same calendar day as [lastCompletedDate].
  bool wasCompletedOn(DateTime date) {
    final last = lastCompletedDate;
    if (last == null) return false;
    return last.year == date.year && last.month == date.month && last.day == date.day;
  }

  /// Returns a copy with [beads] added to the accumulator.
  PracticeGoal addBeads(int beads) {
    if (beads <= 0) return this;
    return copyWith(accumulatedBeads: accumulatedBeads + beads);
  }

  /// Registers one completed day, ignoring repeat calls on the same date.
  PracticeGoal markDayCompleted(DateTime date) {
    if (wasCompletedOn(date)) return this;
    return copyWith(
      completedDays: completedDays + 1,
      lastCompletedDate: DateTime(date.year, date.month, date.day),
    );
  }

  PracticeGoal copyWith({
    String? id,
    LocalizedText? title,
    TraditionType? tradition,
    String? instrumentId,
    int? targetTotalBeads,
    int? accumulatedBeads,
    int? targetDays,
    int? completedDays,
    Object? lastCompletedDate = _nochange,
    DateTime? createdAt,
    LocalizedText? note,
  }) {
    return PracticeGoal(
      id: id ?? this.id,
      title: title ?? this.title,
      tradition: tradition ?? this.tradition,
      instrumentId: instrumentId ?? this.instrumentId,
      targetTotalBeads: targetTotalBeads ?? this.targetTotalBeads,
      accumulatedBeads: accumulatedBeads ?? this.accumulatedBeads,
      targetDays: targetDays ?? this.targetDays,
      completedDays: completedDays ?? this.completedDays,
      lastCompletedDate: identical(lastCompletedDate, _nochange)
          ? this.lastCompletedDate
          : lastCompletedDate as DateTime?,
      createdAt: createdAt ?? this.createdAt,
      note: note ?? this.note,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'title': title.toMap(),
        'tradition': tradition.id,
        'instrumentId': instrumentId,
        'targetTotalBeads': targetTotalBeads,
        'accumulatedBeads': accumulatedBeads,
        'targetDays': targetDays,
        'completedDays': completedDays,
        'lastCompletedDate': lastCompletedDate?.toIso8601String(),
        'createdAt': createdAt.toIso8601String(),
        'note': note.toMap(),
      };

  factory PracticeGoal.fromMap(Map<dynamic, dynamic> map) => PracticeGoal(
        id: map['id']?.toString() ?? '',
        title: LocalizedText.fromMap(map['title'] as Map<dynamic, dynamic>?),
        tradition: TraditionType.fromId(map['tradition']),
        instrumentId: map['instrumentId']?.toString() ?? '',
        targetTotalBeads: (map['targetTotalBeads'] as num?)?.toInt() ?? 0,
        accumulatedBeads: (map['accumulatedBeads'] as num?)?.toInt() ?? 0,
        targetDays: (map['targetDays'] as num?)?.toInt() ?? 0,
        completedDays: (map['completedDays'] as num?)?.toInt() ?? 0,
        lastCompletedDate: _parseDate(map['lastCompletedDate']),
        createdAt: _parseDate(map['createdAt']) ?? DateTime.now(),
        note: LocalizedText.fromMap(map['note'] as Map<dynamic, dynamic>?),
      );

  Map<String, dynamic> toJson() => toMap();

  factory PracticeGoal.fromJson(Map<dynamic, dynamic> json) =>
      PracticeGoal.fromMap(json);

  @override
  String toString() =>
      'PracticeGoal($id, $accumulatedBeads/$targetTotalBeads beads, '
      '$completedDays/$targetDays days)';
}

const Object _nochange = Object();

DateTime? _parseDate(Object? raw) {
  if (raw == null) return null;
  if (raw is DateTime) return raw;
  if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
  return DateTime.tryParse(raw.toString());
}
