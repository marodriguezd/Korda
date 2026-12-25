// User settings of the Korda Riverpod graph: the state class, its
// notifier and the provider itself.
//
// Re-exported by `app_providers.dart`.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:korda/domain/models/tradition_profile.dart';
import 'package:korda/presentation/providers/service_providers.dart';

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
