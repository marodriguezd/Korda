/// The persistence contract for Korda.
///
/// Implemented by `lib/data/database/sqlite_storage_repository.dart` using
/// `sqflite_common_ffi` on Linux/Windows/macOS and `sqflite` on Android.
///
/// Every method is idempotent: calling [saveInstrument] twice with the same
/// template is a no-op upsert.
library;

import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/practice_goal.dart';
import 'package:korda/domain/models/prayer_text.dart';
import 'package:korda/domain/models/session_state.dart';

/// Thrown by the backup / portability service when an imported JSON document
/// does not match the Korda schema.
class StorageFormatException implements Exception {
  const StorageFormatException(this.message);

  final String message;

  @override
  String toString() => 'StorageFormatException: $message';
}

/// Persistence boundary. The UI never talks to SQLite directly.
abstract class StorageRepository {
  /// Opens the database, runs migrations and installs the default seed
  /// catalog on first launch. Safe to call more than once.
  Future<void> initialize();

  /// Closes the database and releases platform resources.
  Future<void> dispose();

  // --- Instruments -----------------------------------------------------------

  /// Every persisted instrument (seeded + custom), ordered by tradition then name.
  Future<List<InstrumentTemplate>> loadInstruments();

  /// A single instrument, or `null` when unknown.
  Future<InstrumentTemplate?> loadInstrument(String id);

  /// Upserts [template]. Custom instruments keep `isCustom == true`.
  Future<void> saveInstrument(InstrumentTemplate template);

  /// Removes an instrument and its nodes. Seeded instruments should be
  /// rejected or restored on next launch — implementations decide.
  Future<void> deleteInstrument(String id);

  // --- Prayer content --------------------------------------------------------

  /// The full prayer/mantra/reflection catalog keyed by [PrayerContent.id].
  Future<Map<String, PrayerContent>> loadPrayerCatalog();

  /// Upserts a batch of [PrayerContent] rows (seeding + custom texts).
  Future<void> savePrayerContents(List<PrayerContent> contents);

  // --- Active session --------------------------------------------------------

  /// The session that was in flight when the app closed, or `null`.
  Future<SessionState?> loadActiveSession();

  /// Upserts the single active session. Must complete in well under 5 ms —
  /// it is called on **every** bead transition.
  Future<void> saveSessionState(SessionState state);

  /// Clears the resumable session.
  Future<void> clearSessionState();

  // --- Goals -----------------------------------------------------------------

  Future<List<PracticeGoal>> loadGoals();

  Future<void> saveGoal(PracticeGoal goal);

  Future<void> deleteGoal(String id);

  // --- History ---------------------------------------------------------------

  /// Appends a finished session to the completion log.
  Future<void> appendCompletionLog(CompletionLog log);

  /// Most recent logs first.
  ///
  /// A [limit] of `0` (or any value `<= 0`) means *no limit* and must return the
  /// full history — the JSON export relies on this to snapshot everything.
  Future<List<CompletionLog>> loadCompletionLogs({int limit = 100});

  // --- Settings --------------------------------------------------------------

  /// Flat key/value settings (language, VAD sensitivity, active goal, …).
  Future<Map<String, String>> loadSettings();

  /// Merges [settings] into the stored map.
  Future<void> saveSettings(Map<String, String> settings);
}
