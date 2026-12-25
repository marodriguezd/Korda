/// SQLite persistence for Korda.
///
/// Uses `sqflite_common_ffi` on Linux/Windows/macOS and the platform `sqflite`
/// factory on Android. Raw SQL only — no `drift`, no code generation, no
/// network. The whole database lives in a single file on the user's device.
///
/// The table layout mirrors the frozen `lib/domain/` models one-to-one; see the
/// `_createSchema` statements for the authoritative columns.
///
/// This class owns the database lifecycle, the schema and the CRUD surface.
/// Seed installation lives in `sqlite_seed_installer.dart` and row ↔ model
/// mapping in `sqlite_row_mapping.dart`; the on-disk constants they share
/// live in `sqlite_schema.dart`.
library;

import 'dart:convert';
import 'dart:io';

import 'package:korda/data/database/sqlite_row_mapping.dart';
import 'package:korda/data/database/sqlite_schema.dart';
import 'package:korda/data/database/sqlite_seed_installer.dart';
import 'package:korda/data/seeds/default_catalog_seeds.dart';
import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/practice_goal.dart';
import 'package:korda/domain/models/prayer_text.dart';
import 'package:korda/domain/models/session_state.dart';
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
    try {
      _db = await _opening;
    } on Object {
      // Do not cache a failed open for the life of the process: the next
      // call retries instead of re-awaiting the same failed future.
      _opening = null;
      rethrow;
    }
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
        version: SqliteSchema.schemaVersion,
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
          if (oldVersion < 2) await _migrateToV2(db);
        },
      ),
    );
    final installer = SqliteSeedInstaller(
      instruments: _seedInstruments,
      prayerContents: _seedPrayerContents,
    );
    await installer.install(db, writeInstrument: _writeInstrument);
    return db;
  }

  Future<String> _resolveDatabasePath() async {
    final explicit = _explicitPath;
    if (explicit != null && explicit.isNotEmpty) return explicit;
    if (_isDesktop) {
      final support = await getApplicationSupportDirectory();
      final dir = Directory(p.join(support.path, SqliteSchema.subDir));
      if (!dir.existsSync()) {
        dir.createSync(recursive: true);
      }
      return p.join(dir.path, SqliteSchema.databaseFileName);
    }
    final base = await sqflite.getDatabasesPath();
    return p.join(base, SqliteSchema.databaseFileName);
  }

  Future<void> _createSchema(sqflite.Database db) async {
    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${SqliteSchema.tableInstruments} (
        id TEXT PRIMARY KEY,
        name_es TEXT NOT NULL DEFAULT '',
        name_en TEXT NOT NULL DEFAULT '',
        name_i18n TEXT NOT NULL DEFAULT '{}',
        description_es TEXT NOT NULL DEFAULT '',
        description_en TEXT NOT NULL DEFAULT '',
        description_i18n TEXT NOT NULL DEFAULT '{}',
        tradition TEXT NOT NULL,
        material TEXT NOT NULL,
        topology TEXT NOT NULL,
        reverse_on_loop INTEGER NOT NULL DEFAULT 0,
        is_custom INTEGER NOT NULL DEFAULT 0,
        updated_at TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${SqliteSchema.tableBeadNodes} (
        instrument_id TEXT NOT NULL,
        node_index INTEGER NOT NULL,
        node_id TEXT NOT NULL,
        node_type TEXT NOT NULL,
        prayer_content_id TEXT NOT NULL,
        section_title_es TEXT,
        section_title_en TEXT,
        section_title_i18n TEXT,
        bead_number_in_subsection INTEGER NOT NULL DEFAULT 1,
        visual_radius_scale REAL NOT NULL DEFAULT 1.0,
        sub_section_index INTEGER NOT NULL DEFAULT 0,
        PRIMARY KEY (instrument_id, node_index),
        FOREIGN KEY (instrument_id) REFERENCES ${SqliteSchema.tableInstruments} (id)
          ON DELETE CASCADE
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${SqliteSchema.tablePrayerContents} (
        id TEXT PRIMARY KEY,
        title_es TEXT NOT NULL DEFAULT '',
        title_en TEXT NOT NULL DEFAULT '',
        title_i18n TEXT NOT NULL DEFAULT '{}',
        original_script TEXT NOT NULL DEFAULT '',
        transliteration TEXT NOT NULL DEFAULT '',
        translation_es TEXT NOT NULL DEFAULT '',
        translation_en TEXT NOT NULL DEFAULT '',
        translation_i18n TEXT NOT NULL DEFAULT '{}',
        meditation_note_es TEXT NOT NULL DEFAULT '',
        meditation_note_en TEXT NOT NULL DEFAULT '',
        meditation_note_i18n TEXT NOT NULL DEFAULT '{}',
        script_system TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${SqliteSchema.tableSessionState} (
        id INTEGER PRIMARY KEY CHECK (id = 1),
        payload TEXT NOT NULL
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${SqliteSchema.tableGoals} (
        id TEXT PRIMARY KEY,
        title_es TEXT NOT NULL DEFAULT '',
        title_en TEXT NOT NULL DEFAULT '',
        title_i18n TEXT NOT NULL DEFAULT '{}',
        tradition TEXT NOT NULL,
        instrument_id TEXT NOT NULL,
        target_total_beads INTEGER NOT NULL DEFAULT 0,
        accumulated_beads INTEGER NOT NULL DEFAULT 0,
        target_days INTEGER NOT NULL DEFAULT 0,
        completed_days INTEGER NOT NULL DEFAULT 0,
        last_completed_date TEXT,
        created_at TEXT NOT NULL,
        note_es TEXT NOT NULL DEFAULT '',
        note_en TEXT NOT NULL DEFAULT '',
        note_i18n TEXT NOT NULL DEFAULT '{}'
      )
    ''');

    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${SqliteSchema.tableCompletionLogs} (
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
      'ON ${SqliteSchema.tableCompletionLogs} (ended_at DESC)',
    );

    await db.execute('''
      CREATE TABLE IF NOT EXISTS ${SqliteSchema.tableSettings} (
        key TEXT PRIMARY KEY,
        value TEXT NOT NULL
      )
    ''');
  }

  // --- Instruments -----------------------------------------------------------

  @override
  Future<List<InstrumentTemplate>> loadInstruments() async {
    final db = _ready;
    final instrumentRows = await db.query(SqliteSchema.tableInstruments);
    if (instrumentRows.isEmpty) return const <InstrumentTemplate>[];

    final nodeRows = await db.query(
      SqliteSchema.tableBeadNodes,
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
          (row) => SqliteRowMapping.instrumentFromRow(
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
        SqliteSchema.tableInstruments,
        SqliteRowMapping.instrumentToRow(clean),
        conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
      );
      await txn.delete(
        SqliteSchema.tableBeadNodes,
        where: 'instrument_id = ?',
        whereArgs: <Object?>[clean.id],
      );
      final batch = txn.batch();
      for (final node in clean.nodes) {
        batch.insert(
          SqliteSchema.tableBeadNodes,
          SqliteRowMapping.nodeToRow(clean.id, node),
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
        SqliteSchema.tableBeadNodes,
        where: 'instrument_id = ?',
        whereArgs: <Object?>[id],
      );
      await txn.delete(
        SqliteSchema.tableInstruments,
        where: 'id = ?',
        whereArgs: <Object?>[id],
      );
    });
  }

  // --- Prayer content --------------------------------------------------------

  @override
  Future<Map<String, PrayerContent>> loadPrayerCatalog() async {
    final rows = await _ready.query(
      SqliteSchema.tablePrayerContents,
      orderBy: 'id ASC',
    );
    final catalog = <String, PrayerContent>{};
    for (final row in rows) {
      final content = SqliteRowMapping.prayerFromRow(row);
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
        SqliteSchema.tablePrayerContents,
        SqliteRowMapping.prayerToRow(content),
        conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
      );
    }
    await batch.commit(noResult: true);
  }

  // --- Active session --------------------------------------------------------

  @override
  Future<SessionState?> loadActiveSession() async {
    final rows = await _ready.query(
      SqliteSchema.tableSessionState,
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
  /// one-row table on a cached connection: no transaction, no query.
  /// Budget is well under 5 ms.
  @override
  Future<void> saveSessionState(SessionState state) async {
    await _ready.insert(SqliteSchema.tableSessionState, <String, Object?>{
      'id': 1,
      'payload': jsonEncode(state.toMap()),
    }, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
  }

  @override
  Future<void> clearSessionState() async {
    await _ready.delete(SqliteSchema.tableSessionState, where: 'id = 1');
  }

  // --- Goals -----------------------------------------------------------------

  @override
  Future<List<PracticeGoal>> loadGoals() async {
    final rows = await _ready.query(
      SqliteSchema.tableGoals,
      orderBy: 'created_at DESC',
    );
    return rows.map(SqliteRowMapping.goalFromRow).toList(growable: false);
  }

  @override
  Future<void> saveGoal(PracticeGoal goal) async {
    await _ready.insert(
      SqliteSchema.tableGoals,
      SqliteRowMapping.goalToRow(goal),
      conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
    );
  }

  @override
  Future<void> deleteGoal(String id) async {
    await _ready.delete(
      SqliteSchema.tableGoals,
      where: 'id = ?',
      whereArgs: <Object?>[id],
    );
  }

  // --- History ---------------------------------------------------------------

  @override
  Future<void> appendCompletionLog(CompletionLog log) async {
    await _ready.insert(
      SqliteSchema.tableCompletionLogs,
      SqliteRowMapping.logToRow(log),
      conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
    );
  }

  @override
  Future<List<CompletionLog>> loadCompletionLogs({int limit = 100}) async {
    final rows = await _ready.query(
      SqliteSchema.tableCompletionLogs,
      orderBy: 'ended_at DESC',
      limit: limit <= 0 ? null : limit,
    );
    return rows.map(SqliteRowMapping.logFromRow).toList(growable: false);
  }

  // --- Settings --------------------------------------------------------------

  @override
  Future<Map<String, String>> loadSettings() async {
    final rows = await _ready.query(SqliteSchema.tableSettings);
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
      batch.insert(SqliteSchema.tableSettings, <String, Object?>{
        'key': key,
        'value': value,
      }, conflictAlgorithm: sqflite.ConflictAlgorithm.replace);
    });
    await batch.commit(noResult: true);
  }

  // --- Migration -------------------------------------------------------------

  sqflite.Database get _ready {
    final db = _db;
    if (db == null) {
      throw StateError(
        'SqliteStorageRepository.initialize() must be awaited before use.',
      );
    }
    return db;
  }

  /// Schema v1 → v2: add the `<field>_i18n` columns (CREATE TABLE IF NOT
  /// EXISTS does not add columns to existing tables) and backfill them
  /// from the legacy es/en pairs for every existing row.
  Future<void> _migrateToV2(sqflite.Database db) async {
    const columns = <String, List<String>>{
      SqliteSchema.tableInstruments: <String>['name_i18n', 'description_i18n'],
      SqliteSchema.tableBeadNodes: <String>['section_title_i18n'],
      SqliteSchema.tablePrayerContents: <String>[
        'title_i18n',
        'translation_i18n',
        'meditation_note_i18n',
      ],
      SqliteSchema.tableGoals: <String>['title_i18n', 'note_i18n'],
    };
    for (final entry in columns.entries) {
      final existing = <String>{
        for (final row in await db.rawQuery('PRAGMA table_info(${entry.key})'))
          row['name']?.toString() ?? '',
      };
      for (final column in entry.value) {
        if (existing.contains(column)) continue;
        final nullable = entry.key == SqliteSchema.tableBeadNodes;
        await db.execute(
          'ALTER TABLE ${entry.key} ADD COLUMN $column TEXT'
          "${nullable ? '' : " NOT NULL DEFAULT '{}'"}",
        );
      }
    }
    await _backfillI18n(db, SqliteSchema.tableInstruments, 'name');
    await _backfillI18n(db, SqliteSchema.tableInstruments, 'description');
    await _backfillI18n(db, SqliteSchema.tablePrayerContents, 'title');
    await _backfillI18n(db, SqliteSchema.tablePrayerContents, 'translation');
    await _backfillI18n(
      db,
      SqliteSchema.tablePrayerContents,
      'meditation_note',
    );
    await _backfillI18n(db, SqliteSchema.tableGoals, 'title');
    await _backfillI18n(db, SqliteSchema.tableGoals, 'note');
    // Bead node section titles are nullable; backfill only non-null pairs.
    final nodeRows = await db.query(SqliteSchema.tableBeadNodes);
    for (final row in nodeRows) {
      final map = SqliteRowMapping.nullableLocalizedFromLegacy(
        row['section_title_es'],
        row['section_title_en'],
      );
      if (map == null) continue;
      await db.update(
        SqliteSchema.tableBeadNodes,
        <String, Object?>{'section_title_i18n': jsonEncode(map)},
        where: 'instrument_id = ? AND node_index = ?',
        whereArgs: <Object?>[row['instrument_id'], row['node_index']],
      );
    }
  }

  Future<void> _backfillI18n(
    sqflite.Database db,
    String table,
    String field,
  ) async {
    final rows = await db.query(table);
    for (final row in rows) {
      final map = <String, dynamic>{
        'es': SqliteRowMapping.strValue(row['${field}_es']),
        'en': SqliteRowMapping.strValue(row['${field}_en']),
      };
      await db.update(
        table,
        <String, Object?>{'${field}_i18n': jsonEncode(map)},
        where: 'id = ?',
        whereArgs: <Object?>[row['id']],
      );
    }
  }
}
