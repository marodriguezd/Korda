/// A single prayer / mantra / reflection text shown to the practitioner.
///
/// Part of the frozen Phase 0 contract layer.
library;

import 'tradition_profile.dart';

/// The script a text's `originalScript` is written in. Drives font selection
/// in the presentation layer (Devanagari, Arabic, Greek, Latin…).
enum ScriptSystem {
  none,
  devanagari,
  arabic,
  latin,
  greek,
  hebrew,
  tibetan;

  static const ScriptSystem fallback = ScriptSystem.none;

  static ScriptSystem fromId(Object? id) {
    if (id is ScriptSystem) return id;
    final raw = id?.toString();
    if (raw == null || raw.isEmpty) return fallback;
    for (final value in values) {
      if (value.name == raw) return value;
    }
    return fallback;
  }

  String get id => name;

  /// True when the script needs a right-to-left text direction.
  bool get isRightToLeft => this == ScriptSystem.arabic || this == ScriptSystem.hebrew;
}

/// One recitable unit of content, referenced by `BeadNode.prayerContentId`.
class PrayerContent {
  const PrayerContent({
    required this.id,
    required this.title,
    this.originalScript = '',
    this.transliteration = '',
    this.translation = const LocalizedText.empty(),
    this.meditationNote = const LocalizedText.empty(),
    this.originalScriptLanguage = ScriptSystem.none,
  });

  /// Stable identifier, e.g. `gayatri_mantra`, `ave_maria`, `subhan_allah`.
  final String id;

  final LocalizedText title;

  /// Devanagari / Arabic / Latin / Greek source text. Empty when not available.
  final String originalScript;

  /// IAST or plain romanization of [originalScript].
  final String transliteration;

  /// Spanish + English meaning of the prayer.
  final LocalizedText translation;

  /// Bhava commentary, Rosary mystery contemplation or Stoic commentary.
  final LocalizedText meditationNote;

  /// Which script [originalScript] uses.
  final ScriptSystem originalScriptLanguage;

  bool get hasOriginalScript => originalScript.trim().isNotEmpty;
  bool get hasTransliteration => transliteration.trim().isNotEmpty;
  bool get hasTranslation => translation.isNotEmpty;
  bool get hasMeditationNote => meditationNote.isNotEmpty;

  PrayerContent copyWith({
    String? id,
    LocalizedText? title,
    String? originalScript,
    String? transliteration,
    LocalizedText? translation,
    LocalizedText? meditationNote,
    ScriptSystem? originalScriptLanguage,
  }) {
    return PrayerContent(
      id: id ?? this.id,
      title: title ?? this.title,
      originalScript: originalScript ?? this.originalScript,
      transliteration: transliteration ?? this.transliteration,
      translation: translation ?? this.translation,
      meditationNote: meditationNote ?? this.meditationNote,
      originalScriptLanguage: originalScriptLanguage ?? this.originalScriptLanguage,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
        'id': id,
        'title': title.toMap(),
        'originalScript': originalScript,
        'transliteration': transliteration,
        'translation': translation.toMap(),
        'meditationNote': meditationNote.toMap(),
        'originalScriptLanguage': originalScriptLanguage.id,
      };

  factory PrayerContent.fromMap(Map<dynamic, dynamic> map) => PrayerContent(
        id: map['id']?.toString() ?? '',
        title: LocalizedText.fromMap(map['title'] as Map<dynamic, dynamic>?),
        originalScript: map['originalScript']?.toString() ?? '',
        transliteration: map['transliteration']?.toString() ?? '',
        translation:
            LocalizedText.fromMap(map['translation'] as Map<dynamic, dynamic>?),
        meditationNote:
            LocalizedText.fromMap(map['meditationNote'] as Map<dynamic, dynamic>?),
        originalScriptLanguage:
            ScriptSystem.fromId(map['originalScriptLanguage']),
      );

  Map<String, dynamic> toJson() => toMap();

  factory PrayerContent.fromJson(Map<dynamic, dynamic> json) =>
      PrayerContent.fromMap(json);

  @override
  String toString() => 'PrayerContent($id, ${title.en})';
}
