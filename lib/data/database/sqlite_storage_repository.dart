/// SQLite persistence for Korda.
///
/// Uses `sqflite_common_ffi` on Linux/Windows/macOS and the platform `sqflite`
/// factory on Android/iOS. Raw SQL only — no `drift`, no code generation, no
/// network. The whole database lives in a single file on the user's device.
///
/// The table layout mirrors the frozen `lib/domain/` models one-to-one; see the
/// `_createSchema` statements for the authoritative columns.
library;

import 'dart:convert';
import 'dart:io';

import 'package:korda/data/seeds/default_catalog_seeds.dart';
import 'package:korda/domain/models/bead_node.dart';
import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/practice_goal.dart';
import 'package:korda/domain/models/prayer_text.dart';
import 'package:korda/domain/models/session_state.dart';
import 'package:korda/domain/models/tradition_profile.dart';
import 'package:korda/domain/services/storage_repository.dart';
import 'package:path/path.dart' as p;
import 'package:path_provider/path_provider.dart';
import 'package:sqflite/sqflite.dart' as sqflite;
import 'package:sqflite_common_ffi/sqflite_ffi.dart' as ffi;

/// [StorageRepository] backed by a local SQLite file.
class SqliteStorageRepository implements StorageRepository {
  SqliteStorageRepository({
    String? databasePath,
    this._seedInstruments,
    this._seedPrayerContents,
  }) : _explicitPath = databasePath;

  // --- Tables ----------------------------------------------------------------

  static const String tableInstruments = 'instruments';
  static const String tableBeadNodes = 'bead_nodes';
  static const String tablePrayerContents = 'prayer_contents';
  static const String tableSessionState = 'session_state';
  static const String tableGoals = 'goals';
  static const String tableCompletionLogs = 'completion_logs';
  static const String tableSettings = 'settings';

  static const String databaseFileName = 'korda.db';
  static const int schemaVersion = 1;

  static const String _subDir = 'korda';

  final String? _explicitPath;
  final List<InstrumentTemplate>? _seedInstruments;
  final List<PrayerContent>? _seedPrayerContents;

  sqflite.Database? _db;
  Future<sqflite.Database>? _opening;

  static bool _ffiRegistered = false;
  static bool get _isDesktop =>
      Platform.isLinux || Platform.isWindows || Platform.isMacOS;

  /// Initializes the FFI SQLite factory. Idempotent, and a no-op on Android/iOS.
  ///
  /// Call once during `main()` before `runApp`, or rely on [initialize] which
  /// calls it itself on desktop platforms.
  static void registerFfiFactory() {
    if (_ffiRegistered || !_isDesktop) return;
    ffi.sqfliteFfiInit();
    _ffiRegistered = true;
  }

  // --- Lifecycle -------------------------------------------------------------

  @override
  Future<void> initialize() async {
    if (_db != null) return;
    _opening ??= _openAndSeed();
    _db = await _opening;
  }

  @override
  Future<void> dispose() async {
    final db = _db;
    _db = null;
    _opening = null;
    if (db != null) {
      await db.close();
    }
  }

  Future<sqflite.Database> _openAndSeed() async {
    final path = await _resolveDatabasePath();
    sqflite.DatabaseFactory factory;
    if (_isDesktop) {
      registerFfiFactory();
      factory = ffi.databaseFactoryFfi;
    } else {
      factory = sqflite.databaseFactory;
    }
    final db = await factory.openDatabase(
      path,
      options: sqflite.OpenDatabaseOptions(
        version: schemaVersion,
        onConfigure: (db) async {
          await db.execute('PRAGMA foreign_keys = ON');
          try {
            await db.execute('PRAGMA journal_mode = WAL');
          } on Object {
            // WAL is unavailable for in-memory / some FFI configurations.
          }
          try {
            await db.execute('PRAGMA synchronous = NORMAL');
          } on Object {
            // Best effort; the default is safe.
          }
        },
        onCreate: (db, version) async {
          await _createSchema(db);
        },
        onUpgrade: (db, oldVersion, newVersion) async {
          // Every statement is `IF NOT EXISTS`, so re-running the schema is a
          // safe forward migration for additive changes.
          await _createSchema(db);
        },
      ),
    );
    await _installSeeds(db);
    return db;
  }

  Future<String> _resolveDatabasePath() async {
    final explicit = _explicitPath;
    if (explicit != null && explicit.isNotEmpty) return explicit;
    if (_isDesktop) {
      final support = await getApplicationSupportDirectory();
      final dir = Directory(p.join(support.path, _subDir));
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
      return p.join(dir.path, databaseFileName);
    }
    final base = await sqflite.getDatabasesPath();
    return p.join(base, databaseFileName);
  }

  Future<void> _createSchema(sqflite.Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableInstruments (
        id TEXT PRIMARY KEY,
        name_es TEXT NOT NULL DEFAULT '',
        name_en TEXT NOT NULL DEFAULT '',
        description_es TEXT NOT NULL DEFAULT '',
        description_en TEXT NOT NULL DEFAULT '',
        tradition TEXT NOT NULL,
        material TEXT NOT NULL,
        topology TEXT NOT NULL,
        reverse_on_loop INTEGER NOT NULL DEFAULT 0,
        is_custom INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableBeadNodes (
        instrument_id TEXT NOT NULL,
        node_index INTEGER NOT NULL,
        node_id TEXT NOT NULL,
        node_type TEXT NOT NULL,
        prayer_content_id TEXT NOT NULL,
        section_title_es TEXT,
        section_title_en TEXT,
        bead_number_in_subsection INTEGER NOT NULL DEFAULT 1,
        visual_radius_scale REAL NOT NULL DEFAULT 1.0,
        sub_section_index INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (instrument_id, node_index),
        FOREIGN KEY (instrument_id) REFERENCES $tableInstruments (id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tablePrayerContents (
        id TEXT PRIMARY KEY,
        title_es TEXT NOT NULL DEFAULT '',
        title_en TEXT NOT NULL DEFAULT '',
        original_script TEXT NOT NULL DEFAULT '',
        transliteration TEXT NOT NULL DEFAULT '',
        translation_es TEXT NOT NULL DEFAULT '',
        translation_en TEXT NOT NULL DEFAULT '',
        meditation_note_es TEXT NOT NULL DEFAULT '',
        meditation_note_en TEXT NOT NULL DEFAULT '',
        script_system TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableSessionState (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        payload TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableGoals (
        id TEXT PRIMARY KEY,
        title_es TEXT NOT NULL DEFAULT '',
        title_en TEXT NOT NULL DEFAULT '',
        tradition TEXT NOT NULL,
        instrument_id TEXT NOT NULL,
        target_total_beads INTEGER NOT NULL DEFAULT 0,
        accumulated_beads INTEGER NOT NULL DEFAULT 0,
        target_days INTEGER NOT NULL DEFAULT 0,
        completed_days INTEGER NOT NULL DEFAULT 0,
        last_completed_date TEXT,
        created_at TEXT NOT NULL,
        note_es TEXT NOT NULL DEFAULT '',
        note_en TEXT NOT NULL DEFAULT ''
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableCompletionLogs (
        id TEXT PRIMARY KEY,
        instrument_id TEXT NOT NULL,
        goal_id TEXT,
        beads_counted INTEGER NOT NULL DEFAULT 0,
        rounds_completed INTEGER NOT NULL DEFAULT 0,
        started_at TEXT NOT NULL,
        ended_at TEXT NOT NULL
      )
    ''');
    await db.execute(
      'CREATE INDEX IF NOT EXISTS idx_completion_logs_ended_at '
      'ON $tableCompletionLogs (ended_at DESC)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS $tableSettings (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  // --- Seeding ---------------------------------------------------------------

  Future<void> _installSeeds(sqflite.Database db) async {
    final contents = _seedPrayerContents ?? buildDefaultPrayerContents();
    final existingContentIds = <String>{
      for (final row in await db.query(
        tablePrayerContents,
        columns: const ['id'],
      ))
        row['id']?.toString() ?? '',
    };
    final missingContents = contents
        .where((c) => !existingContentIds.contains(c.id))
        .toList();
    if (missingContents.isNotEmpty) {
      final batch = db.batch();
      for (final content in missingContents) {
        batch.insert(
          tablePrayerContents,
          _prayerToRow(content),
          conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    }

    final instruments = _seedInstruments ?? buildDefaultInstrumentTemplates();
    final existingInstrumentIds = <String>{
      for (final row in await db.query(tableInstruments, columns: const ['id']))
        row['id']?.toString() ?? '',
    };
    for (final template in instruments) {
      if (existingInstrumentIds.contains(template.id)) continue;
      await _writeInstrument(db, template);
    }
  }

  // --- Instruments -----------------------------------------------------------

  @override
  Future<List<InstrumentTemplate>> loadInstruments() async {
    final db = _ready;
    final instrumentRows = await db.query(tableInstruments);
    if (instrumentRows.isEmpty) return const <InstrumentTemplate>[];

    final nodeRows = await db.query(
      tableBeadNodes,
      orderBy: 'instrument_id ASC, node_index ASC',
    );
    final nodesByInstrument = <String, List<Map<String, dynamic>>>{};
    for (final row in nodeRows) {
      final id = row['instrument_id']?.toString() ?? '';
      nodesByInstrument
          .putIfAbsent(id, () => <Map<String, dynamic>>[])
          .add(row);
    }

    final result = instrumentRows
        .map(
          (row) => _instrumentFromRow(
            row,
            nodesByInstrument[row['id']?.toString() ?? ''] ??
                const <Map<String, dynamic>>[],
          ),
        )
        .toList();
    result.sort((a, b) {
      final byTradition = a.tradition.index.compareTo(b.tradition.index);
      if (byTradition != 0) return byTradition;
      return a.name.en.toLowerCase().compareTo(b.name.en.toLowerCase());
    });
    return result;
  }

  @override
  Future<InstrumentTemplate?> loadInstrument(String id) async {
    final db = _ready;
    final rows = await db.query(
      tableInstruments,
      where: 'id = ?',
      whereArgs: <Object?>[id],
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final nodeRows = await db.query(
      tableBeadNodes,
      where: 'instrument_id = ?',
      whereArgs: <Object?>[id],
      orderBy: 'node_index ASC',
    );
    return _instrumentFromRow(rows.first, nodeRows);
  }

  @override
  Future<void> saveInstrument(InstrumentTemplate template) async {
    final problems = template.validate();
    if (problems.isNotEmpty) {
      throw StorageFormatException(
        'refusing to persist instrument "${template.id}": '
        '${problems.join('; ')}',
      );
    }
    await _writeInstrument(_ready, template);
  }

  Future<void> _writeInstrument(
    sqflite.Database db,
    InstrumentTemplate template,
  ) async {
    final clean = template.reindexed();
    await db.transaction((txn) async {
      await txn.insert(
        tableInstruments,
        _instrumentToRow(clean),
        conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
      );
      await txn.delete(
        tableBeadNodes,
        where: 'instrument_id = ?',
        whereArgs: <Object?>[clean.id],
      );
      final batch = txn.batch();
      for (final node in clean.nodes) {
        batch.insert(
          tableBeadNodes,
          _nodeToRow(clean.id, node),
          conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    });
  }

  @override
  Future<void> deleteInstrument(String id) async {
    // Seeded instruments are part of the catalog and are restored on the next
    // launch, so removing them would silently resurrect them. Refuse instead.
    if (kSeedInstrumentIds.contains(id)) return;
    final db = _ready;
    await db.transaction((txn) async {
      await txn.delete(
        tableBeadNodes,
        where: 'instrument_id = ?',
        whereArgs: <Object?>[id],
      );
      await txn.delete(
        tableInstruments,
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
    });
  }

  // --- Prayer content --------------------------------------------------------

  @override
  Future<Map<String, PrayerContent>> loadPrayerCatalog() async {
    final rows = await _ready.query(tablePrayerContents, orderBy: 'id ASC');
    final catalog = <String, PrayerContent>{};
    for (final row in rows) {
      final content = _prayerFromRow(row);
      catalog[content.id] = content;
    }
    return catalog;
  }

  @override
  Future<void> savePrayerContents(List<PrayerContent> contents) async {
    if (contents.isEmpty) return;
    final batch = _ready.batch();
    for (final content in contents) {
      batch.insert(
        tablePrayerContents,
        _prayerToRow(content),
        conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  // --- Active session --------------------------------------------------------

  @override
  Future<SessionState?> loadActiveSession() async {
    final rows = await _ready.query(
      tableSessionState,
      where: 'id = 1',
      limit: 1,
    );
    if (rows.isEmpty) return null;
    final payload = rows.first['payload']?.toString();
    if (payload == null || payload.isEmpty) return null;
    final decoded = jsonDecode(payload);
    if (decoded is! Map) return null;
    return SessionState.fromMap(decoded);
  }

  /// Upserts the single active session row.
  ///
  /// Called on **every** bead transition, so this is one statement against a
  /// one-row table on a cached connection: no transaction, no query, and no
  /// `await` before the write. Budget is well under 5 ms.
  @override
  Future<void> saveSessionState(SessionState state) async {
    await _ready.insert(tableSessionState, <String, Object?>{
      'id': 1,
      'payload': jsonEncode(state.toMap()),
    }, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
  }

  @override
  Future<void> clearSessionState() async {
    await _ready.delete(tableSessionState, where: 'id = 1');
  }

  // --- Goals -----------------------------------------------------------------

  @override
  Future<List<PracticeGoal>> loadGoals() async {
    final rows = await _ready.query(tableGoals, orderBy: 'created_at DESC');
    return rows.map(_goalFromRow).toList(growable: false);
  }

  @override
  Future<void> saveGoal(PracticeGoal goal) async {
    await _ready.insert(
      tableGoals,
      _goalToRow(goal),
      conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteGoal(String id) async {
    await _ready.delete(tableGoals, where: 'id = ?', whereArgs: <Object?>[id]);
  }

  // --- History ---------------------------------------------------------------

  @override
  Future<void> appendCompletionLog(CompletionLog log) async {
    await _ready.insert(
      tableCompletionLogs,
      _logToRow(log),
      conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<CompletionLog>> loadCompletionLogs({int limit = 100}) async {
    final rows = await _ready.query(
      tableCompletionLogs,
      orderBy: 'ended_at DESC',
      limit: limit <= 0 ? null : limit,
    );
    return rows.map(_logFromRow).toList(growable: false);
  }

  // --- Settings --------------------------------------------------------------

  @override
  Future<Map<String, String>> loadSettings() async {
    final rows = await _ready.query(tableSettings);
    return <String, String>{
      for (final row in rows)
        row['key']?.toString() ?? '': row['value']?.toString() ?? '',
    };
  }

  @override
  Future<void> saveSettings(Map<String, String> settings) async {
    if (settings.isEmpty) return;
    final batch = _ready.batch();
    settings.forEach((key, value) {
      batch.insert(tableSettings, <String, Object?>{
        'key': key,
        'value': value,
      }, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
    });
    await batch.commit(noResult: true);
  }

  // --- Row mapping -----------------------------------------------------------

  sqflite.Database get _ready {
    final db = _db;
    if (db == null) {
      throw StateError(
        'SqliteStorageRepository.initialize() must be awaited before use.',
      );
    }
    return db;
  }

  static Map<String, Object?> _instrumentToRow(InstrumentTemplate t) =>
      <String, Object?>{
        'id': t.id,
        'name_es': t.name.es,
        'name_en': t.name.en,
        'description_es': t.description.es,
        'description_en': t.description.en,
        'tradition': t.tradition.id,
        'material': t.material.id,
        'topology': t.topology.id,
        'reverse_on_loop': t.reverseOnLoop ? 1 : 0,
        'is_custom': t.isCustom ? 1 : 0,
        'updated_at': DateTime.now().toIso8601String(),
      };

  static Map<String, Object?> _nodeToRow(String instrumentId, BeadNode node) =>
      <String, Object?>{
        'instrument_id': instrumentId,
        'node_index': node.index,
        'node_id': node.id,
        'node_type': node.nodeType.id,
        'prayer_content_id': node.prayerContentId,
        'section_title_es': node.sectionTitle?.es,
        'section_title_en': node.sectionTitle?.en,
        'bead_number_in_subsection': node.beadNumberInSubSection,
        'visual_radius_scale': node.visualRadiusScale,
        'sub_section_index': node.subSectionIndex,
      };

  static Map<String, Object?> _prayerToRow(PrayerContent c) =>
      <String, Object?>{
        'id': c.id,
        'title_es': c.title.es,
        'title_en': c.title.en,
        'original_script': c.originalScript,
        'transliteration': c.transliteration,
        'translation_es': c.translation.es,
        'translation_en': c.translation.en,
        'meditation_note_es': c.meditationNote.es,
        'meditation_note_en': c.meditationNote.en,
        'script_system': c.originalScriptLanguage.id,
      };

  static Map<String, Object?> _goalToRow(PracticeGoal goal) =>
      <String, Object?>{
        'id': goal.id,
        'title_es': goal.title.es,
        'title_en': goal.title.en,
        'tradition': goal.tradition.id,
        'instrument_id': goal.instrumentId,
        'target_total_beads': goal.targetTotalBeads,
        'accumulated_beads': goal.accumulatedBeads,
        'target_days': goal.targetDays,
        'completed_days': goal.completedDays,
        'last_completed_date': goal.lastCompletedDate?.toIso8601String(),
        'created_at': goal.createdAt.toIso8601String(),
        'note_es': goal.note.es,
        'note_en': goal.note.en,
      };

  static Map<String, Object?> _logToRow(CompletionLog log) => <String, Object?>{
    'id': log.id,
    'instrument_id': log.instrumentId,
    'goal_id': log.goalId,
    'beads_counted': log.beadsCounted,
    'rounds_completed': log.roundsCompleted,
    'started_at': log.startedAt.toIso8601String(),
    'ended_at': log.endedAt.toIso8601String(),
  };

  static InstrumentTemplate _instrumentFromRow(
    Map<String, Object?> row,
    List<Map<String, Object?>> nodeRows,
  ) {
    return InstrumentTemplate.fromMap(<String, dynamic>{
      'id': _str(row['id']),
      'name': <String, dynamic>{
        'es': _str(row['name_es']),
        'en': _str(row['name_en']),
      },
      'description': <String, dynamic>{
        'es': _str(row['description_es']),
        'en': _str(row['description_en']),
      },
      'tradition': _str(row['tradition']),
      'material': _str(row['material']),
      'topology': _str(row['topology']),
      'reverseOnLoop': _int(row['reverse_on_loop']) == 1,
      'isCustom': _int(row['is_custom']) == 1,
      'nodes': <Map<String, dynamic>>[
        for (final node in nodeRows)
          <String, dynamic>{
            'index': _int(node['node_index']),
            'id': _str(node['node_id']),
            'nodeType': _str(node['node_type']),
            'prayerContentId': _str(node['prayer_content_id']),
            'sectionTitle': _nullableLocalized(
              node['section_title_es'],
              node['section_title_en'],
            ),
            'beadNumberInSubSection': _int(node['bead_number_in_subsection']),
            'visualRadiusScale': _double(
              node['visual_radius_scale'],
              fallback: 1.0,
            ),
            'subSectionIndex': _int(node['sub_section_index']),
          },
      ],
    });
  }

  static PrayerContent _prayerFromRow(Map<String, Object?> row) =>
      PrayerContent(
        id: _str(row['id']),
        title: LocalizedText(
          es: _str(row['title_es']),
          en: _str(row['title_en']),
        ),
        originalScript: _str(row['original_script']),
        transliteration: _str(row['transliteration']),
        translation: LocalizedText(
          es: _str(row['translation_es']),
          en: _str(row['translation_en']),
        ),
        meditationNote: LocalizedText(
          es: _str(row['meditation_note_es']),
          en: _str(row['meditation_note_en']),
        ),
        originalScriptLanguage: ScriptSystem.fromId(row['script_system']),
      );

  static PracticeGoal _goalFromRow(Map<String, Object?> row) => PracticeGoal(
    id: _str(row['id']),
    title: LocalizedText(es: _str(row['title_es']), en: _str(row['title_en'])),
    tradition: TraditionType.fromId(row['tradition']),
    instrumentId: _str(row['instrument_id']),
    targetTotalBeads: _int(row['target_total_beads']),
    accumulatedBeads: _int(row['accumulated_beads']),
    targetDays: _int(row['target_days']),
    completedDays: _int(row['completed_days']),
    lastCompletedDate: _date(row['last_completed_date']),
    createdAt: _date(row['created_at']) ?? DateTime.now(),
    note: LocalizedText(es: _str(row['note_es']), en: _str(row['note_en'])),
  );

  static CompletionLog _logFromRow(Map<String, Object?> row) {
    final startedAt = _date(row['started_at']) ?? DateTime.now();
    return CompletionLog(
      id: _str(row['id']),
      instrumentId: _str(row['instrument_id']),
      goalId: row['goal_id'] == null ? null : _str(row['goal_id']),
      beadsCounted: _int(row['beads_counted']),
      roundsCompleted: _int(row['rounds_completed']),
      startedAt: startedAt,
      endedAt: _date(row['ended_at']) ?? startedAt,
    );
  }

  static Map<String, dynamic>? _nullableLocalized(Object? es, Object? en) {
    if (es == null && en == null) return null;
    return <String, dynamic>{'es': _str(es), 'en': _str(en)};
  }

  static String _str(Object? value) => value?.toString() ?? '';

  static int _int(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double _double(Object? value, {double fallback = 0}) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }

  static DateTime? _date(Object? value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }
}
