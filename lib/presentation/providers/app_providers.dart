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

export 'package:korda/presentation/providers/catalog_providers.dart';
export 'package:korda/presentation/providers/goals_providers.dart';
export 'package:korda/presentation/providers/sensory_providers.dart';
export 'package:korda/presentation/providers/service_providers.dart';
export 'package:korda/presentation/providers/session_providers.dart';
export 'package:korda/presentation/providers/settings_providers.dart';
export 'package:korda/presentation/providers/theme_providers.dart';
export 'package:korda/presentation/providers/voice_cadence_providers.dart';

// No retry: local persistence errors are deterministic; restores v2 semantics.
Duration? kordaNoRetry(int retryCount, Object error) => null;
