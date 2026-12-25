// Voice cadence providers of the Korda Riverpod graph: the VAD
// thresholds and the offline detector that advances beads hands-free.
//
// Re-exported by `app_providers.dart`.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:korda/presentation/providers/session_providers.dart';
import 'package:korda/presentation/providers/settings_providers.dart';
import 'package:korda/sensory/voice_cadence_detector.dart';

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
    config: ref.read(voiceCadenceConfigProvider),
  );
  detector.onBeadAdvance = () {
    unawaited(ref.read(sessionProvider.notifier).advance());
  };
  // The detector is created once and never recreated: a sensitivity change
  // is pushed into the live instance, so a session in progress can never be
  // left holding a disposed detector while the provider hands out a new one.
  ref.listen(voiceCadenceConfigProvider, (_, next) {
    detector.updateConfig(next);
  });
  ref.onDispose(detector.dispose);
  return detector;
});
