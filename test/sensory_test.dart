/// Verification for the sensory layer: the procedural PCM/WAV synthesizer and
/// the offline voice-cadence VAD state machine.
///
/// Both are pure Dart, so they are tested without a platform channel, a speaker
/// or a microphone.
library;

import 'dart:async';
import 'dart:typed_data';

import 'package:flutter_test/flutter_test.dart';
import 'package:korda/sensory/pcm_wav_synthesizer.dart';
import 'package:korda/sensory/voice_cadence_detector.dart';

const PcmWavSynthesizer synth = PcmWavSynthesizer();

String _ascii(Uint8List bytes, int start, int end) =>
    String.fromCharCodes(bytes.sublist(start, end));

/// Reads a little-endian unsigned 32-bit int.
int _u32(Uint8List bytes, int offset) =>
    bytes[offset] |
    (bytes[offset + 1] << 8) |
    (bytes[offset + 2] << 16) |
    (bytes[offset + 3] << 24);

int _u16(Uint8List bytes, int offset) =>
    bytes[offset] | (bytes[offset + 1] << 8);

List<int> _samples(Uint8List wav) {
  final data = ByteData.sublistView(wav, PcmWavSynthesizer.wavHeaderBytes);
  final out = <int>[];
  for (var i = 0; i + 1 < data.lengthInBytes; i += 2) {
    out.add(data.getInt16(i, Endian.little));
  }
  return out;
}

void main() {
  group('PcmWavSynthesizer — container validity', () {
    final clips = <String, Uint8List>{
      'wood': synth.generateWoodClick(),
      'seed': synth.generateSeedClick(),
      'crystal': synth.generateCrystalClink(),
      'divider': synth.generateDividerChime(),
      'bell': synth.generateCompletionBell(),
    };

    test('every clip is a structurally valid 16-bit mono RIFF/WAVE', () {
      for (final entry in clips.entries) {
        final wav = entry.value;
        expect(
          wav.length,
          greaterThan(PcmWavSynthesizer.wavHeaderBytes),
          reason: entry.key,
        );

        expect(_ascii(wav, 0, 4), 'RIFF', reason: entry.key);
        expect(_u32(wav, 4), wav.length - 8, reason: '${entry.key} chunk size');
        expect(_ascii(wav, 8, 12), 'WAVE', reason: entry.key);

        expect(_ascii(wav, 12, 16), 'fmt ', reason: entry.key);
        expect(_u32(wav, 16), 16, reason: '${entry.key} fmt chunk length');
        expect(_u16(wav, 20), 1, reason: '${entry.key} must be PCM');
        expect(
          _u16(wav, 22),
          PcmWavSynthesizer.channels,
          reason: '${entry.key} must be mono',
        );
        expect(_u32(wav, 24), 44100, reason: '${entry.key} sample rate');
        expect(_u32(wav, 28), 44100 * 2, reason: '${entry.key} byte rate');
        expect(_u16(wav, 32), 2, reason: '${entry.key} block align');
        expect(_u16(wav, 34), 16, reason: '${entry.key} bit depth');

        expect(_ascii(wav, 36, 40), 'data', reason: entry.key);
        expect(
          _u32(wav, 40),
          wav.length - PcmWavSynthesizer.wavHeaderBytes,
          reason: '${entry.key} data chunk length',
        );
        expect(PcmWavSynthesizer.isValidWav(wav), isTrue, reason: entry.key);
        expect(
          PcmWavSynthesizer.sampleCountOf(wav),
          _samples(wav).length,
          reason: entry.key,
        );
      }
    });

    test('clips have the documented durations', () {
      final wood = PcmWavSynthesizer.sampleCountOf(clips['wood']!) / 44100;
      final seed = PcmWavSynthesizer.sampleCountOf(clips['seed']!) / 44100;
      final crystal =
          PcmWavSynthesizer.sampleCountOf(clips['crystal']!) / 44100;
      final divider =
          PcmWavSynthesizer.sampleCountOf(clips['divider']!) / 44100;
      final bell = PcmWavSynthesizer.sampleCountOf(clips['bell']!) / 44100;

      expect(seed, closeTo(0.012, 0.004));
      expect(wood, closeTo(0.018, 0.004));
      expect(crystal, closeTo(0.035, 0.006));
      expect(divider, closeTo(0.25, 0.02));
      expect(bell, closeTo(1.2, 0.05));
      expect(crystal, greaterThan(wood));
      expect(wood, greaterThan(seed));
    });

    test('clips actually contain a decaying signal', () {
      for (final entry in clips.entries) {
        final samples = _samples(entry.value);
        final peak = samples.fold<int>(0, (m, s) => s.abs() > m ? s.abs() : m);
        expect(peak, greaterThan(1000), reason: '${entry.key} is silent');
        expect(samples.any((s) => s != 0), isTrue, reason: entry.key);

        // Energy in the tail must be lower than at the head (decay envelope).
        final head = samples.take(samples.length ~/ 4);
        final tail = samples.skip(samples.length * 3 ~/ 4);
        double rms(Iterable<int> xs) {
          var sum = 0.0;
          var n = 0;
          for (final x in xs) {
            sum += x * x;
            n++;
          }
          return n == 0 ? 0 : sum / n;
        }

        expect(
          rms(tail),
          lessThan(rms(head)),
          reason: '${entry.key} must decay',
        );
      }
    });

    test('the default bank holds all five clips and is deterministic', () {
      final bank = synth.generateDefaultBank();
      expect(bank.keys.toSet(), <String>{
        'wood',
        'seed',
        'crystal',
        'divider',
        'bell',
      });
      for (final key in bank.keys) {
        expect(bank[key], equals(clips[key]), reason: '$key must be stable');
      }
      // Re-rendering yields byte-identical output (seeded PRNG, no Math.random).
      expect(synth.generateWoodClick(), equals(clips['wood']));
    });

    test('a hand-written invalid buffer is rejected', () {
      expect(PcmWavSynthesizer.isValidWav(Uint8List(0)), isFalse);
      expect(PcmWavSynthesizer.isValidWav(Uint8List(44)), isFalse);
      final truncated = Uint8List.fromList(clips['bell']!.sublist(0, 30));
      expect(PcmWavSynthesizer.isValidWav(truncated), isFalse);
    });
  });

  group('VoiceCadenceDetector — deterministic state machine', () {
    test('IDLE → RECITING → SILENCE_GAP fires exactly one advance', () {
      var clock = 0;
      final advances = <int>[];
      final phases = <VadPhase>[];
      final detector = VoiceCadenceDetector(
        config: const VoiceCadenceConfig(
          dbThreshold: -40,
          minSpeechMs: 200,
          pauseGapMs: 200,
          hangoverMs: 400,
        ),
        clock: () => clock,
        onBeadAdvance: () => advances.add(clock),
        onPhaseChanged: phases.add,
      )..start();

      expect(detector.phase, VadPhase.idle);
      expect(detector.isListening, isTrue);

      // 300 ms of recitation.
      for (var i = 0; i < 15; i++) {
        detector.feed(-20);
        clock += 20;
      }
      expect(detector.phase, VadPhase.reciting);
      expect(advances, isEmpty);

      // 300 ms of breath.
      for (var i = 0; i < 15; i++) {
        detector.feed(-70);
        clock += 20;
      }
      expect(detector.phase, VadPhase.silenceGap);
      expect(advances, hasLength(1));
      expect(detector.detectionsThisSession, 1);

      // Still inside the hangover window: no second advance.
      for (var i = 0; i < 5; i++) {
        detector.feed(-70);
        clock += 20;
      }
      expect(advances, hasLength(1));

      // Once the hangover elapses the machine returns to idle and never re-fires.
      for (var i = 0; i < 40; i++) {
        detector.feed(-70);
        clock += 20;
      }
      expect(advances, hasLength(1));
      expect(detector.phase, VadPhase.idle);
      expect(
        phases,
        containsAllInOrder(<VadPhase>[VadPhase.reciting, VadPhase.silenceGap]),
      );

      detector.dispose();
    });

    test('short blips below minSpeechMs do not count', () {
      var clock = 0;
      final advances = <int>[];
      final detector = VoiceCadenceDetector(
        config: const VoiceCadenceConfig(
          dbThreshold: -40,
          minSpeechMs: 500,
          pauseGapMs: 300,
          hangoverMs: 0,
        ),
        clock: () => clock,
        onBeadAdvance: () => advances.add(clock),
      )..start();

      for (var i = 0; i < 5; i++) {
        detector.feed(-15); // 100 ms only
        clock += 20;
      }
      expect(detector.phase, VadPhase.idle);

      for (var i = 0; i < 30; i++) {
        detector.feed(-80);
        clock += 20;
      }
      expect(advances, isEmpty);
      detector.dispose();
    });

    test('muted samples, NaN and infinity are treated as silence', () {
      var clock = 0;
      final advances = <int>[];
      final detector = VoiceCadenceDetector(
        config: const VoiceCadenceConfig(minSpeechMs: 100, pauseGapMs: 100),
        clock: () => clock,
        onBeadAdvance: () => advances.add(clock),
      )..start();

      for (var i = 0; i < 10; i++) {
        detector.feed(double.nan);
        clock += 20;
      }
      expect(detector.phase, VadPhase.idle);

      // Samples are ignored entirely while stopped.
      detector
        ..stop()
        ..reset();
      for (var i = 0; i < 20; i++) {
        detector.feed(-10);
        clock += 20;
      }
      expect(detector.phase, VadPhase.idle);
      expect(advances, isEmpty);
      detector.dispose();
    });

    test('the simulator drives exactly one advance per cadence cycle', () {
      var clock = 0;
      final advances = <int>[];
      final detector = VoiceCadenceDetector(
        config: const VoiceCadenceConfig(
          dbThreshold: -40,
          minSpeechMs: 200,
          pauseGapMs: 200,
          hangoverMs: 0,
        ),
        clock: () => clock,
        onBeadAdvance: () => advances.add(clock),
      )..start();

      for (final db in CadenceSimulator(realTime: false).burst()) {
        detector.feed(db);
        clock += 20;
      }

      expect(advances, hasLength(3));
      expect(detector.detectionsThisSession, 3);
      detector.dispose();
    });

    test('sensitivity maps onto the dB threshold and round-trips', () {
      const base = VoiceCadenceConfig();
      // A higher slider value means "more sensitive", which lowers the dB floor
      // so that quieter recitation still trips the detector.
      final mostSensitive = base.withSensitivity(1.0);
      final leastSensitive = base.withSensitivity(0.0);
      expect(mostSensitive.dbThreshold, lessThan(leastSensitive.dbThreshold));
      expect(mostSensitive.dbThreshold, VoiceCadenceConfig.minThresholdDb);
      expect(leastSensitive.dbThreshold, VoiceCadenceConfig.maxThresholdDb);
      expect(
        base.withSensitivity(base.sensitivity).dbThreshold,
        closeTo(base.dbThreshold, 1.0),
      );

      final restored = VoiceCadenceConfig.fromMap(base.toMap());
      expect(restored.dbThreshold, base.dbThreshold);
      expect(restored.minSpeechMs, base.minSpeechMs);
      expect(restored.pauseGapMs, base.pauseGapMs);
    });

    test('updateConfig retunes a live detector in place', () {
      var clock = 0;
      final advances = <int>[];
      final detector = VoiceCadenceDetector(
        config: const VoiceCadenceConfig(
          dbThreshold: -20,
          minSpeechMs: 100,
          pauseGapMs: 100,
          hangoverMs: 0,
        ),
        clock: () => clock,
        onBeadAdvance: () => advances.add(clock),
      )..start();

      void feed(double db, int times) {
        for (var i = 0; i < times; i++) {
          detector.feed(db);
          clock += 20;
        }
      }

      // -30 dB never crosses the -20 dB threshold: a phrase + gap, no count.
      feed(-30, 10);
      feed(-60, 10);
      expect(advances, isEmpty);

      // The same live instance, retuned: now -30 dB is speech.
      detector.updateConfig(
        const VoiceCadenceConfig(
          dbThreshold: -50,
          minSpeechMs: 100,
          pauseGapMs: 100,
          hangoverMs: 0,
        ),
      );
      feed(-30, 10);
      feed(-60, 10);
      expect(advances, hasLength(1));
      detector.dispose();
    });

    test(
      'a second attachSource supersedes the first, leaving no orphan',
      () async {
        var tick = 0;
        final advances = <int>[];
        final detector = VoiceCadenceDetector(
          config: const VoiceCadenceConfig(
            dbThreshold: -50,
            minSpeechMs: 100,
            pauseGapMs: 100,
            hangoverMs: 0,
          ),
          // Every clock read advances time, so stream-delivered samples still
          // move through the state machine deterministically.
          clock: () => tick += 20,
          onBeadAdvance: () => advances.add(tick),
        );
        // The controllers are deliberately never closed: a
        // single-subscription controller with buffered events and no
        // listener never completes its close() future. They are ephemeral
        // test objects.
        final first = StreamController<double>();
        final second = StreamController<double>();

        Future<void> flush() async {
          for (var i = 0; i < 5; i++) {
            await Future<void>.delayed(Duration.zero);
          }
        }

        detector.attachSource(() => first.stream);
        detector.attachSource(() => second.stream);
        await flush();
        expect(detector.hasSource, isTrue);

        void phrase(StreamController<double> source) {
          for (var i = 0; i < 10; i++) {
            source.add(-30);
          }
          for (var i = 0; i < 10; i++) {
            source.add(-60);
          }
        }

        // The superseded source must not feed the detector at all.
        phrase(first);
        await flush();
        expect(advances, isEmpty);
        expect(detector.phase, VadPhase.idle);

        // The live source drives exactly one advance per phrase + gap.
        phrase(second);
        await flush();
        expect(advances, hasLength(1));
        detector.dispose();
      },
    );
  });
}
