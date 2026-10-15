/// Korda — offline-first contemplative bead counter.
///
/// Boot order matters:
/// 1. bind the Flutter engine,
/// 2. register the SQLite FFI factory on desktop *before* any query,
/// 3. open + seed the database,
/// 4. hand the initialised repository to the provider graph.
library;

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:korda/app.dart';
import 'package:korda/data/database/sqlite_storage_repository.dart';
import 'package:korda/presentation/providers/app_providers.dart';

Future<void> main() async {
  WidgetsFlutterBinding.ensureInitialized();

  // Linux/Windows/macOS need the bundled sqlite3 via sqflite_common_ffi;
  // Android/iOS use the platform sqflite factory. Idempotent either way.
  SqliteStorageRepository.registerFfiFactory();

  final repository = SqliteStorageRepository();
  await repository.initialize();

  runApp(
    ProviderScope(
      overrides: <Override>[
        storageRepositoryProvider.overrideWithValue(repository),
      ],
      child: const KordaApp(),
    ),
  );
}
