/// Versioned, human-readable JSON export / import for the whole of Korda's
/// user state: custom instruments, the prayer catalog, goals, session history,
/// the resumable session and settings.
///
/// The format is deliberately plain — indented JSON, no compression, no
/// opaque blobs — so a practitioner can read, diff and hand-edit their own
/// backup. [JsonPortabilityService.bundleToJson] and
/// [JsonPortabilityService.bundleFromJson] are pure and synchronous, which is
/// what makes the round trip unit-testable without a database.
library;

import 'dart:convert';
import 'dart:io';

import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/practice_goal.dart';
import 'package:korda/domain/models/prayer_text.dart';
import 'package:korda/domain/models/session_state.dart';
import 'package:korda/domain/services/storage_repository.dart';

/// A complete snapshot of a Korda installation.
class KordaBackupBundle {
  factory KordaBackupBundle.fromMap(Map<dynamic, dynamic> map) {
    return KordaBackupBundle(
      schemaVersion: JsonPortabilityService.readSchemaVersion(map),
      exportedAt: _date(map['exportedAt']) ?? DateTime.now(),
      instruments: _list<InstrumentTemplate>(
        map['instruments'],
        InstrumentTemplate.fromMap,
      ),
      prayerContents: _list<PrayerContent>(
        map['prayerContents'],
        PrayerContent.fromMap,
      ),
      goals: _list<PracticeGoal>(map['goals'], PracticeGoal.fromMap),
      history: _list<CompletionLog>(map['history'], CompletionLog.fromMap),
      session: _sessionFrom(map['session']),
      settings: _settingsFrom(map['settings']),
    );
  }

  factory KordaBackupBundle.fromJson(String raw) =>
      KordaBackupBundle.fromMap(JsonPortabilityService.decodeRoot(raw));
  const KordaBackupBundle({
    required this.schemaVersion,
    required this.exportedAt,
    required this.instruments,
    required this.prayerContents,
    required this.goals,
    required this.history,
    this.session,
    this.settings = const <String, String>{},
  });

  final int schemaVersion;
  final DateTime exportedAt;

  final List<InstrumentTemplate> instruments;
  final List<PrayerContent> prayerContents;
  final List<PracticeGoal> goals;
  final List<CompletionLog> history;

  /// The session that was in flight, when one exists.
  final SessionState? session;

  final Map<String, String> settings;

  int get totalRecords =>
      instruments.length +
      prayerContents.length +
      goals.length +
      history.length +
      (session == null ? 0 : 1) +
      settings.length;

  Map<String, dynamic> toMap() => <String, dynamic>{
    'schemaVersion': schemaVersion,
    'app': JsonPortabilityService.appTag,
    'exportedAt': exportedAt.toIso8601String(),
    'instruments': instruments.map((e) => e.toMap()).toList(growable: false),
    'prayerContents': prayerContents
        .map((e) => e.toMap())
        .toList(growable: false),
    'goals': goals.map((e) => e.toMap()).toList(growable: false),
    'history': history.map((e) => e.toMap()).toList(growable: false),
    'session': session?.toMap(),
    'settings': settings,
  };

  String toJson({bool pretty = true}) =>
      pretty ? _prettyEncoder.convert(toMap()) : jsonEncode(toMap());

  static const JsonEncoder _prettyEncoder = JsonEncoder.withIndent('  ');

  static List<T> _list<T>(
    Object? raw,
    T Function(Map<dynamic, dynamic>) build,
  ) {
    if (raw is! List) return <T>[];
    final result = <T>[];
    for (final entry in raw) {
      if (entry is Map) result.add(build(entry));
    }
    return result;
  }

  static SessionState? _sessionFrom(Object? raw) {
    if (raw is! Map) return null;
    return SessionState.fromMap(raw);
  }

  static Map<String, String> _settingsFrom(Object? raw) {
    if (raw is! Map) return const <String, String>{};
    return <String, String>{
      for (final entry in raw.entries)
        entry.key.toString(): entry.value?.toString() ?? '',
    };
  }

  static DateTime? _date(Object? raw) {
    if (raw == null) return null;
    if (raw is DateTime) return raw;
    return DateTime.tryParse(raw.toString());
  }

  @override
  String toString() =>
      'KordaBackupBundle(schema $schemaVersion, '
      '${instruments.length} instruments, ${goals.length} goals, '
      '${history.length} history entries)';
}

/// What an import actually changed on disk.
class ImportReport {
  const ImportReport({
    required this.instruments,
    required this.prayerContents,
    required this.goals,
    required this.historyEntries,
    required this.sessionRestored,
    this.warnings = const <String>[],
  });

  final int instruments;
  final int prayerContents;
  final int goals;
  final int historyEntries;
  final bool sessionRestored;
  final List<String> warnings;

  int get totalRestored =>
      instruments +
      prayerContents +
      goals +
      historyEntries +
      (sessionRestored ? 1 : 0);

  @override
  String toString() =>
      'ImportReport($totalRestored restored, '
      '${warnings.length} warnings)';
}

/// Exports and restores [KordaBackupBundle] documents through a
/// [StorageRepository].
class JsonPortabilityService {
  const JsonPortabilityService({required this.repository});

  /// Marker written into every document so a stray JSON file is recognizable.
  static const String appTag = 'korda';

  /// Bump only for breaking changes; older documents stay importable.
  static const int schemaVersion = 1;

  static const String fileExtension = 'korda.json';

  static const String defaultFileName = 'korda-backup.korda.json';

  static const String mimeDescription = 'Korda JSON backup';

  final StorageRepository repository;

  // --- Export ----------------------------------------------------------------

  /// Reads every store and assembles a snapshot. Pure reads, no mutation.
  Future<KordaBackupBundle> buildBundle() async {
    return KordaBackupBundle(
      schemaVersion: schemaVersion,
      exportedAt: DateTime.now(),
      instruments: await repository.loadInstruments(),
      prayerContents: (await repository.loadPrayerCatalog()).values.toList(),
      goals: await repository.loadGoals(),
      history: await repository.loadCompletionLogs(limit: 0),
      session: await repository.loadActiveSession(),
      settings: await repository.loadSettings(),
    );
  }

  Future<String> exportToJson({bool pretty = true}) async =>
      bundleToJson(await buildBundle(), pretty: pretty);

  /// Writes the snapshot into [directoryPath] and returns the created file.
  Future<File> exportToFile(String directoryPath, {String? fileName}) async {
    final json = await exportToJson();
    final file = File(_join(directoryPath, fileName ?? defaultFileName));
    await file.writeAsString(json, flush: true);
    return file;
  }

  // --- Import ----------------------------------------------------------------

  /// Upserts everything in [raw] through the repository.
  ///
  /// When [replaceExisting] is true, custom instruments and goals that are not
  /// part of the bundle are removed first; seeded catalog instruments are never
  /// removed (the repository refuses) and a warning is recorded instead.
  Future<ImportReport> importFromJson(
    String raw, {
    bool replaceExisting = false,
  }) async {
    final bundle = bundleFromJson(raw);
    final warnings = <String>[];

    if (replaceExisting) {
      final keepInstruments = bundle.instruments.map((e) => e.id).toSet();
      for (final existing in await repository.loadInstruments()) {
        if (!existing.isCustom || keepInstruments.contains(existing.id)) {
          continue;
        }
        await repository.deleteInstrument(existing.id);
        warnings.add('removed custom instrument "${existing.id}"');
      }
      final keepGoals = bundle.goals.map((e) => e.id).toSet();
      for (final existing in await repository.loadGoals()) {
        if (keepGoals.contains(existing.id)) continue;
        await repository.deleteGoal(existing.id);
        warnings.add('removed goal "${existing.id}"');
      }
    }

    if (bundle.prayerContents.isNotEmpty) {
      await repository.savePrayerContents(bundle.prayerContents);
    }
    for (final template in bundle.instruments) {
      await repository.saveInstrument(template);
    }
    for (final goal in bundle.goals) {
      await repository.saveGoal(goal);
    }
    for (final entry in bundle.history) {
      await repository.appendCompletionLog(entry);
    }
    if (bundle.session != null) {
      await repository.saveSessionState(bundle.session!);
    }
    if (bundle.settings.isNotEmpty) {
      await repository.saveSettings(bundle.settings);
    }

    if (bundle.schemaVersion < schemaVersion) {
      warnings.add(
        'document uses schema ${bundle.schemaVersion}; '
        'imported into schema $schemaVersion',
      );
    }

    return ImportReport(
      instruments: bundle.instruments.length,
      prayerContents: bundle.prayerContents.length,
      goals: bundle.goals.length,
      historyEntries: bundle.history.length,
      sessionRestored: bundle.session != null,
      warnings: warnings,
    );
  }

  /// Reads [filePath] and imports it.
  Future<ImportReport> importFromFile(
    String filePath, {
    bool replaceExisting = false,
  }) async {
    final file = File(filePath);
    if (!await file.exists()) {
      throw StorageFormatException('no backup file at "$filePath"');
    }
    return importFromJson(
      await file.readAsString(),
      replaceExisting: replaceExisting,
    );
  }

  // --- Pure, testable codec ---------------------------------------------------

  String bundleToJson(KordaBackupBundle bundle, {bool pretty = true}) =>
      bundle.toJson(pretty: pretty);

  /// Parses and validates [raw]. Throws [StorageFormatException] for anything
  /// that is not a Korda document this build can read.
  KordaBackupBundle bundleFromJson(String raw) =>
      KordaBackupBundle.fromMap(decodeRoot(raw));

  /// Decodes [raw] and asserts it is a compatible Korda root object.
  static Map<dynamic, dynamic> decodeRoot(String raw) {
    if (raw.trim().isEmpty) {
      throw const StorageFormatException('backup document is empty');
    }
    Object? decoded;
    try {
      decoded = jsonDecode(raw);
    } on FormatException catch (error) {
      throw StorageFormatException(
        'backup is not valid JSON: ${error.message}',
      );
    }
    if (decoded is! Map) {
      throw const StorageFormatException('backup root must be a JSON object');
    }
    readSchemaVersion(decoded);
    return decoded;
  }

  /// Reads and validates the `schemaVersion` key of a decoded root object.
  static int readSchemaVersion(Map<dynamic, dynamic> root) {
    final rawVersion = root['schemaVersion'];
    if (rawVersion == null) {
      throw const StorageFormatException(
        'backup is missing the "schemaVersion" field',
      );
    }
    final version = rawVersion is num
        ? rawVersion.toInt()
        : int.tryParse(rawVersion.toString());
    if (version == null) {
      throw StorageFormatException(
        'backup "schemaVersion" is not a number: $rawVersion',
      );
    }
    if (version > schemaVersion) {
      throw StorageFormatException(
        'backup schema $version is newer than this build (schema $schemaVersion)',
      );
    }
    if (version < 1) {
      throw StorageFormatException('invalid backup schema version: $version');
    }
    return version;
  }

  static String _join(String directoryPath, String fileName) {
    if (directoryPath.isEmpty) return fileName;
    if (directoryPath.endsWith(Platform.pathSeparator)) {
      return '$directoryPath$fileName';
    }
    return '$directoryPath${Platform.pathSeparator}$fileName';
  }
}
