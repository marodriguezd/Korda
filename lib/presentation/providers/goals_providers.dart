// Practice goals and completion history providers of the Korda
// Riverpod graph.
//
// Re-exported by `app_providers.dart`.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:korda/domain/models/practice_goal.dart';
import 'package:korda/domain/models/session_state.dart';
import 'package:korda/presentation/providers/service_providers.dart';

// -----------------------------------------------------------------------------
// Goals + history
// -----------------------------------------------------------------------------

class GoalsNotifier extends AsyncNotifier<List<PracticeGoal>> {
  @override
  Future<List<PracticeGoal>> build() =>
      ref.watch(storageRepositoryProvider).loadGoals();

  List<PracticeGoal> get current => state.valueOrNull ?? const [];

  PracticeGoal? byId(String id) {
    for (final goal in current) {
      if (goal.id == id) return goal;
    }
    return null;
  }

  Future<void> save(PracticeGoal goal) async {
    await ref.read(storageRepositoryProvider).saveGoal(goal);
    ref.invalidateSelf();
    await future;
  }

  Future<void> addBeads(String id, int beads) async {
    final goal = byId(id);
    if (goal == null) return;
    await save(goal.addBeads(beads));
  }

  Future<void> delete(String id) async {
    await ref.read(storageRepositoryProvider).deleteGoal(id);
    ref.invalidateSelf();
    await future;
  }
}

final goalsProvider = AsyncNotifierProvider<GoalsNotifier, List<PracticeGoal>>(
  GoalsNotifier.new,
);

/// Most recent completed sessions.
final historyProvider = FutureProvider<List<CompletionLog>>(
  (ref) => ref.watch(storageRepositoryProvider).loadCompletionLogs(limit: 50),
);

/// The goal the next session should be dedicated to.
final activeGoalProvider = Provider<PracticeGoal?>((ref) {
  final goals = ref.watch(goalsProvider).valueOrNull;
  if (goals == null) return null;
  for (final goal in goals) {
    if (!goal.isComplete) return goal;
  }
  return null;
});
