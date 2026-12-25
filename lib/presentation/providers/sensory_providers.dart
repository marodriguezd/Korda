// The procedural audio + haptics service provider of the Korda
// Riverpod graph.
//
// Re-exported by `app_providers.dart`.

import 'dart:async';

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:korda/presentation/providers/settings_providers.dart';
import 'package:korda/sensory/sensory_feedback_service.dart';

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
