/// The Korda Riverpod graph.
///
/// Handwritten providers only (no `riverpod_generator`, no `build_runner`):
/// plain [Provider] for services, [NotifierProvider] for mutable state and
/// [AsyncNotifierProvider] for anything that loads from SQLite.
///
/// Layer wiring:
/// * [storageRepositoryProvider] is overridden in `main.dart` with an
///   initialised `SqliteStorageRepository`.
/// * [sessionProvider] is the single writer of bead transitions: it drives the
///   engine, persists on every touch and fires the sensory feedback, so the
///   screen, the VAD and the hardware keys all behave identically.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:korda/canvas/foreground_bead_painter.dart';
import 'package:korda/data/backup/json_portability_service.dart';
import 'package:korda/domain/models/bead_node.dart';
import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/practice_goal.dart';
import 'package:korda/domain/models/prayer_text.dart';
import 'package:korda/domain/models/session_state.dart';
import 'package:korda/domain/models/tradition_profile.dart';
import 'package:korda/domain/services/sequence_engine.dart';
import 'package:korda/domain/services/storage_repository.dart';
import 'package:korda/sensory/sensory_feedback_service.dart';
import 'package:korda/sensory/voice_cadence_detector.dart';
import 'package:korda/theme/chameleon_theme.dart';
import 'package:korda/theme/localization_strings.dart';

// -----------------------------------------------------------------------------
// Service providers
// -----------------------------------------------------------------------------

/// The persistence boundary. **Must** be overridden in `ProviderScope`; the
/// SQLite implementation needs an async `initialize()` that belongs in `main()`.
final storageRepositoryProvider = Provider<StorageRepository>(
  (ref) => throw StateError(
    'storageRepositoryProvider must be overridden with an initialised '
    'StorageRepository (see main.dart)',
  ),
);

/// The pure graph/state-machine engine. Stateless, so a single const instance.
final sequenceEngineProvider = Provider<SequenceEngine>(
  (ref) => const SequenceEngine(),
);

/// Procedural audio + haptics. Pre-renders its clip bank on first use.
///
/// The player pool is created exactly once: the audio/haptics switches are
/// pushed *into* the live service rather than rebuilding it, so toggling a
/// setting never interrupts a clip that is already ringing.
final sensoryFeedbackProvider = Provider<SensoryFeedbackService>((ref) {
  final service = SensoryFeedbackService();
  ref.onDispose(service.dispose);
  unawaited(service.initialize());

  ref.listen<bool>(
    settingsProvider.select((s) => s.audioEnabled),
    (_, next) => unawaited(service.setAudioEnabled(next)),
    fireImmediately: true,
  );
  ref.listen<bool>(
    settingsProvider.select((s) => s.hapticsEnabled),
    (_, next) => unawaited(service.setHapticsEnabled(next)),
    fireImmediately: true,
  );
  return service;
});

/// Versioned JSON export / import.
final jsonPortabilityProvider = Provider<JsonPortabilityService>(
  (ref) =>
      JsonPortabilityService(repository: ref.watch(storageRepositoryProvider)),
);

// -----------------------------------------------------------------------------
// Settings
// -----------------------------------------------------------------------------

/// Which text layers the reader is currently showing.
enum TextLayer { originalScript, transliteration, translation, meditationNote }

/// Everything the user can change in `goals_and_settings_screen`.
///
/// Handwritten immutable state with `copyWith` + `toMap`/`fromMap` so it can be
/// flattened into the repository's `settings` key/value table.
class SettingsState {
  factory SettingsState.fromMap(Map<String, String> map) {
    const defaults = SettingsState();
    bool flag(String key, bool fallback) {
      final raw = map[key];
      if (raw == null) return fallback;
      return raw == 'true';
    }

    double number(String key, double fallback) =>
        double.tryParse(map[key] ?? '') ?? fallback;
    int whole(String key, int fallback) =>
        int.tryParse(map[key] ?? '') ?? fallback;

    return SettingsState(
      languageCode: map.containsKey('language')
          ? LanguageCode.normalize(map['language'])
          : defaults.languageCode,
      tradition: TraditionType.fromId(
        map['tradition'] ?? defaults.tradition.id,
      ),
      darkMode: flag('darkMode', defaults.darkMode),
      audioEnabled: flag('audioEnabled', defaults.audioEnabled),
      hapticsEnabled: flag('hapticsEnabled', defaults.hapticsEnabled),
      originalScriptVisible: flag(
        'layer.originalScript',
        defaults.originalScriptVisible,
      ),
      transliterationVisible: flag(
        'layer.transliteration',
        defaults.transliterationVisible,
      ),
      translationVisible: flag(
        'layer.translation',
        defaults.translationVisible,
      ),
      meditationNoteVisible: flag(
        'layer.meditationNote',
        defaults.meditationNoteVisible,
      ),
      fontScale: number('fontScale', defaults.fontScale).clamp(0.7, 1.8),
      voiceCadenceEnabled: flag(
        'voiceCadenceEnabled',
        defaults.voiceCadenceEnabled,
      ),
      vadSensitivity: number(
        'vadSensitivity',
        defaults.vadSensitivity,
      ).clamp(0.0, 1.0),
      autoPacerEnabled: flag('autoPacerEnabled', defaults.autoPacerEnabled),
      autoPacerSeconds: whole(
        'autoPacerSeconds',
        defaults.autoPacerSeconds,
      ).clamp(3, 120),
      pocketMode: flag('pocketMode', defaults.pocketMode),
    );
  }
  const SettingsState({
    this.languageCode = LanguageCode.spanish,
    this.tradition = TraditionType.hinduBuddhist,
    this.darkMode = true,
    this.audioEnabled = true,
    this.hapticsEnabled = true,
    this.originalScriptVisible = true,
    this.transliterationVisible = true,
    this.translationVisible = true,
    this.meditationNoteVisible = true,
    this.fontScale = 1.0,
    this.voiceCadenceEnabled = false,
    this.vadSensitivity = 0.5,
    this.autoPacerEnabled = false,
    this.autoPacerSeconds = 12,
    this.pocketMode = false,
  });

  final String languageCode;
  final TraditionType tradition;
  final bool darkMode;
  final bool audioEnabled;
  final bool hapticsEnabled;

  // Text-layer toggles for the reader.
  final bool originalScriptVisible;
  final bool transliterationVisible;
  final bool translationVisible;
  final bool meditationNoteVisible;

  /// 0.7 … 1.8 multiplier applied on top of the theme's body size.
  final double fontScale;

  final bool voiceCadenceEnabled;

  /// 0.0 (needs a loud voice) … 1.0 (catches a whisper).
  final double vadSensitivity;

  final bool autoPacerEnabled;

  /// Seconds between automatic bead advances.
  final int autoPacerSeconds;

  /// OLED blackout / eyes-free mode.
  final bool pocketMode;

  /// The visible layer set, in render order.
  Set<TextLayer> get visibleLayers => <TextLayer>{
    if (originalScriptVisible) TextLayer.originalScript,
    if (transliterationVisible) TextLayer.transliteration,
    if (translationVisible) TextLayer.translation,
    if (meditationNoteVisible) TextLayer.meditationNote,
  };

  bool isLayerVisible(TextLayer layer) => visibleLayers.contains(layer);

  SettingsState copyWith({
    String? languageCode,
    TraditionType? tradition,
    bool? darkMode,
    bool? audioEnabled,
    bool? hapticsEnabled,
    bool? originalScriptVisible,
    bool? transliterationVisible,
    bool? translationVisible,
    bool? meditationNoteVisible,
    double? fontScale,
    bool? voiceCadenceEnabled,
    double? vadSensitivity,
    bool? autoPacerEnabled,
    int? autoPacerSeconds,
    bool? pocketMode,
  }) {
    return SettingsState(
      languageCode: languageCode ?? this.languageCode,
      tradition: tradition ?? this.tradition,
      darkMode: darkMode ?? this.darkMode,
      audioEnabled: audioEnabled ?? this.audioEnabled,
      hapticsEnabled: hapticsEnabled ?? this.hapticsEnabled,
      originalScriptVisible:
          originalScriptVisible ?? this.originalScriptVisible,
      transliterationVisible:
          transliterationVisible ?? this.transliterationVisible,
      translationVisible: translationVisible ?? this.translationVisible,
      meditationNoteVisible:
          meditationNoteVisible ?? this.meditationNoteVisible,
      fontScale: fontScale ?? this.fontScale,
      voiceCadenceEnabled: voiceCadenceEnabled ?? this.voiceCadenceEnabled,
      vadSensitivity: vadSensitivity ?? this.vadSensitivity,
      autoPacerEnabled: autoPacerEnabled ?? this.autoPacerEnabled,
      autoPacerSeconds: autoPacerSeconds ?? this.autoPacerSeconds,
      pocketMode: pocketMode ?? this.pocketMode,
    );
  }

  /// Flips one text layer on or off.
  SettingsState withLayer(TextLayer layer, bool visible) {
    switch (layer) {
      case TextLayer.originalScript:
        return copyWith(originalScriptVisible: visible);
      case TextLayer.transliteration:
        return copyWith(transliterationVisible: visible);
      case TextLayer.translation:
        return copyWith(translationVisible: visible);
      case TextLayer.meditationNote:
        return copyWith(meditationNoteVisible: visible);
    }
  }

  Map<String, String> toMap() => <String, String>{
    'language': LanguageCode.normalize(languageCode),
    'tradition': tradition.id,
    'darkMode': '$darkMode',
    'audioEnabled': '$audioEnabled',
    'hapticsEnabled': '$hapticsEnabled',
    'layer.originalScript': '$originalScriptVisible',
    'layer.transliteration': '$transliterationVisible',
    'layer.translation': '$translationVisible',
    'layer.meditationNote': '$meditationNoteVisible',
    'fontScale': '$fontScale',
    'voiceCadenceEnabled': '$voiceCadenceEnabled',
    'vadSensitivity': '$vadSensitivity',
    'autoPacerEnabled': '$autoPacerEnabled',
    'autoPacerSeconds': '$autoPacerSeconds',
    'pocketMode': '$pocketMode',
  };
}

/// Loads settings from the repository at startup and writes every change back.
class SettingsNotifier extends Notifier<SettingsState> {
  bool _disposed = false;

  @override
  SettingsState build() {
    ref.onDispose(() => _disposed = true);
    unawaited(_restore());
    return const SettingsState();
  }

  Future<void> _restore() async {
    try {
      final stored = await ref.read(storageRepositoryProvider).loadSettings();
      if (_disposed || stored.isEmpty) return;
      state = SettingsState.fromMap(stored);
    } on Object catch (_) {
      // A corrupt settings row must never block contemplation.
    }
  }

  Future<void> _commit(SettingsState next) async {
    state = next;
    try {
      await ref.read(storageRepositoryProvider).saveSettings(next.toMap());
    } on Object catch (_) {
      // Persisting is best-effort; the in-memory state already changed.
    }
  }

  Future<void> setLanguage(String languageCode) => _commit(
    state.copyWith(languageCode: LanguageCode.normalize(languageCode)),
  );

  Future<void> setTradition(TraditionType tradition) =>
      _commit(state.copyWith(tradition: tradition));

  Future<void> setDarkMode(bool value) =>
      _commit(state.copyWith(darkMode: value));

  Future<void> setAudioEnabled(bool value) =>
      _commit(state.copyWith(audioEnabled: value));

  Future<void> setHapticsEnabled(bool value) =>
      _commit(state.copyWith(hapticsEnabled: value));

  Future<void> setLayer(TextLayer layer, bool visible) =>
      _commit(state.withLayer(layer, visible));

  Future<void> toggleLayer(TextLayer layer) =>
      setLayer(layer, !state.isLayerVisible(layer));

  Future<void> setFontScale(double value) =>
      _commit(state.copyWith(fontScale: value.clamp(0.7, 1.8)));

  Future<void> setVoiceCadenceEnabled(bool value) =>
      _commit(state.copyWith(voiceCadenceEnabled: value));

  Future<void> setVadSensitivity(double value) =>
      _commit(state.copyWith(vadSensitivity: value.clamp(0.0, 1.0)));

  Future<void> setAutoPacerEnabled(bool value) =>
      _commit(state.copyWith(autoPacerEnabled: value));

  Future<void> setAutoPacerSeconds(int value) =>
      _commit(state.copyWith(autoPacerSeconds: value.clamp(3, 120)));

  Future<void> setPocketMode(bool value) =>
      _commit(state.copyWith(pocketMode: value));

  Future<void> togglePocketMode() => setPocketMode(!state.pocketMode);
}

final settingsProvider = NotifierProvider<SettingsNotifier, SettingsState>(
  SettingsNotifier.new,
);

// -----------------------------------------------------------------------------
// Theme, locale and vocabulary
// -----------------------------------------------------------------------------

/// The active Chameleon palette for the selected tradition + brightness.
final chameleonProfileProvider = Provider<ChameleonProfile>((ref) {
  final settings = ref.watch(settingsProvider);
  return chameleonProfileFor(
    settings.tradition,
    settings.darkMode ? Brightness.dark : Brightness.light,
  );
});

/// The fully generated Material 3 theme.
final themeProvider = Provider<ThemeData>((ref) {
  final settings = ref.watch(settingsProvider);
  return buildKordaTheme(
    tradition: settings.tradition,
    languageCode: settings.languageCode,
    brightness: settings.darkMode ? Brightness.dark : Brightness.light,
  );
});

final localeProvider = Provider<Locale>((ref) {
  return kordaLocaleFor(ref.watch(settingsProvider).languageCode);
});

/// All fixed UI copy in the active language.
final stringsProvider = Provider<AppStrings>((ref) {
  return AppStrings(ref.watch(settingsProvider).languageCode);
});

/// Tradition-specific vocabulary (Japa Mala / Rosario / Tasbih / Cuerda…).
final vocabularyProvider = Provider<TraditionVocabulary>((ref) {
  final settings = ref.watch(settingsProvider);
  return AppStrings(settings.languageCode).vocabularyFor(settings.tradition);
});

/// The render palette for the bead canvas, tinted by the active tradition.
final beadPaletteProvider = Provider.family<BeadPalette, BeadMaterial>((
  ref,
  material,
) {
  final profile = ref.watch(chameleonProfileProvider);
  final base = BeadPalette.forMaterial(material, isDark: profile.isDark);
  return base.copyWith(
    cord: profile.cordColor,
    divider: profile.divider,
    gold: profile.gold,
    glow: profile.glow,
    background: profile.background,
  );
});

// -----------------------------------------------------------------------------
// Catalog
// -----------------------------------------------------------------------------

/// Every instrument (seeded + custom) currently persisted.
class CatalogNotifier extends AsyncNotifier<List<InstrumentTemplate>> {
  @override
  Future<List<InstrumentTemplate>> build() =>
      ref.watch(storageRepositoryProvider).loadInstruments();

  /// The cached catalog, or an empty list while loading.
  List<InstrumentTemplate> get current => state.valueOrNull ?? const [];

  InstrumentTemplate? byId(String id) {
    for (final template in current) {
      if (template.id == id) return template;
    }
    return null;
  }

  List<InstrumentTemplate> forTradition(TraditionType tradition) =>
      current.where((t) => t.tradition == tradition).toList(growable: false);

  Future<void> save(InstrumentTemplate template) async {
    await ref.read(storageRepositoryProvider).saveInstrument(template);
    ref.invalidateSelf();
    await future;
  }

  Future<void> delete(String id) async {
    await ref.read(storageRepositoryProvider).deleteInstrument(id);
    ref.invalidateSelf();
    await future;
  }
}

final catalogProvider =
    AsyncNotifierProvider<CatalogNotifier, List<InstrumentTemplate>>(
      CatalogNotifier.new,
    );

/// The prayer / mantra / reflection catalog used by the reader.
final prayerCatalogProvider = FutureProvider<Map<String, PrayerContent>>(
  (ref) => ref.watch(storageRepositoryProvider).loadPrayerCatalog(),
);

/// Convenience lookup for the currently displayed node's text.
final prayerContentProvider = Provider.family<PrayerContent?, String>((
  ref,
  prayerContentId,
) {
  final catalog = ref.watch(prayerCatalogProvider).valueOrNull;
  if (catalog == null) return null;
  return catalog[prayerContentId];
});

// -----------------------------------------------------------------------------
// Session
// -----------------------------------------------------------------------------

/// The instrument being practiced plus its cursor.
class SessionSnapshot {
  const SessionSnapshot({required this.template, required this.state});

  final InstrumentTemplate template;
  final SessionState state;

  /// The node the practitioner is seated on.
  BeadNode? get node => template.nodeAt(state.currentNodeIndex);

  /// Id of the [PrayerContent] to display right now.
  String get prayerContentId => node?.prayerContentId ?? '';

  SessionSnapshot copyWith({
    InstrumentTemplate? template,
    SessionState? state,
  }) => SessionSnapshot(
    template: template ?? this.template,
    state: state ?? this.state,
  );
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

  /// Mini-map navigation: jump the cursor without counting a bead.
  Future<void> jumpTo(int nodeIndex) async {
    final snapshot = state;
    if (snapshot == null) return;
    final transition = ref
        .read(sequenceEngineProvider)
        .jumpTo(snapshot.template, snapshot.state, nodeIndex);
    state = snapshot.copyWith(state: transition.state);
    await ref
        .read(storageRepositoryProvider)
        .saveSessionState(transition.state);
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

  /// Forgets the session without logging it.
  Future<void> discard() async {
    await ref.read(storageRepositoryProvider).clearSessionState();
    state = null;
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

  /// Only the goals that are still open.
  List<PracticeGoal> get active =>
      current.where((g) => !g.isComplete).toList(growable: false);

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

// -----------------------------------------------------------------------------
// Voice cadence
// -----------------------------------------------------------------------------

/// The VAD thresholds implied by the sensitivity slider.
final voiceCadenceConfigProvider = Provider<VoiceCadenceConfig>((ref) {
  final sensitivity = ref.watch(
    settingsProvider.select((s) => s.vadSensitivity),
  );
  return const VoiceCadenceConfig().withSensitivity(sensitivity);
});

/// The offline voice-activity detector. Its bead callback is wired straight to
/// [SessionNotifier.advance], so hands-free counting goes through exactly the
/// same transition path as a finger tap.
final voiceCadenceDetectorProvider = Provider<VoiceCadenceDetector>((ref) {
  final detector = VoiceCadenceDetector(
    config: ref.watch(voiceCadenceConfigProvider),
  );
  detector.onBeadAdvance = () {
    unawaited(ref.read(sessionProvider.notifier).advance());
  };
  ref.onDispose(detector.dispose);
  return detector;
});
