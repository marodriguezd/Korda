/// Row ↔ model mapping for the SQLite store: the one place that knows
/// how the frozen `lib/domain/` models are flattened into table rows and
/// read back, including the v2 localized-text columns.
///
/// Every i18n read goes through [SqliteRowMapping.decodeI18nJson], the
/// single decode path; the helpers built on it differ only in what a
/// missing or undecodable cell means (legacy es/en fallback, a nullable
/// field, or an empty fill base for the seed refresh).
library;

import 'dart:convert';

import 'package:korda/domain/models/bead_node.dart';
import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/practice_goal.dart';
import 'package:korda/domain/models/prayer_text.dart';
import 'package:korda/domain/models/session_state.dart';
import 'package:korda/domain/models/tradition_profile.dart';

final class SqliteRowMapping {
  const SqliteRowMapping._();

  // --- Writing ---------------------------------------------------------------

  static Map<String, Object?> instrumentToRow(InstrumentTemplate t) =>
      <String, Object?>{
        'id': t.id,
        'name_es': t.name.es,
        'name_en': t.name.en,
        'name_i18n': jsonEncode(t.name.toMap()),
        'description_es': t.description.es,
        'description_en': t.description.en,
        'description_i18n': jsonEncode(t.description.toMap()),
        'tradition': t.tradition.id,
        'material': t.material.id,
        'topology': t.topology.id,
        'reverse_on_loop': t.reverseOnLoop ? 1 : 0,
        'is_custom': t.isCustom ? 1 : 0,
        'updated_at': DateTime.now().toIso8601String(),
      };

  static Map<String, Object?> nodeToRow(String instrumentId, BeadNode node) =>
      <String, Object?>{
        'instrument_id': instrumentId,
        'node_index': node.index,
        'node_id': node.id,
        'node_type': node.nodeType.id,
        'prayer_content_id': node.prayerContentId,
        'section_title_es': node.sectionTitle?.es,
        'section_title_en': node.sectionTitle?.en,
        'section_title_i18n': node.sectionTitle == null
            ? null
            : jsonEncode(node.sectionTitle!.toMap()),
        'bead_number_in_subsection': node.beadNumberInSubSection,
        'visual_radius_scale': node.visualRadiusScale,
        'sub_section_index': node.subSectionIndex,
      };

  static Map<String, Object?> prayerToRow(PrayerContent c) => <String, Object?>{
    'id': c.id,
    'title_es': c.title.es,
    'title_en': c.title.en,
    'title_i18n': jsonEncode(c.title.toMap()),
    'original_script': c.originalScript,
    'transliteration': c.transliteration,
    'translation_es': c.translation.es,
    'translation_en': c.translation.en,
    'translation_i18n': jsonEncode(c.translation.toMap()),
    'meditation_note_es': c.meditationNote.es,
    'meditation_note_en': c.meditationNote.en,
    'meditation_note_i18n': jsonEncode(c.meditationNote.toMap()),
    'script_system': c.originalScriptLanguage.id,
  };

  static Map<String, Object?> goalToRow(PracticeGoal goal) => <String, Object?>{
    'id': goal.id,
    'title_es': goal.title.es,
    'title_en': goal.title.en,
    'title_i18n': jsonEncode(goal.title.toMap()),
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
    'note_i18n': jsonEncode(goal.note.toMap()),
  };

  static Map<String, Object?> logToRow(CompletionLog log) => <String, Object?>{
    'id': log.id,
    'instrument_id': log.instrumentId,
    'goal_id': log.goalId,
    'beads_counted': log.beadsCounted,
    'rounds_completed': log.roundsCompleted,
    'started_at': log.startedAt.toIso8601String(),
    'ended_at': log.endedAt.toIso8601String(),
  };

  // --- Reading ---------------------------------------------------------------

  static InstrumentTemplate instrumentFromRow(
    Map<String, Object?> row,
    List<Map<String, Object?>> nodeRows,
  ) {
    return InstrumentTemplate.fromMap(<String, dynamic>{
      'id': strValue(row['id']),
      'name': localizedFromRow(row, 'name'),
      'description': localizedFromRow(row, 'description'),
      'tradition': strValue(row['tradition']),
      'material': strValue(row['material']),
      'topology': strValue(row['topology']),
      'reverseOnLoop': intValue(row['reverse_on_loop']) == 1,
      'isCustom': intValue(row['is_custom']) == 1,
      'nodes': <Map<String, dynamic>>[
        for (final node in nodeRows)
          <String, dynamic>{
            'index': intValue(node['node_index']),
            'id': strValue(node['node_id']),
            'nodeType': strValue(node['node_type']),
            'prayerContentId': strValue(node['prayer_content_id']),
            'sectionTitle': sectionTitleFromRow(node),
            'beadNumberInSubSection': intValue(
              node['bead_number_in_subsection'],
            ),
            'visualRadiusScale': doubleValue(
              node['visual_radius_scale'],
              fallback: 1.0,
            ),
            'subSectionIndex': intValue(node['sub_section_index']),
          },
      ],
    });
  }

  static PrayerContent prayerFromRow(Map<String, Object?> row) => PrayerContent(
    id: strValue(row['id']),
    title: LocalizedText.fromMap(localizedFromRow(row, 'title')),
    originalScript: strValue(row['original_script']),
    transliteration: strValue(row['transliteration']),
    translation: LocalizedText.fromMap(localizedFromRow(row, 'translation')),
    meditationNote: LocalizedText.fromMap(
      localizedFromRow(row, 'meditation_note'),
    ),
    originalScriptLanguage: ScriptSystem.fromId(row['script_system']),
  );

  static PracticeGoal goalFromRow(Map<String, Object?> row) => PracticeGoal(
    id: strValue(row['id']),
    title: LocalizedText.fromMap(localizedFromRow(row, 'title')),
    tradition: TraditionType.fromId(row['tradition']),
    instrumentId: strValue(row['instrument_id']),
    targetTotalBeads: intValue(row['target_total_beads']),
    accumulatedBeads: intValue(row['accumulated_beads']),
    targetDays: intValue(row['target_days']),
    completedDays: intValue(row['completed_days']),
    lastCompletedDate: dateValue(row['last_completed_date']),
    createdAt: dateValue(row['created_at']) ?? DateTime.now(),
    note: LocalizedText.fromMap(localizedFromRow(row, 'note')),
  );

  static CompletionLog logFromRow(Map<String, Object?> row) {
    final startedAt = dateValue(row['started_at']) ?? DateTime.now();
    return CompletionLog(
      id: strValue(row['id']),
      instrumentId: strValue(row['instrument_id']),
      goalId: row['goal_id'] == null ? null : strValue(row['goal_id']),
      beadsCounted: intValue(row['beads_counted']),
      roundsCompleted: intValue(row['rounds_completed']),
      startedAt: startedAt,
      endedAt: dateValue(row['ended_at']) ?? startedAt,
    );
  }

  // --- Localized text --------------------------------------------------------

  /// The one i18n decode path: a stored `<field>_i18n` cell becomes its
  /// JSON map, or `null` when the cell is absent, not a string, empty, the
  /// empty object, corrupt, or decodes to anything but a non-empty JSON
  /// object. Callers decide what `null` means for their field.
  static Map<String, dynamic>? decodeI18nJson(Object? raw) {
    if (raw is String && raw.isNotEmpty && raw != '{}') {
      try {
        final decoded = jsonDecode(raw);
        if (decoded is Map && decoded.isNotEmpty) {
          return Map<String, dynamic>.from(decoded);
        }
      } on Object {
        // Corrupt JSON: callers fall back.
      }
    }
    return null;
  }

  /// Reads a localized field preferring its `<field>_i18n` JSON map;
  /// rows written before schema v2 fall back to the legacy es/en pair.
  static Map<String, dynamic> localizedFromRow(
    Map<String, Object?> row,
    String field,
  ) {
    return decodeI18nJson(row['${field}_i18n']) ??
        <String, dynamic>{
          'es': strValue(row['${field}_es']),
          'en': strValue(row['${field}_en']),
        };
  }

  /// The bead-node section title: like [localizedFromRow], but the field
  /// is nullable — a node with neither a stored i18n map nor a legacy
  /// es/en pair has no section title at all.
  static Map<String, dynamic>? sectionTitleFromRow(Map<String, Object?> row) {
    return decodeI18nJson(row['section_title_i18n']) ??
        nullableLocalizedFromLegacy(
          row['section_title_es'],
          row['section_title_en'],
        );
  }

  static Map<String, dynamic>? nullableLocalizedFromLegacy(
    Object? es,
    Object? en,
  ) {
    if (es == null && en == null) return null;
    return <String, dynamic>{'es': strValue(es), 'en': strValue(en)};
  }

  /// Returns the stored i18n JSON with any language [bundled] carries
  /// that the stored map lacks (or holds empty) filled in, or `null`
  /// when nothing is missing. Stored renderings are never replaced.
  static String? filledI18nJson(Object? storedRaw, LocalizedText bundled) {
    final stored = decodeI18nJson(storedRaw) ?? <String, dynamic>{};
    var changed = false;
    for (final entry in bundled.toMap().entries) {
      final current = stored[entry.key]?.toString() ?? '';
      if (current.isEmpty && entry.value.toString().isNotEmpty) {
        stored[entry.key] = entry.value;
        changed = true;
      }
    }
    return changed ? jsonEncode(stored) : null;
  }

  // --- Scalar coercion -------------------------------------------------------

  static String strValue(Object? value) => value?.toString() ?? '';

  static int intValue(Object? value) {
    if (value is int) return value;
    if (value is num) return value.toInt();
    return int.tryParse(value?.toString() ?? '') ?? 0;
  }

  static double doubleValue(Object? value, {double fallback = 0}) {
    if (value is double) return value;
    if (value is num) return value.toDouble();
    return double.tryParse(value?.toString() ?? '') ?? fallback;
  }

  /// Coerces a stored date cell to a [DateTime], or `null`.
  ///
  /// Deliberately not `parseModelDate` (`lib/domain/models/model_date.dart`):
  /// that helper reads an `int` as epoch milliseconds, while this one
  /// parses the value's string form. Date columns are written as ISO-8601
  /// text, so the int branch can never fire on a real row — but the two
  /// helpers are not interchangeable, and the divergence is kept explicit
  /// here instead of silently changing either side.
  static DateTime? dateValue(Object? value) {
    if (value == null) return null;
    if (value is DateTime) return value;
    return DateTime.tryParse(value.toString());
  }
}
