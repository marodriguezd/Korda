/// Installs the shipped seed catalog into an open database and keeps it
/// current on later boots: missing rows are inserted, the weekday-bound
/// Rosary is re-pointed at today's mystery set, and stored i18n maps are
/// filled with languages shipped after the install. Seed rows are
/// app-owned, but their texts become user data once installed — the
/// refreshes below never overwrite a stored rendering.
library;

import 'package:korda/data/database/sqlite_row_mapping.dart';
import 'package:korda/data/database/sqlite_schema.dart';
import 'package:korda/data/seeds/default_catalog_seeds.dart';
import 'package:korda/domain/models/bead_node.dart';
import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/prayer_text.dart';
import 'package:sqflite/sqflite.dart' as sqflite;

/// Writes instruments the way the repository itself does (reindexed, in a
/// transaction); injected so seed installation and CRUD share one writer.
typedef InstrumentWriter = Future<void> Function(
  sqflite.Database db,
  InstrumentTemplate template,
);

class SqliteSeedInstaller {
  SqliteSeedInstaller({
    List<InstrumentTemplate>? instruments,
    List<PrayerContent>? prayerContents,
  }) : _seedInstruments = instruments,
       _seedPrayerContents = prayerContents;

  final List<InstrumentTemplate>? _seedInstruments;
  final List<PrayerContent>? _seedPrayerContents;

  Future<void> install(
    sqflite.Database db, {
    required InstrumentWriter writeInstrument,
  }) async {
    final contents = _seedPrayerContents ?? buildDefaultPrayerContents();
    final existingContentIds = <String>{
      for (final row in await db.query(
        SqliteSchema.tablePrayerContents,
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
          SqliteSchema.tablePrayerContents,
          SqliteRowMapping.prayerToRow(content),
          conflictAlgorithm: sqflite.ConflictAlgorithm.replace,
        );
      }
      await batch.commit(noResult: true);
    }

    final instruments = _seedInstruments ?? buildDefaultInstrumentTemplates();
    final existingInstrumentIds = <String>{
      for (final row in await db.query(
        SqliteSchema.tableInstruments,
        columns: const ['id'],
      ))
        row['id']?.toString() ?? '',
    };
    for (final template in instruments) {
      if (existingInstrumentIds.contains(template.id)) continue;
      await writeInstrument(db, template);
    }

    await _refreshDynamicSeedRosary(db, instruments);
    await _refreshSeedI18n(db, contents, instruments);
  }

  /// The Rosary seed is built for the weekday — its five meditation
  /// headers announce the day's mystery set — so a row installed on
  /// Monday would otherwise stay Monday's forever, while the catalog
  /// screen rebuilds the Rosary fresh for today: two sources of truth
  /// for the same instrument, and a restored session would resume on
  /// the installation day's mysteries. Re-point the canonical mystery
  /// nodes at today's set; the node structure is identical for every
  /// set, so a saved session cursor stays valid. A node whose prayer id
  /// is not one of the canonical mystery ids was customized by the
  /// user and is left exactly as it is.
  Future<void> _refreshDynamicSeedRosary(
    sqflite.Database db,
    List<InstrumentTemplate> instruments,
  ) async {
    InstrumentTemplate? fresh;
    for (final template in instruments) {
      if (template.id == kRosaryInstrumentId) fresh = template;
    }
    if (fresh == null) return;
    final freshMysteries = <int, BeadNode>{
      for (final node in fresh.nodes)
        if (node.nodeType == BeadNodeType.meditationHeader) node.index: node,
    };
    if (freshMysteries.isEmpty) return;
    final canonicalMysteryIds = <String>{
      for (final set in RosaryMysterySet.values)
        for (var decade = 1; decade <= 5; decade++) 'mystery_${set.id}_$decade',
    };
    final rows = await db.query(
      SqliteSchema.tableBeadNodes,
      columns: const <String>['node_index', 'prayer_content_id'],
      where: 'instrument_id = ?',
      whereArgs: <Object?>[kRosaryInstrumentId],
    );
    final batch = db.batch();
    var writes = 0;
    for (final row in rows) {
      final index = (row['node_index'] as num?)?.toInt();
      final target = index == null ? null : freshMysteries[index];
      if (target == null) continue;
      final storedPrayer = row['prayer_content_id']?.toString() ?? '';
      if (storedPrayer == target.prayerContentId) continue;
      if (!canonicalMysteryIds.contains(storedPrayer)) continue;
      final values = SqliteRowMapping.nodeToRow(kRosaryInstrumentId, target);
      batch.update(
        SqliteSchema.tableBeadNodes,
        <String, Object?>{
          'prayer_content_id': values['prayer_content_id'],
          'section_title_es': values['section_title_es'],
          'section_title_en': values['section_title_en'],
          'section_title_i18n': values['section_title_i18n'],
        },
        where: 'instrument_id = ? AND node_index = ?',
        whereArgs: <Object?>[kRosaryInstrumentId, index],
      );
      writes++;
    }
    if (writes > 0) {
      await batch.commit(noResult: true);
    }
  }

  /// Seed rows are app-owned, but their texts become user data once
  /// installed: a backup import can carry the user's own edits to a seed
  /// text, and overwriting the i18n maps on the next boot would silently
  /// revert them. The refresh therefore only FILLS languages the stored
  /// map does not carry yet — that is how a newly shipped language
  /// reaches existing installs — and never replaces a stored rendering.
  /// Changed rows are written in a single batch; a boot with nothing
  /// new writes nothing (the previous implementation issued an UPDATE
  /// per row per boot, over a thousand statements).
  Future<void> _refreshSeedI18n(
    sqflite.Database db,
    List<PrayerContent> contents,
    List<InstrumentTemplate> instruments,
  ) async {
    final batch = db.batch();
    var writes = 0;

    final contentRows = await db.query(SqliteSchema.tablePrayerContents);
    final contentById = <String, Map<String, Object?>>{
      for (final row in contentRows) row['id']?.toString() ?? '': row,
    };
    for (final content in contents) {
      final row = contentById[content.id];
      if (row == null) continue;
      final update = <String, Object?>{};
      final title = SqliteRowMapping.filledI18nJson(
        row['title_i18n'],
        content.title,
      );
      if (title != null) update['title_i18n'] = title;
      final translation = SqliteRowMapping.filledI18nJson(
        row['translation_i18n'],
        content.translation,
      );
      if (translation != null) update['translation_i18n'] = translation;
      final note = SqliteRowMapping.filledI18nJson(
        row['meditation_note_i18n'],
        content.meditationNote,
      );
      if (note != null) update['meditation_note_i18n'] = note;
      if (update.isNotEmpty) {
        writes++;
        batch.update(
          SqliteSchema.tablePrayerContents,
          update,
          where: 'id = ?',
          whereArgs: <Object?>[content.id],
        );
      }
    }

    final instrumentRows = await db.query(SqliteSchema.tableInstruments);
    final instrumentById = <String, Map<String, Object?>>{
      for (final row in instrumentRows) row['id']?.toString() ?? '': row,
    };
    for (final template in instruments) {
      final row = instrumentById[template.id];
      if (row == null) continue;
      final update = <String, Object?>{};
      final name = SqliteRowMapping.filledI18nJson(
        row['name_i18n'],
        template.name,
      );
      if (name != null) update['name_i18n'] = name;
      final description = SqliteRowMapping.filledI18nJson(
        row['description_i18n'],
        template.description,
      );
      if (description != null) update['description_i18n'] = description;
      if (update.isNotEmpty) {
        writes++;
        batch.update(
          SqliteSchema.tableInstruments,
          update,
          where: 'id = ?',
          whereArgs: <Object?>[template.id],
        );
      }
    }

    final nodeRows = await db.query(
      SqliteSchema.tableBeadNodes,
      columns: const <String>[
        'instrument_id',
        'node_index',
        'section_title_i18n',
      ],
    );
    final nodeByKey = <String, Map<String, Object?>>{
      for (final row in nodeRows)
        '${row['instrument_id']}|${row['node_index']}': row,
    };
    for (final template in instruments) {
      for (final node in template.nodes) {
        final sectionTitle = node.sectionTitle;
        if (sectionTitle == null) continue;
        final row = nodeByKey['${template.id}|${node.index}'];
        if (row == null) continue;
        final filled = SqliteRowMapping.filledI18nJson(
          row['section_title_i18n'],
          sectionTitle,
        );
        if (filled == null) continue;
        writes++;
        batch.update(
          SqliteSchema.tableBeadNodes,
          <String, Object?>{'section_title_i18n': filled},
          where: 'instrument_id = ? AND node_index = ?',
          whereArgs: <Object?>[template.id, node.index],
        );
      }
    }

    if (writes > 0) {
      await batch.commit(noResult: true);
    }
  }
}
