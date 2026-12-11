/// Procedural, in-memory PCM audio synthesis for Korda.
///
/// [PcmWavSynthesizer] owns **no assets and no files**: every sound the app
/// plays is rendered on demand into a valid 44.1 kHz / 16-bit / mono RIFF/WAVE
/// byte buffer that can be handed straight to `audioplayers` as a
/// `BytesSource`. That is what keeps Korda 100% offline and binary-free.
///
/// All rendering is deterministic: the noise sources are driven by a fixed
/// seed, so the same clip comes out byte-identical on every platform, which is
/// what makes [isValidWav] a usable unit-test assertion.
library;

import 'dart:math' as math;
import 'dart:typed_data';

import 'package:korda/domain/models/bead_node.dart';
import 'package:korda/domain/models/tradition_profile.dart';

/// Renders the Korda sound bank procedurally.
///
/// The class is `const` and every `generate*` method is a pure function of the
/// sample rate, so callers are free to memoize the results (the
/// `SensoryFeedbackService` does exactly that).
class PcmWavSynthesizer {
  const PcmWavSynthesizer({this.sampleRate = 44100});

  final int sampleRate;

  static const int bitsPerSample = 16;
  static const int channels = 1;
  static const int wavHeaderBytes = 44;

  /// Bytes per rendered frame (mono, 16-bit).
  static const int bytesPerFrame = channels * (bitsPerSample ~/ 8);

  // ---------------------------------------------------------------------------
  // WAV container
  // ---------------------------------------------------------------------------

  /// Renders [sampleCount] frames from [sampleAt] and wraps them in a valid
  /// RIFF/WAVE container.
  ///
  /// [sampleAt] must return a value in `-1.0 .. 1.0`; anything outside the
  /// range is clamped before quantisation so the clip can never clip-wrap.
  Uint8List renderWav(int sampleCount, double Function(int index) sampleAt) {
    final frames = sampleCount < 0 ? 0 : sampleCount;
    final dataSize = frames * bytesPerFrame;
    final bytes = Uint8List(wavHeaderBytes + dataSize);
    final view = ByteData.view(bytes.buffer);

    _writeAscii(bytes, 0, 'RIFF');
    view.setUint32(4, 36 + dataSize, Endian.little);
    _writeAscii(bytes, 8, 'WAVE');
    _writeAscii(bytes, 12, 'fmt ');
    view.setUint32(16, 16, Endian.little); // PCM fmt chunk size
    view.setUint16(20, 1, Endian.little); // format: PCM
    view.setUint16(22, channels, Endian.little);
    view.setUint32(24, sampleRate, Endian.little);
    view.setUint32(28, sampleRate * bytesPerFrame, Endian.little); // byte rate
    view.setUint16(32, bytesPerFrame, Endian.little); // block align
    view.setUint16(34, bitsPerSample, Endian.little);
    _writeAscii(bytes, 36, 'data');
    view.setUint32(40, dataSize, Endian.little);

    for (var i = 0; i < frames; i++) {
      final clamped = sampleAt(i).clamp(-1.0, 1.0);
      final quantised = (clamped * 32767.0).round().clamp(-32768, 32767);
      view.setInt16(
        wavHeaderBytes + i * bytesPerFrame,
        quantised,
        Endian.little,
      );
    }
    return bytes;
  }

  /// Validates the RIFF/WAVE structure this class emits.
  static bool isValidWav(Uint8List bytes) {
    if (bytes.length < wavHeaderBytes) return false;
    if (_readAscii(bytes, 0, 4) != 'RIFF') return false;
    if (_readAscii(bytes, 8, 4) != 'WAVE') return false;
    if (_readAscii(bytes, 12, 4) != 'fmt ') return false;
    if (_readAscii(bytes, 36, 4) != 'data') return false;
    if (_uint16(bytes, 20) != 1) return false;
    if (_uint16(bytes, 22) != channels) return false;
    if (_uint16(bytes, 34) != bitsPerSample) return false;
    final declaredRiff = _uint32(bytes, 4);
    if (declaredRiff != bytes.length - 8) return false;
    final declaredData = _uint32(bytes, 40);
    return declaredData == bytes.length - wavHeaderBytes;
  }

  /// Number of sample frames inside a clip produced by this class.
  static int sampleCountOf(Uint8List wav) {
    if (wav.length < wavHeaderBytes) return 0;
    return _uint32(wav, 40) ~/ bytesPerFrame;
  }

  /// Clip duration in milliseconds, derived from the header.
  static int durationMsOf(Uint8List wav) {
    if (wav.length < wavHeaderBytes) return 0;
    final rate = _uint32(wav, 24);
    if (rate == 0) return 0;
    return (sampleCountOf(wav) * 1000) ~/ rate;
  }

  // ---------------------------------------------------------------------------
  // One-shot voices
  // ---------------------------------------------------------------------------

  /// ~18 ms warm resonant wooden clack (sandalwood / olive wood beads).
  Uint8List generateWoodClick() {
    final frames = _requestFrames(0.018);
    final noise = _Lcg(0x5eed01);
    var low = 0.0;
    const alpha = 0.42;
    return renderWav(frames, (i) {
      final t = _t(i);
      final env = _attackDecay(t, attackSeconds: 0.0004, tau: 0.0056);
      final raw = noise.next();
      low += alpha * (raw - low);
      final body = math.sin(2 * math.pi * 780.0 * t);
      final bodyHigh = math.sin(2 * math.pi * 1560.0 * t);
      final crisp = (raw - low) * 0.5;
      return env *
          (0.52 * low + 0.34 * body + 0.12 * bodyHigh + 0.10 * crisp) *
          0.9;
    });
  }

  /// ~12 ms dry, crisp organic click (rudraksha seed).
  Uint8List generateSeedClick() {
    final frames = _requestFrames(0.012);
    final noise = _Lcg(0x5eed02);
    var low = 0.0;
    const alpha = 0.3;
    return renderWav(frames, (i) {
      final t = _t(i);
      final env = _attackDecay(t, attackSeconds: 0.00025, tau: 0.0027);
      final raw = noise.next();
      low += alpha * (raw - low);
      final crisp = raw - low;
      final body = math.sin(2 * math.pi * 1400.0 * t);
      return env * (0.60 * crisp + 0.30 * body + 0.12 * low) * 0.95;
    });
  }

  /// ~35 ms high-frequency harmonic ping (crystal / pearl / lapis beads).
  Uint8List generateCrystalClink() {
    final frames = _requestFrames(0.035);
    final noise = _Lcg(0x5eed03);
    return renderWav(frames, (i) {
      final t = _t(i);
      final attack = _attack(t, 0.0002);
      final a = math.exp(-t / 0.0075) * math.sin(2 * math.pi * 2400.0 * t);
      final b = math.exp(-t / 0.0055) * math.sin(2 * math.pi * 3800.0 * t);
      final shimmer =
          math.exp(-t / 0.0120) * math.sin(2 * math.pi * 5210.0 * t) * 0.22;
      final strike = math.exp(-t / 0.0012) * noise.next() * 0.16;
      return attack * (0.58 * a + 0.32 * b + shimmer + strike);
    });
  }

  /// ~250 ms soft double-tone harmonic bell (major divider / 33rd bead).
  Uint8List generateDividerChime() {
    final frames = _requestFrames(0.25);
    return renderWav(frames, (i) {
      final t = _t(i);
      final attack = _attack(t, 0.006);
      final a = math.exp(-t / 0.085) * math.sin(2 * math.pi * 528.0 * t);
      final b = math.exp(-t / 0.065) * math.sin(2 * math.pi * 792.0 * t);
      final c = math.exp(-t / 0.040) * math.sin(2 * math.pi * 1056.0 * t);
      return attack * (0.55 * a + 0.33 * b + 0.16 * c) * 0.92;
    });
  }

  /// ~1.2 s rich singing-bowl / liturgical bell (Guru / terminal node).
  Uint8List generateCompletionBell() {
    const partials = <_Partial>[
      _Partial(432.0, 0.52, 0.950),
      _Partial(864.0, 0.26, 0.620),
      _Partial(1192.0, 0.16, 0.450),
      _Partial(1728.0, 0.10, 0.320),
      _Partial(2592.0, 0.06, 0.200),
      _Partial(3350.0, 0.035, 0.120),
    ];
    final frames = _requestFrames(1.2);
    final noise = _Lcg(0x5eed04);
    return renderWav(frames, (i) {
      final t = _t(i);
      final attack = _attack(t, 0.010);
      // Slow amplitude shimmer plus a tiny downward pitch bend give the
      // strike its "bloom" instead of a flat electronic tone.
      final shimmer = 1.0 + 0.045 * math.sin(2 * math.pi * 1.6 * t);
      final bend = t - 0.0035 * t * t;
      var sum = 0.0;
      for (final partial in partials) {
        sum +=
            partial.amp *
            math.exp(-t / partial.tau) *
            math.sin(2 * math.pi * partial.freq * bend);
      }
      final strike = math.exp(-t / 0.0035) * noise.next() * 0.10;
      return attack * shimmer * (sum * 0.82 + strike);
    });
  }

  // ---------------------------------------------------------------------------
  // Dispatch
  // ---------------------------------------------------------------------------

  /// The click that matches a physical bead [material].
  Uint8List generateBeadTone(BeadMaterial material) {
    switch (material) {
      case BeadMaterial.rudraksha:
        return generateSeedClick();
      case BeadMaterial.sandalwood:
      case BeadMaterial.oliveWood:
        return generateWoodClick();
      case BeadMaterial.motherOfPearl:
      case BeadMaterial.amberCrystal:
      case BeadMaterial.lapisLazuli:
        return generateCrystalClink();
      case BeadMaterial.matteBasalt:
      case BeadMaterial.jerusalemStone:
        return _generateMatteStoneClick();
      case BeadMaterial.tzitzitWool:
        return generateWoodClick();
    }
  }

  /// The voice that matches a node's semantic [type] (`BeadNodeType`).
  Uint8List generateNodeTone(
    BeadNodeType type, {
    BeadMaterial material = BeadMaterial.rudraksha,
  }) {
    switch (type) {
      case BeadNodeType.headTerminal:
      case BeadNodeType.closingNode:
        return generateCompletionBell();
      case BeadNodeType.majorDivider:
        return generateDividerChime();
      case BeadNodeType.meditationHeader:
        return generateDividerChime();
      case BeadNodeType.standardBead:
        return generateBeadTone(material);
    }
  }

  /// All five shared one-shots, pre-rendered and keyed for caching.
  ///
  /// Keys: `wood`, `seed`, `crystal`, `divider`, `bell`.
  Map<String, Uint8List> generateDefaultBank() => <String, Uint8List>{
    'wood': generateWoodClick(),
    'seed': generateSeedClick(),
    'crystal': generateCrystalClink(),
    'divider': generateDividerChime(),
    'bell': generateCompletionBell(),
  };

  // ---------------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------------

  /// ~14 ms duller, shorter stone click used for matte basalt beads.
  Uint8List _generateMatteStoneClick() {
    final frames = _requestFrames(0.014);
    final noise = _Lcg(0x5eed05);
    var low = 0.0;
    const alpha = 0.22;
    return renderWav(frames, (i) {
      final t = _t(i);
      final env = _attackDecay(t, attackSeconds: 0.0003, tau: 0.0035);
      final raw = noise.next();
      low += alpha * (raw - low);
      final body = math.sin(2 * math.pi * 520.0 * t);
      return env * (0.58 * low + 0.30 * raw * 0.6 + 0.22 * body) * 0.85;
    });
  }

  int _requestFrames(double seconds) {
    final frames = (seconds * sampleRate).round();
    return frames < 1 ? 1 : frames;
  }

  double _t(int index) => index / sampleRate;

  /// Linear fade-in so a clip never starts with a DC step.
  double _attack(double t, double attackSeconds) {
    if (attackSeconds <= 0) return 1.0;
    final ratio = t / attackSeconds;
    return ratio >= 1.0 ? 1.0 : ratio;
  }

  double _attackDecay(
    double t, {
    required double attackSeconds,
    required double tau,
  }) => _attack(t, attackSeconds) * math.exp(-t / tau);

  static void _writeAscii(Uint8List bytes, int offset, String value) {
    for (var i = 0; i < value.length; i++) {
      bytes[offset + i] = value.codeUnitAt(i) & 0xFF;
    }
  }

  static String _readAscii(Uint8List bytes, int offset, int length) {
    final buffer = StringBuffer();
    for (var i = 0; i < length; i++) {
      final index = offset + i;
      if (index >= bytes.length) break;
      buffer.writeCharCode(bytes[index]);
    }
    return buffer.toString();
  }

  static int _uint16(Uint8List bytes, int offset) =>
      ByteData.sublistView(bytes).getUint16(offset, Endian.little);

  static int _uint32(Uint8List bytes, int offset) =>
      ByteData.sublistView(bytes).getUint32(offset, Endian.little);
}

/// One additive partial of a bell-like voice.
class _Partial {
  const _Partial(this.freq, this.amp, this.tau);

  final double freq;
  final double amp;
  final double tau;
}

/// Deterministic linear congruential generator in `-1.0 .. 1.0`.
///
/// Explicitly seeded (never `Random()`) so rendered clips are byte-stable
/// across runs and platforms.
class _Lcg {
  _Lcg(int seed) : _state = seed & 0xFFFFFFFF;

  int _state;

  double next() {
    _state = (_state * 1664525 + 1013904223) & 0xFFFFFFFF;
    return (_state / 0xFFFFFFFF) * 2.0 - 1.0;
  }
}
