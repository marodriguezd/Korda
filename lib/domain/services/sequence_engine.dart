/// The Korda **Graph / State-Machine Sequence Engine**.
///
/// Pure Dart, side-effect free and deterministic: given an
/// [InstrumentTemplate] and a [SessionState] it computes the next state.
/// No Flutter, no I/O, no ambient clocks beyond the optional `now` argument —
/// which is why it is exhaustively unit-testable.
///
/// ## Canonical traversal semantics
///
/// ### [InstrumentTopology.circularLoop] (japa mala, tasbih, focus rope)
/// Node `0` is normally the head terminal (Guru / Imam / Cross). The counting
/// beads are `1 .. lastIndex`.
///
/// * `startSession` seats the practitioner on the head terminal.
/// * While `isReversedDirection == false`, `advance` walks `+1` per touch.
/// * Reaching `lastIndex` closes a round: `currentRound` increments and a
///   [LoopCompletedEvent] fires. When `reverseOnLoop == true` the engine does
///   **not** cross the head bead — it flips traversal (`isReversedDirection`
///   becomes `true`) and steps back to `lastIndex - 1`, firing a
///   [GuruTurnaroundEvent] (the *Sumeru turnaround*).
/// * While reversed the engine walks `-1` per touch. Arriving at the first
///   counting bead closes the round and flips back to forward, so the cord
///   ping-pongs and the head bead is never re-counted.
/// * When `reverseOnLoop == false` the round simply restarts at the first
///   counting bead (skipping the head terminal).
///
/// ### [InstrumentTopology.branchedRosary] (rosary, chotki)
/// Strict linear traversal `0 .. lastIndex`. Landing on the last node flags
/// `SessionState.isCompleted` and fires [SequenceEventType.instrumentCompleted].
///
/// ### `totalBeadsInSession`
/// Increments by one for every transition that lands on a new node, and
/// decrements by one (floored at zero) for every `stepBack` that moves.
library;

import '../models/bead_node.dart';
import '../models/instrument_template.dart';
import '../models/session_state.dart';

/// What happened during one engine transition.
enum SequenceEventType {
  /// Nothing moved (empty instrument, or already at a terminal).
  noChange,

  /// Moved forward onto a new node.
  beadAdvanced,

  /// Moved backward onto the previous node.
  beadRetreated,

  /// A full round / pass was completed.
  roundCompleted,

  /// The cord was flipped at the head bead (mala practice).
  guruTurnaround,

  /// A linear instrument reached its closing node.
  instrumentCompleted,
}

/// Emitted whenever a round of a circular instrument closes.
class LoopCompletedEvent {
  const LoopCompletedEvent({
    required this.instrumentId,
    required this.completedRound,
    required this.beadsInRound,
    required this.willReverse,
  });

  final String instrumentId;

  /// The 1-based round that just finished.
  final int completedRound;

  /// Number of counting beads covered by that round.
  final int beadsInRound;

  /// True when the engine is about to flip traversal direction.
  final bool willReverse;

  @override
  String toString() =>
      'LoopCompletedEvent($instrumentId, round $completedRound, $beadsInRound beads, '
      'willReverse: $willReverse)';
}

/// Emitted on the *Sumeru turnaround* — the 180° flip at the head bead.
class GuruTurnaroundEvent {
  const GuruTurnaroundEvent({
    required this.instrumentId,
    required this.round,
    required this.fromNodeIndex,
    required this.toNodeIndex,
    required this.nowReversed,
  });

  final String instrumentId;

  /// The new (1-based) round that has just begun.
  final int round;

  final int fromNodeIndex;
  final int toNodeIndex;

  /// Direction after the flip.
  final bool nowReversed;

  @override
  String toString() => 'GuruTurnaroundEvent($instrumentId, round $round, '
      '$fromNodeIndex -> $toNodeIndex, reversed: $nowReversed)';
}

/// The result of one transition: the new state plus everything the UI, the
/// sensory layer and the goals tracker need to react to it.
class SequenceTransition {
  const SequenceTransition({
    required this.previousState,
    required this.state,
    required this.events,
    this.node,
    this.loopCompletedEvent,
    this.guruTurnaroundEvent,
  });

  final SessionState previousState;
  final SessionState state;
  final List<SequenceEventType> events;

  /// The node the session now sits on.
  final BeadNode? node;

  final LoopCompletedEvent? loopCompletedEvent;
  final GuruTurnaroundEvent? guruTurnaroundEvent;

  bool get didMove => events.contains(SequenceEventType.beadAdvanced) ||
      events.contains(SequenceEventType.beadRetreated);

  bool get didAdvance => events.contains(SequenceEventType.beadAdvanced);
  bool get didRetreat => events.contains(SequenceEventType.beadRetreated);
  bool get isRoundBoundary => events.contains(SequenceEventType.roundCompleted);
  bool get isTurnaround => guruTurnaroundEvent != null;
  bool get isInstrumentComplete =>
      events.contains(SequenceEventType.instrumentCompleted);

  /// Node type reached — drives haptics / click selection in `lib/sensory/`.
  BeadNodeType get feedbackNodeType =>
      node?.nodeType ?? BeadNodeType.standardBead;

  @override
  String toString() => 'SequenceTransition(${events.map((e) => e.name).join(', ')}, '
      'node: ${state.currentNodeIndex}, round: ${state.currentRound})';
}

/// Deterministic graph traversal for every Korda instrument.
class SequenceEngine {
  const SequenceEngine();

  // ---------------------------------------------------------------------------
  // Session lifecycle
  // ---------------------------------------------------------------------------

  /// Creates a fresh session seated on the head terminal (or node `0`).
  SessionState startSession(
    InstrumentTemplate template, {
    String? goalId,
    DateTime? now,
  }) {
    final at = now ?? DateTime.now();
    return SessionState(
      instrumentId: template.id,
      currentNodeIndex: template.headIndex ?? 0,
      currentRound: 1,
      isReversedDirection: false,
      totalBeadsInSession: 0,
      elapsedSeconds: 0,
      startedAt: at,
      lastUpdatedAt: at,
      activeGoalId: goalId,
      isCompleted: false,
    );
  }

  /// Alias of [startSession] for the "Restart" action.
  SessionState reset(
    InstrumentTemplate template, {
    String? goalId,
    DateTime? now,
  }) =>
      startSession(template, goalId: goalId, now: now);

  /// Updates the wall-clock fields of [current] without touching the cursor.
  SessionState tick(SessionState current, DateTime now) {
    final elapsed = now.difference(current.startedAt).inSeconds;
    return current.copyWith(
      elapsedSeconds: elapsed < 0 ? 0 : elapsed,
      lastUpdatedAt: now,
    );
  }

  // ---------------------------------------------------------------------------
  // Core transitions
  // ---------------------------------------------------------------------------

  /// Advances one bead. See the library docs for exact semantics.
  SessionState advance(InstrumentTemplate template, SessionState current) =>
      _advance(template, current, null).state;

  /// Steps back one bead (local undo, preserving traversal direction).
  SessionState stepBack(InstrumentTemplate template, SessionState current) =>
      _stepBack(template, current, null).state;

  /// [advance] plus the transition descriptor consumed by UI + sensory layers.
  SequenceTransition advanceDetailed(
    InstrumentTemplate template,
    SessionState current, {
    DateTime? now,
  }) =>
      _advance(template, current, now);

  /// [stepBack] plus the transition descriptor.
  SequenceTransition stepBackDetailed(
    InstrumentTemplate template,
    SessionState current, {
    DateTime? now,
  }) =>
      _stepBack(template, current, now);

  /// Jumps to an arbitrary node index (mini-map tap). Never fires turnaround
  /// events; it is an explicit navigation, not a bead touch.
  SequenceTransition jumpTo(
    InstrumentTemplate template,
    SessionState current,
    int index, {
    DateTime? now,
  }) {
    final at = now ?? DateTime.now();
    if (template.nodes.isEmpty) {
      return SequenceTransition(
        previousState: current,
        state: current,
        events: const [SequenceEventType.noChange],
      );
    }
    final target = index.clamp(0, template.lastIndex);
    final next = current.copyWith(
      currentNodeIndex: target,
      lastUpdatedAt: at,
      isCompleted: !template.isCircularLoop && target == template.lastIndex,
    );
    return SequenceTransition(
      previousState: current,
      state: next,
      events: target == current.currentNodeIndex
          ? const [SequenceEventType.noChange]
          : const [SequenceEventType.beadAdvanced],
      node: template.nodeAt(target),
    );
  }

  /// Infers the event list by diffing two states. Pure and clock-free — handy
  /// for replaying a restored session from disk.
  SequenceTransition describe(
    InstrumentTemplate template,
    SessionState from,
    SessionState to,
  ) {
    final events = <SequenceEventType>[];
    if (to.currentRound > from.currentRound) {
      events.add(SequenceEventType.roundCompleted);
    }
    if (to.isReversedDirection != from.isReversedDirection) {
      events.add(SequenceEventType.guruTurnaround);
    }
    if (to.currentNodeIndex > from.currentNodeIndex) {
      events.add(SequenceEventType.beadAdvanced);
    } else if (to.currentNodeIndex < from.currentNodeIndex) {
      events.add(SequenceEventType.beadRetreated);
    }
    if (to.isCompleted && !from.isCompleted) {
      events.add(SequenceEventType.instrumentCompleted);
    }
    if (events.isEmpty) events.add(SequenceEventType.noChange);
    return SequenceTransition(
      previousState: from,
      state: to,
      events: events,
      node: template.nodeAt(to.currentNodeIndex),
    );
  }

  // ---------------------------------------------------------------------------
  // Geometry helpers (used by the mini-map and progress read-outs)
  // ---------------------------------------------------------------------------

  /// Index of the first counting bead — the head terminal is never re-counted.
  int firstCountingIndex(InstrumentTemplate template) {
    final head = template.headIndex;
    if (head == null) return 0;
    return head + 1 <= template.lastIndex ? head + 1 : head;
  }

  /// Counting beads covered by one round of [template].
  int roundLength(InstrumentTemplate template) {
    if (!template.isCircularLoop) return template.countableNodeCount;
    return template.countingBeadsPerRound;
  }

  /// How many counting beads of the current round have been touched.
  int beadsElapsedInRound(InstrumentTemplate template, SessionState state) {
    if (template.nodes.isEmpty) return 0;
    final last = template.lastIndex;
    final first = firstCountingIndex(template);
    final node = state.currentNodeIndex.clamp(0, last);
    if (!template.isCircularLoop) {
      // Linear instruments start counting on their first node.
      return node + 1;
    }
    if (state.isReversedDirection) {
      final elapsed = (last - 1) - node;
      return elapsed < 0 ? 0 : elapsed;
    }
    final elapsed = node - first + 1;
    return elapsed < 0 ? 0 : elapsed;
  }

  /// Progress through the current round, `0.0 .. 1.0`.
  double roundProgress(InstrumentTemplate template, SessionState state) {
    final length = roundLength(template);
    if (length <= 0) return 0;
    final elapsed = beadsElapsedInRound(template, state);
    return (elapsed / length).clamp(0.0, 1.0);
  }

  /// Beads still ahead in the current round.
  int beadsRemainingInRound(InstrumentTemplate template, SessionState state) {
    final left = roundLength(template) - beadsElapsedInRound(template, state);
    return left < 0 ? 0 : left;
  }

  // ---------------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------------

  SequenceTransition _advance(
    InstrumentTemplate template,
    SessionState current,
    DateTime? now,
  ) {
    final at = now ?? DateTime.now();
    if (template.nodes.isEmpty) return _noChange(current, template, at);

    final last = template.lastIndex;
    final first = firstCountingIndex(template);
    final nodeIndex = current.currentNodeIndex.clamp(0, last);

    if (template.isCircularLoop) {
      return _advanceCircular(template, current, nodeIndex, first, last, at);
    }
    return _advanceLinear(template, current, nodeIndex, last, at);
  }

  SequenceTransition _advanceCircular(
    InstrumentTemplate template,
    SessionState current,
    int nodeIndex,
    int first,
    int last,
    DateTime at,
  ) {
    // Heal a reversed flag on a template that never reverses.
    if (current.isReversedDirection && !template.reverseOnLoop) {
      return _moved(
        template,
        current,
        current.copyWith(
          currentNodeIndex: first,
          isReversedDirection: false,
          totalBeadsInSession: current.totalBeadsInSession + 1,
          lastUpdatedAt: at,
        ),
        const [SequenceEventType.beadAdvanced],
        at,
      );
    }

    if (!current.isReversedDirection) {
      if (nodeIndex < last) {
        return _moved(
          template,
          current,
          current.copyWith(
            currentNodeIndex: nodeIndex + 1,
            totalBeadsInSession: current.totalBeadsInSession + 1,
            lastUpdatedAt: at,
          ),
          const [SequenceEventType.beadAdvanced],
          at,
        );
      }

      // At the last counting bead: the round closes here.
      final round = current.currentRound + 1;
      final loopEvent = LoopCompletedEvent(
        instrumentId: template.id,
        completedRound: current.currentRound,
        beadsInRound: roundLength(template),
        willReverse: template.reverseOnLoop,
      );

      if (template.reverseOnLoop) {
        final target = (last - 1) < first ? first : last - 1;
        return _moved(
          template,
          current,
          current.copyWith(
            currentNodeIndex: target,
            currentRound: round,
            isReversedDirection: true,
            totalBeadsInSession: current.totalBeadsInSession + 1,
            lastUpdatedAt: at,
          ),
          const [
            SequenceEventType.beadAdvanced,
            SequenceEventType.roundCompleted,
            SequenceEventType.guruTurnaround,
          ],
          at,
          loopEvent: loopEvent,
          guruEvent: GuruTurnaroundEvent(
            instrumentId: template.id,
            round: round,
            fromNodeIndex: nodeIndex,
            toNodeIndex: target,
            nowReversed: true,
          ),
        );
      }

      final target = first > last ? last : first;
      return _moved(
        template,
        current,
        current.copyWith(
          currentNodeIndex: target,
          currentRound: round,
          totalBeadsInSession: current.totalBeadsInSession + 1,
          lastUpdatedAt: at,
        ),
        const [
          SequenceEventType.beadAdvanced,
          SequenceEventType.roundCompleted,
        ],
        at,
        loopEvent: loopEvent,
      );
    }

    // Reversed traversal: walk back toward the head, then flip forward again.
    if (nodeIndex > first) {
      return _moved(
        template,
        current,
        current.copyWith(
          currentNodeIndex: nodeIndex - 1,
          totalBeadsInSession: current.totalBeadsInSession + 1,
          lastUpdatedAt: at,
        ),
        const [SequenceEventType.beadAdvanced],
        at,
      );
    }

    final round = current.currentRound + 1;
    final loopEvent = LoopCompletedEvent(
      instrumentId: template.id,
      completedRound: current.currentRound,
      beadsInRound: roundLength(template),
      willReverse: template.reverseOnLoop,
    );
    final target = (first + 1) > last ? last : first + 1;
    return _moved(
      template,
      current,
      current.copyWith(
        currentNodeIndex: target,
        currentRound: round,
        isReversedDirection: false,
        totalBeadsInSession: current.totalBeadsInSession + 1,
        lastUpdatedAt: at,
      ),
      const [
        SequenceEventType.beadAdvanced,
        SequenceEventType.roundCompleted,
        SequenceEventType.guruTurnaround,
      ],
      at,
      loopEvent: loopEvent,
      guruEvent: GuruTurnaroundEvent(
        instrumentId: template.id,
        round: round,
        fromNodeIndex: nodeIndex,
        toNodeIndex: target,
        nowReversed: false,
      ),
    );
  }

  SequenceTransition _advanceLinear(
    InstrumentTemplate template,
    SessionState current,
    int nodeIndex,
    int last,
    DateTime at,
  ) {
    if (current.isCompleted || nodeIndex >= last) {
      return _noChange(current, template, at);
    }
    final target = nodeIndex + 1;
    final completed = target == last;
    return _moved(
      template,
      current,
      current.copyWith(
        currentNodeIndex: target,
        totalBeadsInSession: current.totalBeadsInSession + 1,
        lastUpdatedAt: at,
        isCompleted: completed,
      ),
      completed
          ? const [
              SequenceEventType.beadAdvanced,
              SequenceEventType.instrumentCompleted,
            ]
          : const [SequenceEventType.beadAdvanced],
      at,
    );
  }

  SequenceTransition _stepBack(
    InstrumentTemplate template,
    SessionState current,
    DateTime? now,
  ) {
    final at = now ?? DateTime.now();
    if (template.nodes.isEmpty) return _noChange(current, template, at);

    final last = template.lastIndex;
    final first = firstCountingIndex(template);
    final nodeIndex = current.currentNodeIndex.clamp(0, last);
    final beads = current.totalBeadsInSession > 0
        ? current.totalBeadsInSession - 1
        : 0;

    if (!template.isCircularLoop) {
      if (nodeIndex <= 0) {
        return _noChange(current, template, at);
      }
      return _moved(
        template,
        current,
        current.copyWith(
          currentNodeIndex: nodeIndex - 1,
          totalBeadsInSession: beads,
          lastUpdatedAt: at,
          isCompleted: false,
        ),
        const [SequenceEventType.beadRetreated],
        at,
      );
    }

    if (!current.isReversedDirection) {
      // Just past the round-opening turnaround? Walk back into reverse.
      if (template.reverseOnLoop &&
          current.currentRound > 1 &&
          nodeIndex == first + 1) {
        return _moved(
          template,
          current,
          current.copyWith(
            currentNodeIndex: first,
            currentRound: current.currentRound - 1,
            isReversedDirection: true,
            totalBeadsInSession: beads,
            lastUpdatedAt: at,
          ),
          const [
            SequenceEventType.beadRetreated,
            SequenceEventType.guruTurnaround,
          ],
          at,
          guruEvent: GuruTurnaroundEvent(
            instrumentId: template.id,
            round: current.currentRound,
            fromNodeIndex: nodeIndex,
            toNodeIndex: first,
            nowReversed: true,
          ),
        );
      }
      if (nodeIndex <= 0) return _noChange(current, template, at);
      return _moved(
        template,
        current,
        current.copyWith(
          currentNodeIndex: nodeIndex - 1,
          totalBeadsInSession: beads,
          lastUpdatedAt: at,
        ),
        const [SequenceEventType.beadRetreated],
        at,
      );
    }

    // Reversed: stepping back crosses the previous turnaround.
    if (nodeIndex == last - 1) {
      return _moved(
        template,
        current,
        current.copyWith(
          currentNodeIndex: last,
          currentRound: current.currentRound > 1 ? current.currentRound - 1 : 1,
          isReversedDirection: false,
          totalBeadsInSession: beads,
          lastUpdatedAt: at,
        ),
        const [
          SequenceEventType.beadRetreated,
          SequenceEventType.guruTurnaround,
        ],
        at,
        guruEvent: GuruTurnaroundEvent(
          instrumentId: template.id,
          round: current.currentRound,
          fromNodeIndex: nodeIndex,
          toNodeIndex: last,
          nowReversed: false,
        ),
      );
    }
    if (nodeIndex >= last) return _noChange(current, template, at);
    return _moved(
      template,
      current,
      current.copyWith(
        currentNodeIndex: nodeIndex + 1,
        totalBeadsInSession: beads,
        lastUpdatedAt: at,
      ),
      const [SequenceEventType.beadRetreated],
      at,
    );
  }

  SequenceTransition _noChange(
    SessionState current,
    InstrumentTemplate template,
    DateTime at,
  ) {
    return SequenceTransition(
      previousState: current,
      state: current.copyWith(lastUpdatedAt: at),
      events: const [SequenceEventType.noChange],
      node: template.nodeAt(current.currentNodeIndex),
    );
  }

  SequenceTransition _moved(
    InstrumentTemplate template,
    SessionState previous,
    SessionState next,
    List<SequenceEventType> events,
    DateTime at, {
    LoopCompletedEvent? loopEvent,
    GuruTurnaroundEvent? guruEvent,
  }) {
    return SequenceTransition(
      previousState: previous,
      state: next.copyWith(lastUpdatedAt: at),
      events: events,
      node: template.nodeAt(next.currentNodeIndex),
      loopCompletedEvent: loopEvent,
      guruTurnaroundEvent: guruEvent,
    );
  }
}
