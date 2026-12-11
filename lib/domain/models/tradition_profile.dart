/// Tradition, material, topology and localization primitives for Korda.
///
/// This file is part of the frozen Phase 0 contract layer: every other layer
/// (data, theme, canvas, sensory, presentation) depends on these types and
/// must not redefine them.
library;

/// The five contemplative traditions supported by Korda.
///
/// The enum name is the stable persistence id (`tradition` column / JSON key).
enum TraditionType {
  hinduBuddhist,
  christian,
  islamic,
  secularStoic,
  jewish;

  static const TraditionType fallback = TraditionType.hinduBuddhist;

  /// Parses a persisted id, falling back to [fallback] for unknown values.
  static TraditionType fromId(Object? id) {
    if (id is TraditionType) return id;
    final raw = id?.toString();
    if (raw == null || raw.isEmpty) return fallback;
    for (final value in values) {
      if (value.name == raw) return value;
    }
    // Tolerate legacy / human readable spellings.
    switch (raw.toLowerCase()) {
      case 'hindu':
      case 'buddhist':
      case 'hindu_buddhist':
      case 'hindubuddhist':
        return TraditionType.hinduBuddhist;
      case 'christianity':
      case 'catholic':
        return TraditionType.christian;
      case 'islam':
      case 'muslim':
        return TraditionType.islamic;
      case 'secular':
      case 'stoic':
      case 'secular_stoic':
      case 'secularstoic':
        return TraditionType.secularStoic;
      case 'judaic':
      case 'judaism':
      case 'jewish_tradition':
        return TraditionType.jewish;
      default:
        return fallback;
    }
  }

  String get id => name;
}

/// Physical bead materials rendered procedurally by `lib/canvas/`.
enum BeadMaterial {
  rudraksha,
  sandalwood,
  oliveWood,
  motherOfPearl,
  amberCrystal,
  matteBasalt,
  lapisLazuli,

  /// Braided white wool with a *Tekhelet* blue cord — tzitzit windings.
  tzitzitWool,

  /// Warm matte limestone — Jerusalem stone / Psalms of Ascents.
  jerusalemStone;

  static const BeadMaterial fallback = BeadMaterial.rudraksha;

  static BeadMaterial fromId(Object? id) {
    if (id is BeadMaterial) return id;
    final raw = id?.toString();
    if (raw == null || raw.isEmpty) return fallback;
    for (final value in values) {
      if (value.name == raw) return value;
    }
    return fallback;
  }

  String get id => name;
}

/// Macroscopic geometry of an instrument.
enum InstrumentTopology {
  /// A closed cord of nodes circled around a single head/Guru terminal.
  ///
  /// Hindu/Buddhist japa mala, Islamic tasbih, Stoic focus rope.
  circularLoop,

  /// A pendant tail (cross + introductory beads) flowing into an upper loop.
  ///
  /// Catholic rosary and chotki.
  branchedRosary;

  static const InstrumentTopology fallback = InstrumentTopology.circularLoop;

  static InstrumentTopology fromId(Object? id) {
    if (id is InstrumentTopology) return id;
    final raw = id?.toString();
    if (raw == null || raw.isEmpty) return fallback;
    for (final value in values) {
      if (value.name == raw) return value;
    }
    return fallback;
  }

  String get id => name;
}

/// Supported UI languages. `es` is the primary authoring language, `en` the
/// mandatory secondary. Never add a language without a full `LocalizedText`
/// pair for every seed entry.
class LanguageCode {
  LanguageCode._();

  static const String spanish = 'es';
  static const String english = 'en';
  static const List<String> supported = <String>[spanish, english];
  static const String fallback = english;

  /// Normalizes an arbitrary locale tag (`es_MX`, `EN-us`) to a supported code.
  static String normalize(String? raw) {
    if (raw == null || raw.isEmpty) return fallback;
    final lower = raw.toLowerCase();
    for (final code in supported) {
      if (lower == code ||
          lower.startsWith('${code}_') ||
          lower.startsWith('$code-')) {
        return code;
      }
    }
    return fallback;
  }
}

/// A string that always carries both the Spanish and English rendering.
///
/// Handwritten (no codegen) and const-constructible so the seed catalog stays
/// a compile-time constant.
class LocalizedText {
  factory LocalizedText.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return const LocalizedText.empty();
    return LocalizedText(
      es: (map['es'] ?? map[LanguageCode.spanish] ?? '').toString(),
      en: (map['en'] ?? map[LanguageCode.english] ?? '').toString(),
    );
  }

  factory LocalizedText.fromJson(Map<dynamic, dynamic>? json) =>
      LocalizedText.fromMap(json);
  const LocalizedText({required this.es, required this.en});

  /// Both languages identical — useful for proper nouns, mantras and Latin.
  const LocalizedText.same(String value) : es = value, en = value;

  const LocalizedText.empty() : es = '', en = '';

  final String es;
  final String en;

  /// Resolves the text for [languageCode] (`es` / `en`, or a raw locale).
  String resolve(String languageCode) =>
      LanguageCode.normalize(languageCode) == LanguageCode.spanish ? es : en;

  bool get isEmpty => es.isEmpty && en.isEmpty;
  bool get isNotEmpty => !isEmpty;

  LocalizedText copyWith({String? es, String? en}) =>
      LocalizedText(es: es ?? this.es, en: en ?? this.en);

  Map<String, dynamic> toMap() => <String, dynamic>{'es': es, 'en': en};

  Map<String, dynamic> toJson() => toMap();

  @override
  String toString() => 'LocalizedText(es: $es, en: $en)';

  @override
  bool operator ==(Object other) =>
      other is LocalizedText && other.es == es && other.en == en;

  @override
  int get hashCode => Object.hash(es, en);
}

/// Describes one tradition: how it is named, what it counts and how it looks.
class TraditionProfile {
  factory TraditionProfile.fromMap(Map<dynamic, dynamic> map) =>
      TraditionProfile(
        tradition: TraditionType.fromId(map['tradition']),
        name: LocalizedText.fromMap(map['name'] as Map<dynamic, dynamic>?),
        defaultMaterial: BeadMaterial.fromId(map['defaultMaterial']),
        supportsReverseOnLoop: map['supportsReverseOnLoop'] == true,
      );

  factory TraditionProfile.fromJson(Map<dynamic, dynamic> json) =>
      TraditionProfile.fromMap(json);
  const TraditionProfile({
    required this.tradition,
    required this.name,
    required this.defaultMaterial,
    this.supportsReverseOnLoop = false,
  });

  final TraditionType tradition;
  final LocalizedText name;
  final BeadMaterial defaultMaterial;

  /// True when the tradition's canonical practice turns the cord around at the
  /// head bead instead of crossing it (japa mala).
  final bool supportsReverseOnLoop;

  Map<String, dynamic> toMap() => <String, dynamic>{
    'tradition': tradition.id,
    'name': name.toMap(),
    'defaultMaterial': defaultMaterial.id,
    'supportsReverseOnLoop': supportsReverseOnLoop,
  };

  Map<String, dynamic> toJson() => toMap();
}
