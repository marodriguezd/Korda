/// Synchronized audio + haptic feedback for every bead transition.
///
/// The service owns a small pool of `audioplayers` players so that rapid bead
/// touches never cut each other off, plays the procedurally rendered clips from
/// [PcmWavSynthesizer] out of memory (`BytesSource`, no files), and pairs each
/// semantic bead role with a differentiated `HapticFeedback` impulse.
///
/// Every method is safe to call before [initialize] and after [dispose], and
/// degrades to a silent no-op when the platform audio backend is unavailable
/// (desktop CI, widget tests, a machine without GStreamer). Nothing is logged
/// and nothing throws: a missing speaker must never interrupt contemplation.
library;

import 'package:audioplayers/audioplayers.dart';
import 'package:flutter/services.dart';
import 'package:korda/domain/models/bead_node.dart';
import 'package:korda/domain/models/tradition_profile.dart';

import 'package:korda/sensory/pcm_wav_synthesizer.dart';

/// Haptic impulse shapes used by the service.
enum HapticImpulse { light, medium, heavy, doubleMedium }

/// Plays Korda's procedurally synthesized beads and haptics.
class SensoryFeedbackService {
  SensoryFeedbackService({
    this._audioEnabled = true,
    this._hapticsEnabled = true,
    this._synthesizer = const PcmWavSynthesizer(),
  });

  /// Number of pooled players used round-robin for short clips.
  static const int clickPoolSize = 5;

  final PcmWavSynthesizer _synthesizer;

  final List<AudioPlayer> _clickPool = <AudioPlayer>[];
  AudioPlayer? _resonantPlayer;
  final Map<String, Uint8List> _cache = <String, Uint8List>{};

  bool _audioEnabled;
  bool _hapticsEnabled;
  bool _muted = false;
  bool _ready = false;
  bool _initialized = false;
  int _poolCursor = 0;
  int _failures = 0;

  bool get audioEnabled => _audioEnabled;
  bool get hapticsEnabled => _hapticsEnabled;
  bool get isMuted => _muted;

  /// True once the player pool exists and audio can actually be played.
  bool get isReady => _ready;

  /// Number of swallowed platform failures. Diagnostics only — surfaced so the
  /// degradation is observable without spamming the console.
  int get playbackFailures => _failures;

  /// Number of clips currently memoized.
  int get cachedClipCount => _cache.length;

  // ---------------------------------------------------------------------------
  // Lifecycle
  // ---------------------------------------------------------------------------

  /// Pre-renders the sound bank and spawns the player pool. Idempotent.
  ///
  /// Never throws: if the platform audio backend is missing the service stays
  /// not-ready and every `play*` call becomes a no-op.
  Future<void> initialize() async {
    if (_initialized) return;
    _initialized = true;

    _cache.addAll(_synthesizer.generateDefaultBank());
    for (final material in BeadMaterial.values) {
      _materialClip(material);
    }
    for (final type in BeadNodeType.values) {
      _nodeClip(type, BeadMaterial.rudraksha);
    }

    try {
      for (var i = 0; i < clickPoolSize; i++) {
        _clickPool.add(await _spawnPlayer());
      }
      _resonantPlayer = await _spawnPlayer();
      _ready = true;
    } on Object catch (_) {
      _failures++;
      _ready = false;
    }
  }

  /// Releases every player. Safe to call repeatedly.
  Future<void> dispose() async {
    final players = <AudioPlayer>[..._clickPool];
    final resonant = _resonantPlayer;
    if (resonant != null) players.add(resonant);
    _clickPool.clear();
    _resonantPlayer = null;
    _ready = false;
    _initialized = false;
    _poolCursor = 0;
    for (final player in players) {
      try {
        await player.dispose();
      } on Object catch (_) {
        _failures++;
      }
    }
  }

  // ---------------------------------------------------------------------------
  // Toggles
  // ---------------------------------------------------------------------------

  Future<void> setAudioEnabled(bool value) async {
    _audioEnabled = value;
    if (!value) await _stopAll();
  }

  Future<void> setHapticsEnabled(bool value) async {
    _hapticsEnabled = value;
  }

  Future<void> setMuted(bool value) async {
    _muted = value;
    if (value) await _stopAll();
  }

  Future<void> toggleMute() => setMuted(!_muted);

  // ---------------------------------------------------------------------------
  // Voices
  // ---------------------------------------------------------------------------

  /// Standard bead: light impact + the material's click.
  Future<void> playBead(BeadMaterial material) =>
      _fire(_materialClip(material), impulse: HapticImpulse.light);

  /// Major divider (Our Father bead / 33rd tasbih bead): double medium impact
  /// + divider chime.
  Future<void> playDivider() => _fire(
    _cache['divider'] ?? _synthesizer.generateDividerChime(),
    impulse: HapticImpulse.doubleMedium,
  );

  /// Terminal / Guru node: heavy impact + completion bell.
  Future<void> playTerminal() => _fire(
    _cache['bell'] ?? _synthesizer.generateCompletionBell(),
    impulse: HapticImpulse.heavy,
    resonant: true,
  );

  /// Round / loop completion (the Sumeru turnaround): chime + medium impact.
  Future<void> playRoundComplete() => _fire(
    _cache['divider'] ?? _synthesizer.generateDividerChime(),
    impulse: HapticImpulse.medium,
  );

  /// Whole-instrument completion: bell + heavy impact.
  Future<void> playCompletion() => _fire(
    _cache['bell'] ?? _synthesizer.generateCompletionBell(),
    impulse: HapticImpulse.heavy,
    resonant: true,
  );

  /// Semantic dispatcher the session screen calls for every transition.
  Future<void> playForNodeType(
    BeadNodeType type, {
    BeadMaterial material = BeadMaterial.rudraksha,
  }) => _fire(
    _nodeClip(type, material),
    impulse: _impulseFor(type),
    resonant:
        type == BeadNodeType.headTerminal || type == BeadNodeType.closingNode,
  );

  // ---------------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------------

  HapticImpulse _impulseFor(BeadNodeType type) {
    if (type == BeadNodeType.headTerminal || type == BeadNodeType.closingNode) {
      return HapticImpulse.heavy;
    }
    if (type == BeadNodeType.majorDivider) return HapticImpulse.doubleMedium;
    if (type == BeadNodeType.meditationHeader) return HapticImpulse.medium;
    return HapticImpulse.light;
  }

  Uint8List _materialClip(BeadMaterial material) =>
      _cache.putIfAbsent('mat_${material.name}', () {
        return _synthesizer.generateBeadTone(material);
      });

  Uint8List _nodeClip(BeadNodeType type, BeadMaterial material) =>
      _cache.putIfAbsent('node_${type.name}_${material.name}', () {
        return _synthesizer.generateNodeTone(type, material: material);
      });

  Future<AudioPlayer> _spawnPlayer() async {
    final player = AudioPlayer();
    try {
      await player.setReleaseMode(ReleaseMode.stop);
    } on Object catch (_) {
      _failures++;
    }
    try {
      await player.setPlayerMode(PlayerMode.lowLatency);
    } on Object catch (_) {
      _failures++;
    }
    try {
      await player.setVolume(1.0);
    } on Object catch (_) {
      _failures++;
    }
    return player;
  }

  Future<void> _fire(
    Uint8List bytes, {
    required HapticImpulse impulse,
    bool resonant = false,
  }) async {
    await _applyHaptic(impulse);
    if (_muted || !_audioEnabled || !_ready) return;
    final player = resonant ? _resonantPlayer : _nextPoolPlayer();
    if (player == null) return;
    try {
      await player.stop();
      await player.play(BytesSource(bytes));
    } on Object catch (_) {
      _failures++;
    }
  }

  AudioPlayer? _nextPoolPlayer() {
    if (_clickPool.isEmpty) return null;
    _poolCursor = (_poolCursor + 1) % _clickPool.length;
    return _clickPool[_poolCursor];
  }

  Future<void> _applyHaptic(HapticImpulse impulse) async {
    if (!_hapticsEnabled) return;
    try {
      if (impulse == HapticImpulse.doubleMedium) {
        await HapticFeedback.mediumImpact();
        await Future<void>.delayed(const Duration(milliseconds: 55));
        await HapticFeedback.mediumImpact();
        return;
      }
      if (impulse == HapticImpulse.light) {
        await HapticFeedback.lightImpact();
        return;
      }
      if (impulse == HapticImpulse.medium) {
        await HapticFeedback.mediumImpact();
        return;
      }
      await HapticFeedback.heavyImpact();
    } on Object catch (_) {
      _failures++;
    }
  }

  Future<void> _stopAll() async {
    for (final player in _clickPool) {
      try {
        await player.stop();
      } on Object catch (_) {
        _failures++;
      }
    }
    final resonant = _resonantPlayer;
    if (resonant != null) {
      try {
        await resonant.stop();
      } on Object catch (_) {
        _failures++;
      }
    }
  }
}
