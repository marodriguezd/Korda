/// A complete in-memory [StorageRepository], shared by the tests and the
/// widget previews (`lib/previews/`).
///
/// Mirrors the SQLite implementation's observable contract — including the
/// documented `limit <= 0` means "no limit" rule for [loadCompletionLogs],
/// the refusal to persist an invalid instrument, and the refusal to delete
/// a seeded instrument — without touching a database file, so the provider
/// graph, the JSON codec, the widgets and the preview catalogue can all be
/// exercised off-device with the shipped seed catalog.
library;

import 'package:korda/data/seeds/default_catalog_seeds.dart';
import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/practice_goal.dart';
import 'package:korda/domain/models/prayer_text.dart';
import 'package:korda/domain/models/session_state.dart';
import 'package:korda/domain/services/storage_repository.dart';

class InMemoryStorageRepository implements StorageRepository {
  final Map<String, InstrumentTemplate> instruments =
      <String, InstrumentTemplate>{};
  final Map<String, PrayerContent> prayers = <String, PrayerContent>{};
  final Map<String, PracticeGoal> goals = <String, PracticeGoal>{};
  final List<CompletionLog> history = <CompletionLog>[];
  final Map<String, String> settings = <String, String>{};
  SessionState? session;
  bool initialized = false;

  /// Installs the shipped seed catalog exactly as the SQLite repository would
  /// on a first launch.
  Future<void> seedCatalog() async {
    await savePrayerContents(buildDefaultPrayerContents());
    for (final template in buildDefaultInstrumentTemplates()) {
      await saveInstrument(template);
    }
  }

  @override
  Future<void> initialize() async => initialized = true;

  @override
  Future<void> dispose() async => initialized = false;

  @override
  Future<List<InstrumentTemplate>> loadInstruments() async =>
      instruments.values.toList(growable: false);

  @override
  Future<void> saveInstrument(InstrumentTemplate template) async {
    final problems = template.validate();
    if (problems.isNotEmpty) {
      throw StorageFormatException(
        'refusing to persist instrument "${template.id}": '
        '${problems.join('; ')}',
      );
    }
    instruments[template.id] = template;
  }

  @override
  Future<void> deleteInstrument(String id) async {
    // Seeded instruments are part of the catalog and are restored on the next
    // launch, so removing them would silently resurrect them. Refuse instead,
    // exactly as the SQLite implementation does.
    if (kSeedInstrumentIds.contains(id)) return;
    instruments.remove(id);
  }

  @override
  Future<Map<String, PrayerContent>> loadPrayerCatalog() async =>
      Map<String, PrayerContent>.of(prayers);

  @override
  Future<void> savePrayerContents(List<PrayerContent> contents) async {
    for (final content in contents) {
      prayers[content.id] = content;
    }
  }

  @override
  Future<SessionState?> loadActiveSession() async => session;

  @override
  Future<void> saveSessionState(SessionState state) async => session = state;

  @override
  Future<void> clearSessionState() async => session = null;

  @override
  Future<List<PracticeGoal>> loadGoals() async => goals.values.toList();

  @override
  Future<void> saveGoal(PracticeGoal goal) async => goals[goal.id] = goal;

  @override
  Future<void> deleteGoal(String id) async => goals.remove(id);

  @override
  Future<void> appendCompletionLog(CompletionLog log) async => history.add(log);

  /// `limit <= 0` means "no limit", matching the SQLite implementation.
  @override
  Future<List<CompletionLog>> loadCompletionLogs({int limit = 100}) async =>
      (limit <= 0 ? history : history.take(limit)).toList(growable: false);

  @override
  Future<Map<String, String>> loadSettings() async =>
      Map<String, String>.of(settings);

  @override
  Future<void> saveSettings(Map<String, String> values) async =>
      settings.addAll(values);
}
