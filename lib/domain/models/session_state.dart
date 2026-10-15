/// In-flight practice session + immutable completion log.
/// Part of the frozen Phase 0 contract layer.
library;

/// The persistable state of one bead-counting session.
///
/// Written to disk on *every* bead transition by the storage layer, so it must
/// stay small and JSON-cheap.
class SessionState {
  SessionState({
    required this.instrumentId,
    this.currentNodeIndex = 0,
    this.currentRound = 1,
    this.isReversedDirection = false,
    this.totalBeadsInSession = 0,
    this.elapsedSeconds = 0,
    required this.startedAt,
    DateTime? lastUpdatedAt,
    this.activeGoalId,
    this.isCompleted = false,
  }) : lastUpdatedAt = lastUpdatedAt ?? startedAt;

  /// Id of the [InstrumentTemplate] being practiced.
  final String instrumentId;

  /// Zero-based index into `InstrumentTemplate.nodes`.
  final int currentNodeIndex;

  /// 1-based round / pass counter.
  final int currentRound;

  /// True once the Sumeru turnaround has flipped traversal (mala practice).
  final bool isReversedDirection;

  /// Number of bead transitions performed in this session. Incremented by one
  /// for every successful `advance`, decremented by one for every `stepBack`.
  final int totalBeadsInSession;

  final int elapsedSeconds;

  final DateTime startedAt;
  final DateTime lastUpdatedAt;

  /// Optional [PracticeGoal] this session contributes to.
  final String? activeGoalId;

  /// True once a linear instrument has reached its closing node.
  final bool isCompleted;

  SessionState copyWith({
    String? instrumentId,
    int? currentNodeIndex,
    int? currentRound,
    bool? isReversedDirection,
    int? totalBeadsInSession,
    int? elapsedSeconds,
    DateTime? startedAt,
    DateTime? lastUpdatedAt,
    Object? activeGoalId = _unset,
    bool? isCompleted,
  }) {
    return SessionState(
      instrumentId: instrumentId ?? this.instrumentId,
      currentNodeIndex: currentNodeIndex ?? this.currentNodeIndex,
      currentRound: currentRound ?? this.currentRound,
      isReversedDirection: isReversedDirection ?? this.isReversedDirection,
      totalBeadsInSession: totalBeadsInSession ?? this.totalBeadsInSession,
      elapsedSeconds: elapsedSeconds ?? this.elapsedSeconds,
      startedAt: startedAt ?? this.startedAt,
      lastUpdatedAt: lastUpdatedAt ?? this.lastUpdatedAt,
      activeGoalId:
          identical(activeGoalId, _unset) ? this.activeGoalId : activeGoalId as String?,
      isCompleted: isCompleted ?? this.isCompleted,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'instrumentId': instrumentId,
        'currentNodeIndex': currentNodeIndex,
        'currentRound': currentRound,
        'isReversedDirection': isReversedDirection,
        'totalBeadsInSession': totalBeadsInSession,
        'elapsedSeconds': elapsedSeconds,
        'startedAt': startedAt.toIso8601String(),
        'lastUpdatedAt': lastUpdatedAt.toIso8601String(),
        'activeGoalId': activeGoalId,
        'isCompleted': isCompleted,
      };

  factory SessionState.fromMap(Map<dynamic, dynamic> map) {
    final startedAt = _parseDate(map['startedAt']) ?? DateTime.now();
    return SessionState(
      instrumentId: map['instrumentId']?.toString() ?? '',
      currentNodeIndex: (map['currentNodeIndex'] as num?)?.toInt() ?? 0,
      currentRound: (map['currentRound'] as num?)?.toInt() ?? 1,
      isReversedDirection: map['isReversedDirection'] == true,
      totalBeadsInSession: (map['totalBeadsInSession'] as num?)?.toInt() ?? 0,
      elapsedSeconds: (map['elapsedSeconds'] as num?)?.toInt() ?? 0,
      startedAt: startedAt,
      lastUpdatedAt: _parseDate(map['lastUpdatedAt']) ?? startedAt,
      activeGoalId: map['activeGoalId']?.toString(),
      isCompleted: map['isCompleted'] == true,
    );
  }

  Map<String, dynamic> toJson() => toMap();

  factory SessionState.fromJson(Map<dynamic, dynamic> json) =>
      SessionState.fromMap(json);

  @override
  String toString() => 'SessionState($instrumentId, node: $currentNodeIndex, '
      'round: $currentRound, reversed: $isReversedDirection, '
      'beads: $totalBeadsInSession)';
}

/// One finished practice session, appended to the history log.
class CompletionLog {
  const CompletionLog({
    required this.id,
    required this.instrumentId,
    required this.beadsCounted,
    required this.roundsCompleted,
    required this.startedAt,
    required this.endedAt,
    this.goalId,
  });

  final String id;
  final String instrumentId;
  final int beadsCounted;
  final int roundsCompleted;
  final DateTime startedAt;
  final DateTime endedAt;

  /// Optional [PracticeGoal] this session was dedicated to.
  final String? goalId;

  Duration get duration => endedAt.difference(startedAt);

  int get durationSeconds => duration.inSeconds;

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'instrumentId': instrumentId,
        'goalId': goalId,
        'beadsCounted': beadsCounted,
        'roundsCompleted': roundsCompleted,
        'startedAt': startedAt.toIso8601String(),
        'endedAt': endedAt.toIso8601String(),
      };

  factory CompletionLog.fromMap(Map<dynamic, dynamic> map) {
    final startedAt = _parseDate(map['startedAt']) ?? DateTime.now();
    return CompletionLog(
      id: map['id']?.toString() ?? '',
      instrumentId: map['instrumentId']?.toString() ?? '',
      goalId: map['goalId']?.toString(),
      beadsCounted: (map['beadsCounted'] as num?)?.toInt() ?? 0,
      roundsCompleted: (map['roundsCompleted'] as num?)?.toInt() ?? 0,
      startedAt: startedAt,
      endedAt: _parseDate(map['endedAt']) ?? startedAt,
    );
  }

  Map<String, dynamic> toJson() => toMap();

  factory CompletionLog.fromJson(Map<dynamic, dynamic> json) =>
      CompletionLog.fromMap(json);
}

const Object _unset = Object();

DateTime? _parseDate(Object? raw) {
  if (raw == null) return null;
  if (raw is DateTime) return raw;
  if (raw is int) return DateTime.fromMillisecondsSinceEpoch(raw);
  return DateTime.tryParse(raw.toString());
}
