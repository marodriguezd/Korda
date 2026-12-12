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

/// Supported UI languages. `es` is the primary authoring language.
///
/// The house language set is CLOSED — exactly these six: es, en, de, fr,
/// it and zh (Simplified Chinese). Languages land one at a time, each with
/// a complete set of strings; [supported] lists only the ones that have
/// actually shipped, and a language joins it only when every seed entry
/// and UI string carries it.
class LanguageCode {
  LanguageCode._();

  static const String spanish = 'es';
  static const String english = 'en';
  static const String german = 'de';
  static const String french = 'fr';
  static const String italian = 'it';

  /// Simplified Chinese.
  static const String chinese = 'zh';

  /// The closed target set, in switcher order.
  static const List<String> targetSet = <String>[
    spanish,
    english,
    german,
    french,
    italian,
    chinese,
  ];

  /// Languages with complete strings today, in switcher order.
  static const List<String> supported = <String>[
    spanish,
    english,
    german,
    french,
    italian,
    chinese,
  ];
  static const String fallback = english;

  /// Normalizes an arbitrary locale tag (`es_MX`, `EN-us`, `zh-Hans-CN`)
  /// to a supported code.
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

/// A string carried as a map of language code → rendering.
///
/// Handwritten (no codegen) and const-constructible so the seed catalog
/// stays a compile-time constant. Old backups that only carry `es`/`en`
/// keep loading: [resolve] falls back to English, then Spanish, then any
/// available rendering.
class LocalizedText {
  factory LocalizedText.fromMap(Map<dynamic, dynamic>? map) {
    if (map == null) return const LocalizedText.empty();
    return LocalizedText(<String, String>{
      for (final code in LanguageCode.targetSet)
        if (map[code] != null) code: map[code].toString(),
    });
  }

  factory LocalizedText.fromJson(Map<dynamic, dynamic>? json) =>
      LocalizedText.fromMap(json);
  const LocalizedText(this.values) : _shared = null;

  /// Every language identical — useful for proper nouns, mantras and Latin.
  ///
  /// A const constructor cannot build a map out of its parameter, so the
  /// shared rendering lives in [_shared] and is expanded by [toMap].
  const LocalizedText.same(String value)
    : values = const <String, String>{},
      _shared = value;

  const LocalizedText.empty() : values = const <String, String>{}, _shared = '';

  /// Language code → rendering. Missing codes resolve through the
  /// fallback chain in [resolve].
  final Map<String, String> values;

  /// The single rendering shared by every language ([LocalizedText.same]),
  /// or null when [values] carries the per-language renderings.
  final String? _shared;

  String operator [](String languageCode) =>
      _shared ?? values[LanguageCode.normalize(languageCode)] ?? '';

  String get es => this[LanguageCode.spanish];
  String get en => this[LanguageCode.english];
  String get de => this[LanguageCode.german];
  String get fr => this[LanguageCode.french];
  String get it => this[LanguageCode.italian];
  String get zh => this[LanguageCode.chinese];

  /// The per-language renderings with any shared value expanded.
  Map<String, String> get _effective {
    final shared = _shared;
    if (shared == null) return values;
    if (shared.isEmpty) return const <String, String>{};
    return <String, String>{
      for (final code in LanguageCode.targetSet) code: shared,
    };
  }

  /// Resolves the text for [languageCode] (a code or a raw locale):
  /// exact language first, then English, then Spanish, then any
  /// non-empty rendering.
  String resolve(String languageCode) {
    final exact = this[languageCode];
    if (exact.isNotEmpty) return exact;
    if (en.isNotEmpty) return en;
    if (es.isNotEmpty) return es;
    for (final value in _effective.values) {
      if (value.isNotEmpty) return value;
    }
    return '';
  }

  bool get isEmpty => _effective.values.every((value) => value.isEmpty);
  bool get isNotEmpty => !isEmpty;

  LocalizedText copyWith({
    String? es,
    String? en,
    String? de,
    String? fr,
    String? it,
    String? zh,
  }) => LocalizedText(<String, String>{
    ..._effective,
    LanguageCode.spanish: ?es,
    LanguageCode.english: ?en,
    LanguageCode.german: ?de,
    LanguageCode.french: ?fr,
    LanguageCode.italian: ?it,
    LanguageCode.chinese: ?zh,
  });

  /// Returns a copy with [languageCode]'s rendering replaced.
  LocalizedText withValue(String languageCode, String value) =>
      LocalizedText(<String, String>{
        ..._effective,
        LanguageCode.normalize(languageCode): value,
      });

  Map<String, dynamic> toMap() => <String, dynamic>{..._effective};

  Map<String, dynamic> toJson() => toMap();

  @override
  String toString() => 'LocalizedText($_effective)';

  @override
  bool operator ==(Object other) {
    if (other is! LocalizedText) return false;
    final mine = _effective;
    final theirs = other._effective;
    if (theirs.length != mine.length) return false;
    for (final entry in mine.entries) {
      if (theirs[entry.key] != entry.value) return false;
    }
    return true;
  }

  @override
  int get hashCode => Object.hashAll(
    LanguageCode.targetSet.map((code) => _effective[code] ?? ''),
  );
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
