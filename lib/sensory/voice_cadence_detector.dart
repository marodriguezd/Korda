/// Offline **voice cadence detection (VAD)** for Korda.
///
/// Korda never ships a native microphone plugin: the detector consumes a
/// pluggable [DbSampleSource] — a stream of RMS decibel samples — so a real
/// microphone adapter can be injected on any platform later without touching
/// this file. [CadenceSimulator] provides a deterministic synthetic envelope so
/// the whole feature is testable and calibratable on desktop and mobile today.
///
/// ## State machine (driven only by [VoiceCadenceDetector.clock])
///
/// ```
/// IDLE ──[db >= threshold for minSpeechMs]──► RECITING
/// RECITING ──[db < threshold for pauseGapMs]──► SILENCE_GAP
///         └─ fires onBeadAdvance() exactly once per breath cycle
/// SILENCE_GAP ──[hangoverMs elapsed]──► IDLE
/// ```
///
/// Every transition is a pure function of the injected monotonic millisecond
/// clock, so `feed()` is exhaustively unit-testable without timers.
library;

import 'dart:async';
import 'dart:math';

/// Result of decoding one sample.
enum VadPhase {
  /// Not reciting — waiting for the practitioner to begin a phrase.
  idle,

  /// Above the dB threshold for at least `minSpeechMs`.
  reciting,

  /// The breath pause that closes a phrase; fires `onBeadAdvance()`.
  silenceGap,
}

/// Source of RMS decibel samples. A real microphone adapter can be dropped in
/// later without adding a plugin to this layer.
typedef DbSampleSource = Stream<double> Function();

/// Tunable thresholds, all exposed to the calibration sliders in the UI.
class VoiceCadenceConfig {
  const VoiceCadenceConfig({
    this.dbThreshold = -38.0,
    this.minSpeechMs = 320,
    this.pauseGapMs = 420,
    this.hangoverMs = 120,
  })  : assert(minSpeechMs >= 0, 'minSpeechMs cannot be negative'),
        assert(pauseGapMs >= 0, 'pauseGapMs cannot be negative'),
        assert(hangoverMs >= 0, 'hangoverMs cannot be negative');

  /// Lowest dB a sensitivity slider can request (most sensitive, catches whispers).
  static const double minThresholdDb = -70.0;

  /// Highest dB a sensitivity slider can request (least sensitive, needs a loud voice).
  static const double maxThresholdDb = -10.0;

  /// RMS dB above which the practitioner is considered to be reciting.
  final double dbThreshold;

  /// A run above [dbThreshold] must last this long before we enter RECITING.
  final int minSpeechMs;

  /// A run below [dbThreshold] must last this long in RECITING before the
  /// breath pause is declared and a bead is counted.
  final int pauseGapMs;

  /// Suppression window after a detection, so a decaying voice tail cannot
  /// trigger a second bead.
  final int hangoverMs;

  /// `0.0` (barely sensitive) … `1.0` (whisper sensitive) — slider friendly.
  double get sensitivity {
    const span = maxThresholdDb - minThresholdDb;
    if (span <= 0) return 0;
    return ((maxThresholdDb - dbThreshold) / span).clamp(0.0, 1.0);
  }

  /// Rebuilds this config from a `0.0 … 1.0` slider value.
  VoiceCadenceConfig withSensitivity(double value) {
    final clamped = value.clamp(0.0, 1.0);
    const span = maxThresholdDb - minThresholdDb;
    return copyWith(dbThreshold: maxThresholdDb - clamped * span);
  }

  VoiceCadenceConfig copyWith({
    double? dbThreshold,
    int? minSpeechMs,
    int? pauseGapMs,
    int? hangoverMs,
  }) {
    return VoiceCadenceConfig(
      dbThreshold: dbThreshold ?? this.dbThreshold,
      minSpeechMs: minSpeechMs ?? this.minSpeechMs,
      pauseGapMs: pauseGapMs ?? this.pauseGapMs,
      hangoverMs: hangoverMs ?? this.hangoverMs,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'dbThreshold': dbThreshold,
        'minSpeechMs': minSpeechMs,
        'pauseGapMs': pauseGapMs,
        'hangoverMs': hangoverMs,
      };

  factory VoiceCadenceConfig.fromMap(Map<dynamic, dynamic> map) {
    return VoiceCadenceConfig(
      dbThreshold: (map['dbThreshold'] as num?)?.toDouble() ?? -38.0,
      minSpeechMs: (map['minSpeechMs'] as num?)?.toInt() ?? 320,
      pauseGapMs: (map['pauseGapMs'] as num?)?.toInt() ?? 420,
      hangoverMs: (map['hangoverMs'] as num?)?.toInt() ?? 120,
    );
  }

  Map<String, dynamic> toJson() => toMap();

  factory VoiceCadenceConfig.fromJson(Map<dynamic, dynamic> json) =>
      VoiceCadenceConfig.fromMap(json);

  @override
  String toString() => 'VoiceCadenceConfig(threshold: ${dbThreshold.toStringAsFixed(1)} dB, '
      'speech: ${minSpeechMs}ms, gap: ${pauseGapMs}ms, hangover: ${hangoverMs}ms)';
}

/// Offline voice activity detection that turns a recitation cadence into bead
/// advances. Owns no timers and reads no wall clock unless [clock] is null.
class VoiceCadenceDetector {
  VoiceCadenceDetector({
    this.config = const VoiceCadenceConfig(),
    this.onBeadAdvance,
    this.onPhaseChanged,
    this.clock,
  });

  /// Samples quieter than this are normalized to `-90 dB` (silence).
  static const double silenceFloorDb = -90.0;

  /// Loudest sample we accept; anything above is clamped.
  static const double clippingCeilingDb = 0.0;

  /// Active thresholds. Mutate through [updateConfig] to keep the state machine
  /// consistent.
  VoiceCadenceConfig config;

  /// Fired exactly once per detected phrase + breath cycle.
  void Function()? onBeadAdvance;

  /// Fired on every phase change (drives the calibration UI waveform).
  void Function(VadPhase phase)? onPhaseChanged;

  /// Injectable monotonic millisecond clock. When null a private [Stopwatch] is
  /// used, which keeps production behaviour timer-free and deterministic.
  int Function()? clock;

  final Stopwatch _stopwatch = Stopwatch()..start();
  final StreamController<VadPhase> _phaseController =
      StreamController<VadPhase>.broadcast();

  StreamSubscription<double>? _sourceSubscription;

  VadPhase _phase = VadPhase.idle;
  bool _listening = false;
  double _currentDb = silenceFloorDb;
  int? _aboveSince;
  int? _belowSince;
  int _hangoverUntil = 0;
  int _detectionsThisSession = 0;

  /// Current phase of the state machine.
  VadPhase get phase => _phase;

  /// True between [start] and [stop].
  bool get isListening => _listening;

  /// Most recent RMS dB value, already normalized.
  double get currentDb => _currentDb;

  /// How many bead advances this detector has fired since the last [reset].
  int get detectionsThisSession => _detectionsThisSession;

  /// Broadcast stream of phase changes, for waveform / meter UIs.
  Stream<VadPhase> get phaseStream => _phaseController.stream;

  /// True when a pluggable sample source is currently attached.
  bool get hasSource => _sourceSubscription != null;

  /// Begins listening. Samples fed while stopped are ignored.
  void start() {
    _listening = true;
    _aboveSince = null;
    _belowSince = null;
    _hangoverUntil = 0;
    _setPhase(VadPhase.idle);
  }

  /// Stops listening and returns the machine to IDLE.
  void stop() {
    _listening = false;
    _aboveSince = null;
    _belowSince = null;
    _hangoverUntil = 0;
    _setPhase(VadPhase.idle);
  }

  /// Full reset: stops, clears the session counter and returns to silence.
  void reset() {
    stop();
    _detectionsThisSession = 0;
    _currentDb = silenceFloorDb;
  }

  /// Feeds one RMS decibel sample through the state machine.
  ///
  /// Pure with respect to I/O: only [clock] and the fields above are read, so a
  /// test can drive a whole recitation with a scripted clock.
  void feed(double db) {
    final sample = _normalize(db);
    _currentDb = sample;
    if (!_listening) return;

    final now = _nowMs();

    // Close out a previously reported breath pause before reading the sample.
    if (_phase == VadPhase.silenceGap) {
      if (now < _hangoverUntil) return;
      _setPhase(VadPhase.idle);
      _aboveSince = null;
      _belowSince = null;
    }

    if (sample >= config.dbThreshold) {
      _belowSince = null;
      _aboveSince ??= now;
      final aboveFor = now - _aboveSince!;
      if (_phase != VadPhase.reciting && aboveFor >= config.minSpeechMs) {
        _setPhase(VadPhase.reciting);
      }
      return;
    }

    if (_phase == VadPhase.reciting) {
      _belowSince ??= now;
      final belowFor = now - _belowSince!;
      if (belowFor >= config.pauseGapMs) {
        _detectionsThisSession++;
        _hangoverUntil = now + config.hangoverMs;
        _setPhase(VadPhase.silenceGap);
        onBeadAdvance?.call();
      }
      return;
    }

    _aboveSince = null;
    _belowSince = null;
    _setPhase(VadPhase.idle);
  }

  /// Feeds a finite buffer of samples (used by the simulator and by tests).
  void feedBuffer(List<double> dbSamples) {
    for (final sample in dbSamples) {
      feed(sample);
    }
  }

  /// Swaps in new thresholds and restarts the current run so the new settings
  /// take effect immediately (this is what the calibration sliders call).
  void updateConfig(VoiceCadenceConfig next) {
    config = next;
    _aboveSince = null;
    _belowSince = null;
    if (_phase != VadPhase.idle && _phase != VadPhase.silenceGap) {
      _setPhase(VadPhase.idle);
    }
  }

  /// Subscribes to a pluggable sample source (microphone adapter or
  /// [CadenceSimulator]) and starts listening.
  void attachSource(DbSampleSource source) {
    unawaited(_bind(source));
  }

  /// Cancels the attached sample source.
  Future<void> detachSource() async {
    final subscription = _sourceSubscription;
    _sourceSubscription = null;
    if (subscription != null) await subscription.cancel();
  }

  /// Releases the stream controller and any attached source.
  void dispose() {
    unawaited(detachSource());
    unawaited(_phaseController.close());
    _listening = false;
    _phase = VadPhase.idle;
  }

  Future<void> _bind(DbSampleSource source) async {
    await detachSource();
    _sourceSubscription = source().listen(feed);
    if (!_listening) start();
  }

  void _setPhase(VadPhase next) {
    if (_phase == next) return;
    _phase = next;
    if (!_phaseController.isClosed) _phaseController.add(next);
    onPhaseChanged?.call(next);
  }

  int _nowMs() {
    final custom = clock;
    if (custom != null) return custom();
    return _stopwatch.elapsedMilliseconds;
  }

  double _normalize(double db) {
    if (db.isNaN || !db.isFinite) return silenceFloorDb;
    final lower = db < silenceFloorDb ? silenceFloorDb : db;
    return lower > clippingCeilingDb ? clippingCeilingDb : lower;
  }
}

/// Deterministic cadence simulator: the *mic stream adapter* used for
/// calibration on desktop, in tests and in the settings preview.
class CadenceSimulator {
  CadenceSimulator({
    this.speechDb = -24.0,
    this.silenceDb = -68.0,
    this.speechMs = 900,
    this.gapMs = 500,
    this.samplesPerMs = 0.05,
    this.seed = 7,
    this.realTime = true,
  });

  /// Loudness of a simulated recitation phrase.
  final double speechDb;

  /// Loudness of a simulated breath pause.
  final double silenceDb;

  /// Duration of each simulated phrase in milliseconds.
  final int speechMs;

  /// Duration of each simulated breath pause in milliseconds.
  final int gapMs;

  /// Sample density (0.05 => one sample every 20 ms => 50 Hz).
  final double samplesPerMs;

  /// Seed for the reproducible jitter.
  final int seed;

  /// When true [stream] paces itself with real delays (calibration UI). When
  /// false it emits as fast as the consumer drains it (tests).
  final bool realTime;

  /// Wall-clock spacing between two simulated samples.
  Duration get samplePeriod {
    final density = samplesPerMs <= 0 ? 0.05 : samplesPerMs;
    final micros = (1000.0 / density).round();
    return Duration(microseconds: micros < 1 ? 1 : micros);
  }

  int get samplesPerSpeech {
    final count = (speechMs * samplesPerMs).round();
    return count < 1 ? 1 : count;
  }

  int get samplesPerGap {
    final count = (gapMs * samplesPerMs).round();
    return count < 1 ? 1 : count;
  }

  /// Endless synthetic RMS dB envelope: phrase, breath, phrase, breath…
  Stream<double> stream() async* {
    final random = Random(seed);
    while (true) {
      for (var i = 0; i < samplesPerSpeech; i++) {
        yield speechDb + (random.nextDouble() - 0.5) * 8.0;
        if (realTime) await Future<void>.delayed(samplePeriod);
      }
      for (var i = 0; i < samplesPerGap; i++) {
        yield silenceDb + (random.nextDouble() - 0.5) * 4.0;
        if (realTime) await Future<void>.delayed(samplePeriod);
      }
    }
  }

  /// Exactly [cycles] phrase + breath cycles as a finite list, for `feedBuffer`.
  List<double> burst({int cycles = 3}) {
    final random = Random(seed);
    final samples = <double>[];
    for (var cycle = 0; cycle < cycles; cycle++) {
      for (var i = 0; i < samplesPerSpeech; i++) {
        samples.add(speechDb + (random.nextDouble() - 0.5) * 8.0);
      }
      for (var i = 0; i < samplesPerGap; i++) {
        samples.add(silenceDb + (random.nextDouble() - 0.5) * 4.0);
      }
    }
    return samples;
  }

  /// `DbSampleSource` view of [stream], ready for [VoiceCadenceDetector.attachSource].
  DbSampleSource get source => stream;

  @override
  String toString() => 'CadenceSimulator(speech: ${speechDb.toStringAsFixed(1)}dB, '
      'silence: ${silenceDb.toStringAsFixed(1)}dB, '
      'phrase: ${speechMs}ms, gap: ${gapMs}ms)';
}
