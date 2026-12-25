// The practice session provider of the Korda Riverpod graph: the
// single writer of bead transitions.
//
// Re-exported by `app_providers.dart`.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:korda/domain/models/bead_node.dart';
import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/practice_goal.dart';
import 'package:korda/domain/models/session_state.dart';
import 'package:korda/domain/models/tradition_profile.dart';
import 'package:korda/domain/services/sequence_engine.dart';
import 'package:korda/presentation/providers/catalog_providers.dart';
import 'package:korda/presentation/providers/goals_providers.dart';
import 'package:korda/presentation/providers/sensory_providers.dart';
import 'package:korda/presentation/providers/service_providers.dart';

// -----------------------------------------------------------------------------
// Session
// -----------------------------------------------------------------------------

/// The instrument being practiced plus its cursor.
class SessionSnapshot {
  const SessionSnapshot({required this.template, required this.state});

  final InstrumentTemplate template;
  final SessionState state;

  /// Id of the [PrayerContent] to display right now.
  String get prayerContentId =>
      template.nodeAt(state.currentNodeIndex)?.prayerContentId ?? '';

  SessionSnapshot copyWith({SessionState? state}) =>
      SessionSnapshot(template: template, state: state ?? this.state);
}

/// Owns every bead transition: engine step → persist → sensory feedback →
/// goal crediting. Screens, the VAD and the hardware keys all funnel here, so
/// the three input paths can never drift apart.
class SessionNotifier extends Notifier<SessionSnapshot?> {
  @override
  SessionSnapshot? build() => null;

  /// Serialises goal crediting. Beads are tapped far faster than a
  /// read-modify-write of [PracticeGoal] can settle, so without this queue two
  /// concurrent credits both read the same `accumulatedBeads` and one increment
  /// is lost.
  Future<void> _creditQueue = Future<void>.value();

  bool get isActive => state != null;

  /// Restores the session that was in flight when the app last closed.
  Future<SessionSnapshot?> restore() async {
    final saved = await ref.read(storageRepositoryProvider).loadActiveSession();
    if (saved == null) return null;

    final templates = await ref.read(catalogProvider.future);
    InstrumentTemplate? template;
    for (final candidate in templates) {
      if (candidate.id == saved.instrumentId) {
        template = candidate;
        break;
      }
    }
    if (template == null) {
      // The instrument is gone (deleted custom template): drop the session.
      await ref.read(storageRepositoryProvider).clearSessionState();
      return null;
    }
    final snapshot = SessionSnapshot(template: template, state: saved);
    state = snapshot;
    return snapshot;
  }

  /// Seeds a fresh session and persists it immediately.
  Future<SessionSnapshot> start({
    required InstrumentTemplate template,
    String? goalId,
  }) async {
    final next = ref
        .read(sequenceEngineProvider)
        .startSession(template, goalId: goalId);
    final snapshot = SessionSnapshot(template: template, state: next);
    state = snapshot;
    await ref.read(storageRepositoryProvider).saveSessionState(next);
    return snapshot;
  }

  /// Discards the cursor and starts the same instrument over.
  Future<SessionSnapshot?> restart() async {
    final snapshot = state;
    if (snapshot == null) return null;
    return start(
      template: snapshot.template,
      goalId: snapshot.state.activeGoalId,
    );
  }

  /// One bead touch. Returns the transition so the caller can animate it.
  Future<SequenceTransition?> advance() => _step(forward: true);

  /// One bead back. Returns the transition so the caller can animate it.
  Future<SequenceTransition?> stepBack() => _step(forward: false);

  Future<SequenceTransition?> _step({required bool forward}) async {
    final snapshot = state;
    if (snapshot == null) return null;

    final engine = ref.read(sequenceEngineProvider);
    final now = DateTime.now();
    final transition = forward
        ? engine.advanceDetailed(snapshot.template, snapshot.state, now: now)
        : engine.stepBackDetailed(snapshot.template, snapshot.state, now: now);

    state = snapshot.copyWith(state: transition.state);
    // Persist on EVERY transition — this is what makes Resume exact.
    await ref
        .read(storageRepositoryProvider)
        .saveSessionState(transition.state);
    // Queued synchronously, before this transition returns, so a caller awaiting
    // [pendingCredits] can never observe a not-yet-queued credit.
    _enqueueCredit(transition);
    unawaited(_playFeedback(transition));
    return transition;
  }

  /// Refreshes `elapsedSeconds`; called once per second by the session timer.
  void refreshElapsed() {
    final snapshot = state;
    if (snapshot == null) return;
    state = snapshot.copyWith(
      state: ref
          .read(sequenceEngineProvider)
          .tick(snapshot.state, DateTime.now()),
    );
  }

  /// Logs the session to history and clears the resumable cursor.
  Future<void> end() async {
    final snapshot = state;
    if (snapshot == null) return;
    final repository = ref.read(storageRepositoryProvider);

    if (snapshot.state.totalBeadsInSession > 0) {
      final endedAt = DateTime.now();
      await repository.appendCompletionLog(
        CompletionLog(
          id: 'log_${endedAt.microsecondsSinceEpoch}',
          instrumentId: snapshot.template.id,
          goalId: snapshot.state.activeGoalId,
          beadsCounted: snapshot.state.totalBeadsInSession,
          roundsCompleted: snapshot.state.currentRound - 1,
          startedAt: snapshot.state.startedAt,
          endedAt: endedAt,
        ),
      );
    }
    await repository.clearSessionState();
    state = null;
    ref.invalidate(historyProvider);
  }

  // --- Reactions -------------------------------------------------------------

  Future<void> _playFeedback(SequenceTransition transition) async {
    final snapshot = state;
    if (snapshot == null) return;
    final sensory = ref.read(sensoryFeedbackProvider);
    final material = snapshot.template.material;

    if (transition.didAdvance) {
      if (transition.isInstrumentComplete) {
        await sensory.playCompletion();
      } else if (transition.feedbackNodeType == BeadNodeType.headTerminal &&
          transition.isRoundBoundary) {
        await sensory.playTerminal();
      } else if (transition.isRoundBoundary) {
        await sensory.playRoundComplete();
      } else if (transition.feedbackNodeType == BeadNodeType.majorDivider) {
        await sensory.playDivider();
      } else {
        await sensory.playForNodeType(
          transition.feedbackNodeType,
          material: material,
        );
      }
    } else if (transition.didRetreat) {
      await sensory.playBead(BeadMaterial.sandalwood);
    }
  }

  /// Appends a credit to the serial queue.
  ///
  /// A failure is contained to its own link (`catchError` re-completes the
  /// chain) so one bad write can never poison every later credit — and so a
  /// goal problem never interrupts the actual counting, which has already been
  /// persisted by the time we get here.
  void _enqueueCredit(SequenceTransition transition) {
    if (transition.state.activeGoalId == null || !transition.didAdvance) return;
    _creditQueue = _creditQueue
        .then((_) => _creditGoal(transition))
        .catchError((Object _) {});
  }

  /// Adds one bead to the goal this session is dedicated to.
  ///
  /// Always reads the goal back from the repository rather than the provider
  /// cache, so a queued credit sees the previous credit's write.
  Future<void> _creditGoal(SequenceTransition transition) async {
    final goalId = transition.state.activeGoalId;
    if (goalId == null) return;

    final repository = ref.read(storageRepositoryProvider);
    PracticeGoal? goal;
    for (final candidate in await repository.loadGoals()) {
      if (candidate.id == goalId) {
        goal = candidate;
        break;
      }
    }
    if (goal == null) return;

    var next = goal.addBeads(1);
    if (transition.isRoundBoundary) {
      // Idempotent per calendar day, so a round completed twice today counts once.
      next = next.markDayCompleted(DateTime.now());
    }
    await repository.saveGoal(next);
    ref.invalidate(goalsProvider);
  }

  /// Completes once every queued goal credit has been written. Exposed so tests
  /// (and an orderly shutdown) can await the tail of the queue.
  Future<void> get pendingCredits => _creditQueue;
}

final sessionProvider = NotifierProvider<SessionNotifier, SessionSnapshot?>(
  SessionNotifier.new,
);
