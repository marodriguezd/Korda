// Core services of the Korda Riverpod graph: the persistence
// boundary, the sequence engine and JSON portability.
//
// Re-exported by `app_providers.dart`.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:korda/data/backup/json_portability_service.dart';
import 'package:korda/domain/services/sequence_engine.dart';
import 'package:korda/domain/services/storage_repository.dart';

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

/// Versioned JSON export / import.
final jsonPortabilityProvider = Provider<JsonPortabilityService>(
  (ref) =>
      JsonPortabilityService(repository: ref.watch(storageRepositoryProvider)),
);
