/// The pre-installed Korda catalog, in the six shipped languages.
///
/// Everything here is handwritten Dart — no codegen, no external assets, no
/// network. The catalog is the product's soul: real Devanagari, Arabic, IAST,
/// Latin and Classical Greek sources with accurate renderings in every
/// shipped language, plus a contemplative note for every entry.
///
/// Cross-checked invariants (asserted by `test/seed_catalog_test.dart`):
/// * every `InstrumentTemplate.nodes[i].index == i`
/// * every `BeadNode.prayerContentId` exists in `buildDefaultPrayerContents()`
/// * every `LocalizedText` carries a non-empty string in every shipped
///   language
library;

import 'package:korda/domain/models/bead_node.dart';
import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/prayer_text.dart';
import 'package:korda/domain/models/tradition_profile.dart';

// -----------------------------------------------------------------------------
// Rosary mysteries
// -----------------------------------------------------------------------------

/// The four sets of mysteries of the Catholic Rosary.
enum RosaryMysterySet { joyful, sorrowful, glorious, luminous }

extension RosaryMysterySetX on RosaryMysterySet {
  String get id => name;

  /// Spanish display name, e.g. `Gozosos`.
  LocalizedText get label {
    switch (this) {
      case RosaryMysterySet.joyful:
        return const LocalizedText({
          'es': 'Gozosos',
          'en': 'Joyful',
          'de': 'Freudenreiche',
          'fr': 'Joyeux',
          'it': 'Gaudiosi',
          'zh': '欢喜',
        });
      case RosaryMysterySet.sorrowful:
        return const LocalizedText({
          'es': 'Dolorosos',
          'en': 'Sorrowful',
          'de': 'Schmerzhafte',
          'fr': 'Douloureux',
          'it': 'Dolorosi',
          'zh': '痛苦',
        });
      case RosaryMysterySet.glorious:
        return const LocalizedText({
          'es': 'Gloriosos',
          'en': 'Glorious',
          'de': 'Glorreiche',
          'fr': 'Glorieux',
          'it': 'Gloriosi',
          'zh': '荣耀',
        });
      case RosaryMysterySet.luminous:
        return const LocalizedText({
          'es': 'Luminosos',
          'en': 'Luminous',
          'de': 'Lichtreiche',
          'fr': 'Lumineux',
          'it': 'Luminosi',
          'zh': '光明',
        });
    }
  }

  /// The traditional Latin name of the set.
  LocalizedText get latinLabel {
    switch (this) {
      case RosaryMysterySet.joyful:
        return const LocalizedText.same('Mysteria Gaudiosa');
      case RosaryMysterySet.sorrowful:
        return const LocalizedText.same('Mysteria Dolorosa');
      case RosaryMysterySet.glorious:
        return const LocalizedText.same('Mysteria Gloriosa');
      case RosaryMysterySet.luminous:
        return const LocalizedText.same('Mysteria Luminosa');
    }
  }

  static RosaryMysterySet fromId(Object? id) {
    final raw = id?.toString();
    if (raw == null || raw.isEmpty) return RosaryMysterySet.joyful;
    for (final value in RosaryMysterySet.values) {
      if (value.name == raw) return value;
    }
    return RosaryMysterySet.joyful;
  }
}

/// Weekday → mystery set, following the post-2002 universal calendar:
/// Monday & Saturday joyful, Tuesday & Friday sorrowful,
/// Wednesday & Sunday glorious, Thursday luminous.
///
/// [weekday] uses [DateTime] numbering (monday = 1 … sunday = 7).
RosaryMysterySet mysterySetForWeekday(int weekday) {
  switch (weekday) {
    case DateTime.monday:
    case DateTime.saturday:
      return RosaryMysterySet.joyful;
    case DateTime.tuesday:
    case DateTime.friday:
      return RosaryMysterySet.sorrowful;
    case DateTime.wednesday:
    case DateTime.sunday:
      return RosaryMysterySet.glorious;
    case DateTime.thursday:
      return RosaryMysterySet.luminous;
    default:
      return RosaryMysterySet.joyful;
  }
}

/// Stable ids of every shipped instrument, in catalog display order.
const List<String> kSeedInstrumentIds = <String>[
  'mala_gayatri_108',
  'mala_om_mani_108',
  'rosary_catholic',
  'chotki_jesus_prayer_100',
  'tasbih_99_fatimah',
  'tasbih_33_loop',
  'stoic_focus_rope_20',
  'jewish_middot_13',
  'jewish_shir_hamaalot_15',
];

// -----------------------------------------------------------------------------
// Public catalog API
// -----------------------------------------------------------------------------

Map<String, PrayerContent>? _prayerIndex;
Map<String, InstrumentTemplate>? _instrumentIndex;

/// Every seeded prayer / mantra / reflection, keyed by id.
List<PrayerContent> buildDefaultPrayerContents() => <PrayerContent>[
  ..._hinduBuddhistPrayers(),
  ..._christianPrayers(),
  ..._islamicPrayers(),
  ..._secularPrayers(),
  ..._jewishPrayers(),
];

/// Every seeded instrument, in [kSeedInstrumentIds] order.
List<InstrumentTemplate> buildDefaultInstrumentTemplates() =>
    <InstrumentTemplate>[
      _gayatriMala(),
      _maniMala(),
      buildDefaultRosary(),
      _chotki(),
      _tasbih99(),
      _tasbih33Loop(),
      _stoicRope(),
      _middot13(),
      _shirHaMaalot15(),
    ];

/// Looks up a seeded instrument by id, or `null`.
InstrumentTemplate? findSeedInstrument(String id) => _instrumentCache()[id];

/// Looks up a seeded prayer content by id, or `null`.
PrayerContent? findSeedPrayerContent(String id) => _prayerCache()[id];

Map<String, InstrumentTemplate> _instrumentCache() =>
    _instrumentIndex ??= <String, InstrumentTemplate>{
      for (final t in buildDefaultInstrumentTemplates()) t.id: t,
    };

Map<String, PrayerContent> _prayerCache() =>
    _prayerIndex ??= <String, PrayerContent>{
      for (final p in buildDefaultPrayerContents()) p.id: p,
    };

// -----------------------------------------------------------------------------
// Node helper
// -----------------------------------------------------------------------------

BeadNode _node({
  required int index,
  required String id,
  required BeadNodeType type,
  required String prayer,
  LocalizedText? sectionTitle,
  int beadNumber = 0,
  int subSection = 0,
}) => BeadNode(
  index: index,
  id: id,
  nodeType: type,
  prayerContentId: prayer,
  sectionTitle: sectionTitle,
  beadNumberInSubSection: beadNumber,
  visualRadiusScale: type.defaultRadiusScale,
  subSectionIndex: subSection,
);

String _pad3(int value) => value.toString().padLeft(3, '0');

// -----------------------------------------------------------------------------
// Instruments
// -----------------------------------------------------------------------------

/// Japa Mala 108 — Gayatri Mantra, with the Sumeru turnaround at bead 108.
InstrumentTemplate _gayatriMala() {
  final nodes = <BeadNode>[
    _node(
      index: 0,
      id: 'mala_gayatri_guru',
      type: BeadNodeType.headTerminal,
      prayer: 'guru_invocation_om',
      sectionTitle: const LocalizedText({
        'es': 'Gurú · Sumeru',
        'en': 'Guru · Sumeru',
        'de': 'Guru · Sumeru',
        'fr': 'Gourou · Sumeru',
        'it': 'Guru · Sumeru',
        'zh': 'Guru · Sumeru',
      }),
    ),
  ];
  for (var i = 1; i <= 108; i++) {
    nodes.add(
      _node(
        index: i,
        id: 'mala_gayatri_${_pad3(i)}',
        type: BeadNodeType.standardBead,
        prayer: 'gayatri_mantra',
        beadNumber: i,
      ),
    );
  }
  return InstrumentTemplate(
    id: 'mala_gayatri_108',
    name: const LocalizedText.same('Japa Mala 108 · Gayatri Mantra'),
    tradition: TraditionType.hinduBuddhist,
    material: BeadMaterial.rudraksha,
    topology: InstrumentTopology.circularLoop,
    reverseOnLoop: true,
    description: const LocalizedText({
      'es': '108 cuentas de rudraksha y el Gurú que nunca se cruza: al llegar a la cuenta 108 la sarta gira 180° y desanda el camino.',
      'en': '108 rudraksha beads and the Guru bead that is never crossed: at bead 108 the cord turns 180° and retraces its path.',
      'de': '108 Rudraksha-Perlen und die Guru-Perle, die niemals überschritten wird: Bei Perle 108 wendet sich die Schnur um 180° und geht den Weg zurück.',
      'fr': '108 perles de rudraksha et la perle du Gourou que l’on ne franchit jamais : à la perle 108, le cordon tourne de 180° et revient sur ses pas.',
      'it': '108 grani di rudraksha e il grano del Guru che non si attraversa mai: al grano 108 il cordone gira di 180° e ripercorre il suo cammino.',
      'zh': '108颗金刚菩提念珠,加上一颗永不跨越的上师珠:抵达第108颗时,珠绳旋转180°,沿原路返回。',
    }),
    nodes: nodes,
  );
}

/// Japa Mala 108 — Om Mani Padme Hum with a Medicine Buddha mid-section.
InstrumentTemplate _maniMala() {
  final nodes = <BeadNode>[
    _node(
      index: 0,
      id: 'mala_mani_guru',
      type: BeadNodeType.headTerminal,
      prayer: 'guru_invocation_om',
      sectionTitle: const LocalizedText({
        'es': 'Gurú · Sumeru',
        'en': 'Guru · Sumeru',
        'de': 'Guru · Sumeru',
        'fr': 'Gourou · Sumeru',
        'it': 'Guru · Sumeru',
        'zh': 'Guru · Sumeru',
      }),
    ),
  ];

  const dividerTitle = LocalizedText({
    'es': 'Bhava · Medicina del Buda',
    'en': 'Bhava · Medicine Buddha',
    'de': 'Bhava · Medizinbuddha',
    'fr': 'Bhava · Bouddha de la Médecine',
    'it': 'Bhava · Buddha della Medicina',
    'zh': 'Bhava · 药师佛',
  });

  for (var i = 1; i <= 53; i++) {
    nodes.add(
      _node(
        index: i,
        id: 'mala_mani_mani_${_pad3(i)}',
        type: BeadNodeType.standardBead,
        prayer: 'om_mani_padme_hum',
        beadNumber: i,
      ),
    );
  }

  nodes.add(
    _node(
      index: 54,
      id: 'mala_mani_divider_medicine',
      type: BeadNodeType.majorDivider,
      prayer: 'medicine_buddha_mantra',
      sectionTitle: dividerTitle,
      beadNumber: 54,
    ),
  );

  for (var i = 55; i <= 107; i++) {
    nodes.add(
      _node(
        index: i,
        id: 'mala_mani_mani_${_pad3(i)}',
        type: BeadNodeType.standardBead,
        prayer: 'om_mani_padme_hum',
        beadNumber: i - 54,
        subSection: 1,
      ),
    );
  }

  nodes.add(
    _node(
      index: 108,
      id: 'mala_mani_closing',
      type: BeadNodeType.closingNode,
      prayer: 'dedication_prayer',
      sectionTitle: const LocalizedText({
        'es': 'Dedicación',
        'en': 'Dedication',
        'de': 'Widmung',
        'fr': 'Dédicace',
        'it': 'Dedica',
        'zh': '回向',
      }),
      beadNumber: 54,
      subSection: 1,
    ),
  );

  return InstrumentTemplate(
    id: 'mala_om_mani_108',
    name: const LocalizedText({
      'es': 'Japa Mala 108 · Om Mani Padme Hum y Medicina',
      'en': 'Japa Mala 108 · Om Mani Padme Hum & Medicine Buddha',
      'de': 'Japa-Mala 108 · Om Mani Padme Hum und Medizinbuddha',
      'fr': 'Japa Mala 108 · Om Mani Padme Hum et Bouddha de la Médecine',
      'it': 'Japa Mala 108 · Om Mani Padme Hum e Buddha della Medicina',
      'zh': '诵念念珠 108 · Om Mani Padme Hum 与药师佛',
    }),
    tradition: TraditionType.hinduBuddhist,
    material: BeadMaterial.rudraksha,
    topology: InstrumentTopology.circularLoop,
    reverseOnLoop: true,
    description: const LocalizedText({
      'es': 'Compasión y sanación alternadas: 53 cuentas Mani, una cuenta divisora del Buda de la Medicina y 53 cuentas más antes de la dedicación.',
      'en': 'Compassion and healing interleaved: 53 Mani beads, a divider bead of the Medicine Buddha, then 53 more before the dedication.',
      'de': 'Mitgefühl und Heilung im Wechsel: 53 Mani-Perlen, eine Trennperle des Medizinbuddha, dann 53 weitere vor der Widmung.',
      'fr': 'Compassion et guérison entrelacées : 53 perles Mani, une perle séparatrice du Bouddha de la Médecine, puis 53 autres avant la dédicace.',
      'it': 'Compassione e guarigione intrecciate: 53 grani Mani, un grano divisore del Buddha della Medicina, poi altri 53 prima della dedica.',
      'zh': '慈悲与疗愈交织:53颗玛尼珠,一颗药师佛分隔珠,再53颗,最后以回向作结。',
    }),
    nodes: nodes,
  );
}

/// Santo Rosario — full branched topology for [mysterySet].
InstrumentTemplate buildRosary({required RosaryMysterySet mysterySet}) {
  final setLabel = mysterySet.label;
  final nodes = <BeadNode>[
    _node(
      index: 0,
      id: 'rosary_cross',
      type: BeadNodeType.headTerminal,
      prayer: 'sign_of_cross',
      sectionTitle: const LocalizedText({
        'es': 'Señal de la Cruz',
        'en': 'Sign of the Cross',
        'de': 'Kreuzzeichen',
        'fr': 'Signe de la Croix',
        'it': 'Segno della Croce',
        'zh': '十字圣号',
      }),
    ),
  ];

  void add(BeadNode node) => nodes.add(node);
  add(
    _node(
      index: 1,
      id: 'rosary_creed',
      type: BeadNodeType.standardBead,
      prayer: 'apostles_creed',
      sectionTitle: const LocalizedText({
        'es': 'Introducción',
        'en': 'Introduction',
        'de': 'Einleitung',
        'fr': 'Introduction',
        'it': 'Introduzione',
        'zh': '引言',
      }),
      beadNumber: 1,
    ),
  );
  add(
    _node(
      index: 2,
      id: 'rosary_intro_pater',
      type: BeadNodeType.majorDivider,
      prayer: 'pater_noster',
      sectionTitle: const LocalizedText({
        'es': 'Introducción',
        'en': 'Introduction',
        'de': 'Einleitung',
        'fr': 'Introduction',
        'it': 'Introduzione',
        'zh': '引言',
      }),
      beadNumber: 2,
    ),
  );
  for (var i = 1; i <= 3; i++) {
    add(
      _node(
        index: nodes.length,
        id: 'rosary_intro_ave_$i',
        type: BeadNodeType.standardBead,
        prayer: 'ave_maria',
        sectionTitle: const LocalizedText({
          'es': 'Introducción',
          'en': 'Introduction',
          'de': 'Einleitung',
          'fr': 'Introduction',
          'it': 'Introduzione',
          'zh': '引言',
        }),
        beadNumber: 2 + i,
      ),
    );
  }
  add(
    _node(
      index: nodes.length,
      id: 'rosary_intro_gloria',
      type: BeadNodeType.standardBead,
      prayer: 'gloria_patri',
      sectionTitle: const LocalizedText({
        'es': 'Introducción',
        'en': 'Introduction',
        'de': 'Einleitung',
        'fr': 'Introduction',
        'it': 'Introduzione',
        'zh': '引言',
      }),
      beadNumber: 6,
    ),
  );

  for (var decade = 1; decade <= 5; decade++) {
    final sectionTitle = LocalizedText({
      'es': 'Misterio $decade · ${setLabel.es}',
      'en': 'Mystery $decade · ${setLabel.en}',
      'de': 'Geheimnis $decade · ${setLabel.de}',
      'fr': 'Mystère $decade · ${setLabel.fr}',
      'it': 'Mistero $decade · ${setLabel.it}',
      'zh': '奥迹 $decade · ${setLabel.zh}',
    });
    add(
      _node(
        index: nodes.length,
        id: 'rosary_decade_${decade}_mystery',
        type: BeadNodeType.meditationHeader,
        prayer: 'mystery_${mysterySet.id}_$decade',
        sectionTitle: sectionTitle,
        subSection: decade,
      ),
    );
    add(
      _node(
        index: nodes.length,
        id: 'rosary_decade_${decade}_pater',
        type: BeadNodeType.majorDivider,
        prayer: 'pater_noster',
        sectionTitle: sectionTitle,
        beadNumber: 1,
        subSection: decade,
      ),
    );
    for (var hail = 1; hail <= 10; hail++) {
      add(
        _node(
          index: nodes.length,
          id: 'rosary_decade_${decade}_hail_${_pad3(hail)}',
          type: BeadNodeType.standardBead,
          prayer: 'ave_maria',
          sectionTitle: sectionTitle,
          beadNumber: hail,
          subSection: decade,
        ),
      );
    }
    add(
      _node(
        index: nodes.length,
        id: 'rosary_decade_${decade}_fatima',
        type: BeadNodeType.standardBead,
        prayer: 'fatima_prayer',
        sectionTitle: sectionTitle,
        beadNumber: 1,
        subSection: decade,
      ),
    );
  }

  add(
    _node(
      index: nodes.length,
      id: 'rosary_closing_salve',
      type: BeadNodeType.closingNode,
      prayer: 'salve_regina',
      sectionTitle: const LocalizedText({
        'es': 'Conclusión',
        'en': 'Conclusion',
        'de': 'Schluss',
        'fr': 'Conclusion',
        'it': 'Conclusione',
        'zh': '结尾',
      }),
    ),
  );

  return InstrumentTemplate(
    id: 'rosary_catholic',
    name: const LocalizedText({
      'es': 'Santo Rosario',
      'en': 'Holy Rosary',
      'de': 'Heiliger Rosenkranz',
      'fr': 'Saint Rosaire',
      'it': 'Santo Rosario',
      'zh': '玫瑰经',
    }),
    tradition: TraditionType.christian,
    material: BeadMaterial.oliveWood,
    topology: InstrumentTopology.branchedRosary,
    description: LocalizedText({
      'es':
          'Cruz, credo y cinco decenas de misterios ${setLabel.es.toLowerCase()} en madera de olivo.',
      'en':
          'Cross, creed and five decades of the ${setLabel.en.toLowerCase()} mysteries in olive wood.',
      'de':
          'Kreuz, Glaubensbekenntnis und fünf Gesätze der ${setLabel.de}n Geheimnisse aus Olivenholz.',
      'fr':
          'Croix, credo et cinq dizaines de mystères ${setLabel.fr.toLowerCase()} en bois d’olivier.',
      'it':
          'Croce, credo e cinque decine di misteri ${setLabel.it.toLowerCase()} in legno d’ulivo.',
      'zh': '橄榄木的十字架、信经与五端${setLabel.zh}奥迹。',
    }),
    nodes: nodes,
  );
}

/// The Rosary for today (or [date]), with weekday-driven mystery selection.
InstrumentTemplate buildDefaultRosary([DateTime? date]) {
  final day = date ?? DateTime.now();
  return buildRosary(mysterySet: mysterySetForWeekday(day.weekday));
}

/// Chotki / Jesus Prayer cord — 100 knots with Kyrie markers every 25.
InstrumentTemplate _chotki() {
  final nodes = <BeadNode>[
    _node(
      index: 0,
      id: 'chotki_head',
      type: BeadNodeType.headTerminal,
      prayer: 'kyrie_eleison',
      sectionTitle: const LocalizedText({
        'es': 'Kyrie',
        'en': 'Kyrie',
        'de': 'Kyrie',
        'fr': 'Kyrie',
        'it': 'Kyrie',
        'zh': 'Kyrie',
      }),
    ),
  ];
  for (var i = 1; i <= 100; i++) {
    final isMarker = i % 25 == 0;
    nodes.add(
      _node(
        index: i,
        id: 'chotki_knot_${_pad3(i)}',
        type: isMarker ? BeadNodeType.majorDivider : BeadNodeType.standardBead,
        prayer: isMarker ? 'kyrie_eleison' : 'jesus_prayer_greek',
        sectionTitle: isMarker
            ? const LocalizedText({
                'es': 'Kyrie · Descanso',
                'en': 'Kyrie · Rest',
                'de': 'Kyrie · Ruhe',
                'fr': 'Kyrie · Repos',
                'it': 'Kyrie · Riposo',
                'zh': 'Kyrie · 安息',
              })
            : const LocalizedText({
                'es': 'Oración de Jesús',
                'en': 'Jesus Prayer',
                'de': 'Jesusgebet',
                'fr': 'Prière de Jésus',
                'it': 'Preghiera di Gesù',
                'zh': '耶稣祷文',
              }),
        beadNumber: i,
        subSection: (i - 1) ~/ 25,
      ),
    );
  }
  return InstrumentTemplate(
    id: 'chotki_jesus_prayer_100',
    name: const LocalizedText({
      'es': 'Chotki · Oración de Jesús (100 nudos)',
      'en': 'Chotki · Jesus Prayer (100 knots)',
      'de': 'Chotki · Jesusgebet (100 Knoten)',
      'fr': 'Tchotki · Prière de Jésus (100 nœuds)',
      'it': 'Chotki · Preghiera di Gesù (100 nodi)',
      'zh': 'Chotki · 耶稣祷文(100结)',
    }),
    tradition: TraditionType.christian,
    material: BeadMaterial.sandalwood,
    topology: InstrumentTopology.circularLoop,
    description: const LocalizedText({
      'es': 'Cien nudos de sándalo y un Kyrie cada veinticinco: la plegaria del corazón que se respira más que se reza.',
      'en': 'One hundred sandalwood knots with a Kyrie every twenty-five: the prayer of the heart, breathed more than spoken.',
      'de': 'Einhundert Sandelholzknoten mit einem Kyrie nach jeweils fünfundzwanzig: das Gebet des Herzens, mehr geatmet als gesprochen.',
      'fr': 'Cent nœuds de santal et un Kyrie tous les vingt-cinq : la prière du cœur, qui se respire plus qu’elle ne se dit.',
      'it': 'Cento nodi di sandalo e un Kyrie ogni venticinque: la preghiera del cuore, più respirata che pronunciata.',
      'zh': '一百个檀木绳结,每二十五结诵一次 Kyrie:这是心祷,更多是呼吸而非言说。',
    }),
    nodes: nodes,
  );
}

/// Tasbih 99 in the Fatimah format: 33 + 33 + 33.
InstrumentTemplate _tasbih99() {
  final nodes = <BeadNode>[
    _node(
      index: 0,
      id: 'tasbih99_imam',
      type: BeadNodeType.headTerminal,
      prayer: 'tahlil',
      sectionTitle: const LocalizedText({
        'es': 'Al-Imam · Tahlil final',
        'en': 'Al-Imam · Closing Tahlil',
        'de': 'Al-Imam · Schlusstahlil',
        'fr': 'Al-Imam · Tahlil final',
        'it': 'Al-Imam · Tahlil finale',
        'zh': 'Al-Imam · 结尾的 Tahlil',
      }),
    ),
  ];

  const phases = <String>['subhan_allah', 'alhamdulillah', 'allahu_akbar'];
  const phaseTitles = <LocalizedText>[
    LocalizedText({
      'es': 'Fase 1 · SubhanAllah',
      'en': 'Phase 1 · SubhanAllah',
      'de': 'Phase 1 · SubhanAllah',
      'fr': 'Phase 1 · SubhanAllah',
      'it': 'Phase 1 · SubhanAllah',
      'zh': '第一阶段 · SubhanAllah',
    }),
    LocalizedText({
      'es': 'Fase 2 · Alhamdulillah',
      'en': 'Phase 2 · Alhamdulillah',
      'de': 'Phase 2 · Alhamdulillah',
      'fr': 'Phase 2 · Alhamdulillah',
      'it': 'Phase 2 · Alhamdulillah',
      'zh': '第二阶段 · Alhamdulillah',
    }),
    LocalizedText({
      'es': 'Fase 3 · Allahu Akbar',
      'en': 'Phase 3 · Allahu Akbar',
      'de': 'Phase 3 · Allahu Akbar',
      'fr': 'Phase 3 · Allahu Akbar',
      'it': 'Phase 3 · Allahu Akbar',
      'zh': '第三阶段 · Allahu Akbar',
    }),
  ];

  for (var phase = 0; phase < 3; phase++) {
    for (var within = 1; within <= 33; within++) {
      final index = phase * 33 + within;
      final isDivider = phase < 2 && within == 33;
      nodes.add(
        _node(
          index: index,
          id: 'tasbih99_${phase}_${_pad3(within)}',
          type: isDivider
              ? BeadNodeType.majorDivider
              : BeadNodeType.standardBead,
          prayer: phases[phase],
          sectionTitle: phaseTitles[phase],
          beadNumber: within,
          subSection: phase,
        ),
      );
    }
  }

  return InstrumentTemplate(
    id: 'tasbih_99_fatimah',
    name: const LocalizedText({
      'es': 'Tasbih 99 · Formato Fátima (33×3)',
      'en': 'Tasbih 99 · Fatimah Format (33×3)',
      'de': 'Tasbih 99 · Fatima-Format (33×3)',
      'fr': 'Tasbih 99 · Format Fatima (33×3)',
      'it': 'Tasbih 99 · Formato Fatima (33×3)',
      'zh': 'Tasbih 99 · 法蒂玛格式(33×3)',
    }),
    tradition: TraditionType.islamic,
    material: BeadMaterial.motherOfPearl,
    topology: InstrumentTopology.circularLoop,
    description: const LocalizedText({
      'es': 'Tres fases de treinta y tres dhikr en nácar, separadas por las cuentas divisorias, y el tahlil final en el imán.',
      'en': 'Three phases of thirty-three dhikr in mother of pearl, parted by the divider beads, closing with the tahlil on the imam bead.',
      'de': 'Drei Phasen von je dreiunddreißig Dhikr in Perlmutt, getrennt durch die Trennperlen, zum Schluss der Tahlil auf der Imam-Perle.',
      'fr': 'Trois phases de trente-trois dhikr en nacre, séparées par les perles de séparation, et le tahlil final sur la perle de l’imam.',
      'it': 'Tre fasi di trentatré dhikr in madreperla, separate dai grani divisori, con il tahlil finale sul grano dell’imam.',
      'zh': '三个阶段,每阶段三十三次赞念,用珍珠母念珠诵念,由隔珠分开,最后在伊玛目珠上以 tahlil 作结。',
    }),
    nodes: nodes,
  );
}

/// Tasbih 33 — the short misbaha, looped indefinitely.
InstrumentTemplate _tasbih33Loop() {
  final nodes = List<BeadNode>.generate(
    33,
    (i) => _node(
      index: i,
      id: 'tasbih33_${_pad3(i + 1)}',
      type: BeadNodeType.standardBead,
      prayer: 'subhan_allah',
      sectionTitle: const LocalizedText({
        'es': 'Bucle de 33',
        'en': 'Loop of 33',
        'de': 'Schleife von 33',
        'fr': 'Boucle de 33',
        'it': 'Ciclo di 33',
        'zh': '33颗循环',
      }),
      beadNumber: i + 1,
    ),
  );
  return InstrumentTemplate(
    id: 'tasbih_33_loop',
    name: const LocalizedText({
      'es': 'Tasbih 33 · Bucle Infinito',
      'en': 'Tasbih 33 · Infinite Loop',
      'de': 'Tasbih 33 · Endlosschleife',
      'fr': 'Tasbih 33 · Boucle infinie',
      'it': 'Tasbih 33 · Ciclo infinito',
      'zh': 'Tasbih 33 · 无限循环',
    }),
    tradition: TraditionType.islamic,
    material: BeadMaterial.motherOfPearl,
    topology: InstrumentTopology.circularLoop,
    description: const LocalizedText({
      'es': 'El misbaha corto de treinta y tres cuentas que vuelve a empezar sin detenerse.',
      'en': 'The short thirty-three bead misbaha that simply begins again.',
      'de': 'Die kurze Misbaha mit dreiunddreißig Perlen, die einfach wieder von vorn beginnt.',
      'fr':
          'Le petit misbaha de trente-trois perles qui recommence simplement.',
      'it': 'Il misbaha corto da trentatré grani che semplicemente ricomincia.',
      'zh': '简短的三十三颗 misbaha,数完便重新开始,循环不止。',
    }),
    nodes: nodes,
  );
}

/// Cuerda Estoica — 20 nodes in 4 blocks of 5.
InstrumentTemplate _stoicRope() {
  const blocks = <String>[
    'stoic_memento_mori',
    'stoic_amor_fati',
    'stoic_dichotomy',
    'stoic_premeditatio',
  ];
  const blockTitles = <LocalizedText>[
    LocalizedText({
      'es': 'Reflexión · Memento Mori',
      'en': 'Reflection · Memento Mori',
      'de': 'Reflexion · Memento Mori',
      'fr': 'Réflexion · Memento Mori',
      'it': 'Riflessione · Memento Mori',
      'zh': '省思 · Memento Mori',
    }),
    LocalizedText({
      'es': 'Reflexión · Amor Fati',
      'en': 'Reflection · Amor Fati',
      'de': 'Reflexion · Amor Fati',
      'fr': 'Réflexion · Amor Fati',
      'it': 'Riflessione · Amor Fati',
      'zh': '省思 · Amor Fati',
    }),
    LocalizedText({
      'es': 'Reflexión · Dicotomía del Control',
      'en': 'Reflection · Dichotomy of Control',
      'de': 'Reflexion · Dichotomie der Kontrolle',
      'fr': 'Réflexion · Dichotomie du contrôle',
      'it': 'Riflessione · Dicotomia del controllo',
      'zh': '省思 · 控制二分法',
    }),
    LocalizedText({
      'es': 'Reflexión · Premeditatio Malorum',
      'en': 'Reflection · Premeditatio Malorum',
      'de': 'Reflexion · Premeditatio Malorum',
      'fr': 'Réflexion · Premeditatio Malorum',
      'it': 'Riflessione · Premeditatio Malorum',
      'zh': '省思 · Premeditatio Malorum',
    }),
  ];

  final nodes = <BeadNode>[
    _node(
      index: 0,
      id: 'stoic_keystone',
      type: BeadNodeType.headTerminal,
      prayer: 'stoic_keystone',
      sectionTitle: const LocalizedText({
        'es': 'Piedra angular',
        'en': 'Keystone',
        'de': 'Schlussstein',
        'fr': 'Pierre angulaire',
        'it': 'Pietra angolare',
        'zh': '基石',
      }),
    ),
  ];

  for (var block = 0; block < 4; block++) {
    for (var within = 1; within <= 5; within++) {
      final index = block * 5 + within;
      nodes.add(
        _node(
          index: index,
          id: 'stoic_${block}_$within',
          type: within == 1
              ? BeadNodeType.majorDivider
              : BeadNodeType.standardBead,
          prayer: blocks[block],
          sectionTitle: blockTitles[block],
          beadNumber: within,
          subSection: block,
        ),
      );
    }
  }

  return InstrumentTemplate(
    id: 'stoic_focus_rope_20',
    name: const LocalizedText({
      'es': 'Cuerda Estoica de Concentración (20 Nodos)',
      'en': 'Stoic Focus Rope (20 Nodes)',
      'de': 'Stoische Fokusschnur (20 Knoten)',
      'fr': 'Corde stoïcienne de concentration (20 nœuds)',
      'it': 'Corda stoica della concentrazione (20 nodi)',
      'zh': '斯多葛专注绳(20结)',
    }),
    tradition: TraditionType.secularStoic,
    material: BeadMaterial.matteBasalt,
    topology: InstrumentTopology.circularLoop,
    description: const LocalizedText({
      'es': 'Cuatro bloques de cinco reflexiones en basalto mate: Memento Mori, Amor Fati, Dicotomía del Control y Premeditatio Malorum.',
      'en': 'Four blocks of five reflections in matte basalt: Memento Mori, Amor Fati, the Dichotomy of Control and Premeditatio Malorum.',
      'de': 'Vier Blöcke von je fünf Reflexionen in mattem Basalt: Memento Mori, Amor Fati, die Dichotomie der Kontrolle und Premeditatio Malorum.',
      'fr': 'Quatre blocs de cinq réflexions en basalte mat : Memento Mori, Amor Fati, la Dichotomie du contrôle et Premeditatio Malorum.',
      'it': 'Quattro blocchi di cinque riflessioni in basalto opaco: Memento Mori, Amor Fati, la Dicotomia del controllo e Premeditatio Malorum.',
      'zh': '四组,每组五段省思,用哑光玄武岩制成:Memento Mori、Amor Fati、控制二分法与 Premeditatio Malorum。',
    }),
    nodes: nodes,
  );
}

// -----------------------------------------------------------------------------
// Prayer content — Hindu / Buddhist
// -----------------------------------------------------------------------------

List<PrayerContent> _hinduBuddhistPrayers() => const <PrayerContent>[
  PrayerContent(
    id: 'guru_invocation_om',
    title: LocalizedText({
      'es': 'Invocación al Gurú',
      'en': 'Guru Invocation',
      'de': 'Anrufung des Guru',
      'fr': 'Invocation du Gourou',
      'it': 'Invocazione al Guru',
      'zh': '上师祈请文',
    }),
    originalScript:
        'ॐ गुरुर्ब्रह्मा गुरुर्विष्णुः गुरुर्देवो महेश्वरः ।\n'
        'गुरुः साक्षात् परं ब्रह्म तस्मै श्री गुरवे नमः ॥',
    transliteration:
        'Oṃ gurur brahmā gurur viṣṇuḥ gurur devo maheśvaraḥ |\n'
        'guruḥ sākṣāt paraṃ brahma tasmai śrī gurave namaḥ ||',
    translation: LocalizedText({
      'es': 'Om. El Gurú es Brahma, el Gurú es Vishnu, el Gurú es el Señor Maheshvara. El Gurú es el Brahman supremo hecho presencia visible; a ese santo Gurú ofrezco mis reverencias.',
      'en': 'Om. The Guru is Brahma, the Guru is Vishnu, the Guru is the Lord Maheshvara. The Guru is the supreme Brahman made visibly present; to that holy Guru I offer my reverence.',
      'de': 'Om. Der Guru ist Brahma, der Guru ist Vishnu, der Guru ist der Herr Maheshvara. Der Guru ist das höchste Brahman, sichtbar gegenwärtig geworden; diesem heiligen Guru bringe ich meine Ehrerbietung dar.',
      'fr': 'Om. Le Gourou est Brahma, le Gourou est Vishnou, le Gourou est le Seigneur Maheshvara. Le Gourou est le Brahman suprême rendu visiblement présent ; à ce saint Gourou, j’offre ma révérence.',
      'it': 'Om. Il Guru è Brahma, il Guru è Vishnu, il Guru è il Signore Maheshvara. Il Guru è il Brahman supremo reso visibilmente presente; a quel santo Guru offro la mia reverenza.',
      'zh': 'Om。上师即梵天,上师即毗湿奴,上师即大自在天主。上师即至高梵的可见临在;我向这位神圣的上师致以敬礼。',
    }),
    meditationNote: LocalizedText({
      'es': 'La cuenta del Gurú no se cuenta. Al asentarte en ella reconoces la cadena de maestros que te precede y recuerdas que no practicas solo: practicas dentro de una corriente viva.',
      'en': 'The Guru bead is not counted. Resting on it, you acknowledge the chain of teachers before you and remember that you do not practice alone: you practice inside a living current.',
      'de': 'Die Guru-Perle wird nicht gezählt. Während du auf ihr ruhst, erkennst du die Kette der Lehrerinnen und Lehrer vor dir an und erinnerst dich, dass du nicht allein übst: Du übst in einem lebendigen Strom.',
      'fr': 'La perle du Gourou ne se compte pas. En reposant sur elle, tu reconnais la chaîne des maîtres qui te précèdent et tu te rappelles que tu ne pratiques pas seul : tu pratiques au sein d’un courant vivant.',
      'it': 'Il grano del Guru non si conta. Riposando su di esso, riconosci la catena dei maestri che ti precedono e ricordi che non pratichi da solo: pratichi dentro una corrente viva.',
      'zh': '上师珠不计数。停留在它上面,你承认在你之前的师承链条,并记得你并非独自修行:你是在一条活生生的传承之流中修行。',
    }),
    originalScriptLanguage: ScriptSystem.devanagari,
  ),
  PrayerContent(
    id: 'gayatri_mantra',
    title: LocalizedText({
      'es': 'Mantra Gayatrí',
      'en': 'Gayatri Mantra',
      'de': 'Gayatri-Mantra',
      'fr': 'Mantra Gayatri',
      'it': 'Mantra Gayatri',
      'zh': '伽耶特里真言',
    }),
    originalScript:
        'ॐ भूर्भुवः स्वः ।\n'
        'तत्सवितुर्वरेण्यं ।\n'
        'भर्गो देवस्य धीमहि ।\n'
        'धियो यो नः प्रचोदयात् ॥',
    transliteration:
        'Oṃ bhūr bhuvaḥ svaḥ |\n'
        'tat savitur vareṇyaṃ |\n'
        'bhargo devasya dhīmahi |\n'
        'dhiyo yo naḥ pracodayāt ||',
    translation: LocalizedText({
      'es': 'Om. Meditamos en el esplendor del Sol divino, digno de adoración, a través de los tres mundos: tierra, atmósfera y cielo. Que esa luz despierte y guíe nuestros pensamientos.',
      'en': 'Om. We meditate upon the radiant splendour of the divine Sun, worthy of adoration, through the three worlds: earth, atmosphere and heaven. May that light awaken and guide our understanding.',
      'de': 'Om. Wir meditieren über den strahlenden Glanz der göttlichen Sonne, der Anbetung würdig, durch die drei Welten: Erde, Atmosphäre und Himmel. Möge dieses Licht unser Verstehen erwecken und leiten.',
      'fr': 'Om. Nous méditons sur la splendeur rayonnante du Soleil divin, digne d’adoration, à travers les trois mondes : la terre, l’atmosphère et le ciel. Que cette lumière éveille et guide notre compréhension.',
      'it': 'Om. Meditiamo sullo splendore radioso del Sole divino, degno di adorazione, attraverso i tre mondi: terra, atmosfera e cielo. Possa quella luce risvegliare e guidare la nostra comprensione.',
      'zh': 'Om。我们冥想那值得礼敬的神圣太阳的光辉,它遍照三界:大地、大气与天界。愿那光明唤醒并引导我们的心智。',
    }),
    meditationNote: LocalizedText({
      'es': 'Gayatrí es la madre de los Vedas: el bhava no está en la boca sino en el pecho. Repite sin prisa y deja que la respiración marque el compás; al llegar a la cuenta 108 la sarta gira y desandas el camino sin cruzar nunca al Gurú.',
      'en': 'The Gayatri is the mother of the Vedas: its bhava lives in the chest, not on the lips. Repeat unhurriedly and let the breath set the pace; at bead 108 the cord turns and you retrace your path without ever crossing the Guru bead.',
      'de': 'Die Gayatri ist die Mutter der Veden: Ihr Bhava lebt in der Brust, nicht auf den Lippen. Wiederhole ohne Eile und lass den Atem den Takt setzen; bei Perle 108 wendet sich die Schnur, und du gehst deinen Weg zurück, ohne je die Guru-Perle zu überschreiten.',
      'fr': 'La Gayatri est la mère des Védas : son bhava vit dans la poitrine, non sur les lèvres. Répète sans hâte et laisse le souffle donner le rythme ; à la perle 108, le cordon tourne et tu reviens sur tes pas sans jamais franchir la perle du Gourou.',
      'it': 'La Gayatri è la madre dei Veda: il suo bhava vive nel petto, non sulle labbra. Ripeti senza fretta e lascia che il respiro dia il ritmo; al grano 108 il cordone gira e ripercorri il tuo cammino senza mai attraversare il grano del Guru.',
      'zh': '伽耶特里是吠陀之母:它的 bhava 活在胸中,而不在唇上。不疾不徐地诵念,让呼吸决定节奏;抵达第108颗时,珠绳翻转,你沿原路返回,永不跨越上师珠。',
    }),
    originalScriptLanguage: ScriptSystem.devanagari,
  ),
  PrayerContent(
    id: 'om_mani_padme_hum',
    title: LocalizedText({
      'es': 'Om Mani Padme Hum',
      'en': 'Om Mani Padme Hum',
      'de': 'Om Mani Padme Hum',
      'fr': 'Om Mani Padme Hum',
      'it': 'Om Mani Padme Hum',
      'zh': 'Om Mani Padme Hum',
    }),
    originalScript: 'ॐ मणि पद्मे हूँ',
    transliteration: 'Oṃ maṇi padme hūṃ',
    translation: LocalizedText({
      'es': 'El mantra de la joya en el loto: la compasión iluminada que brota en medio del barro del mundo.',
      'en': 'The mantra of the jewel in the lotus: awakened compassion blossoming in the middle of the mud of the world.',
      'de': 'Das Mantra vom Juwel im Lotus: erwachtes Mitgefühl, das mitten im Schlamm der Welt erblüht.',
      'fr': 'Le mantra du joyau dans le lotus : la compassion éveillée qui s’épanouit au milieu de la boue du monde.',
      'it': 'Il mantra del gioiello nel loto: la compassione risvegliata che fiorisce in mezzo al fango del mondo.',
      'zh': '莲花中珍宝的真言:觉醒的慈悲在尘世的泥泞中央绽放。',
    }),
    meditationNote: LocalizedText({
      'es': 'Chenrezig, el Bodhisattva de la Compasión, escucha el sufrimiento del mundo. Cada sílaba limpia una capa: el orgullo, la envidia, la pasión, la ignorancia, la avaricia y el odio se disuelven en la sexta, que abre el corazón.',
      'en': 'Chenrezig, the Bodhisattva of Compassion, hears the suffering of the world. Each syllable clears a layer: pride, jealousy, passion, ignorance, greed and hatred dissolve into the sixth, which opens the heart.',
      'de': 'Chenrezig, der Bodhisattva des Mitgefühls, hört das Leiden der Welt. Jede Silbe löst eine Schicht: Stolz, Eifersucht, Leidenschaft, Unwissenheit, Gier und Hass lösen sich in der sechsten auf, die das Herz öffnet.',
      'fr': 'Chenrezig, le Bodhisattva de la Compassion, entend la souffrance du monde. Chaque syllabe dissipe une couche : l’orgueil, la jalousie, la passion, l’ignorance, l’avidité et la haine se dissolvent dans la sixième, qui ouvre le cœur.',
      'it': 'Chenrezig, il Bodhisattva della Compassione, ascolta la sofferenza del mondo. Ogni sillaba dissolve uno strato: orgoglio, gelosia, passione, ignoranza, avidità e odio si dissolvono nella sesta, che apre il cuore.',
      'zh': '观自在菩萨(Chénrezig),大悲菩萨,聆听世间的苦难。每个音节清除一层:骄慢、嫉妒、贪欲、无明、悭贪与嗔恨,都消融于开启心灵的第六个音节。',
    }),
    originalScriptLanguage: ScriptSystem.devanagari,
  ),
  PrayerContent(
    id: 'medicine_buddha_mantra',
    title: LocalizedText({
      'es': 'Mantra del Buda de la Medicina',
      'en': 'Medicine Buddha Mantra',
      'de': 'Mantra des Medizinbuddha',
      'fr': 'Mantra du Bouddha de la Médecine',
      'it': 'Mantra del Buddha della Medicina',
      'zh': '药师佛真言',
    }),
    originalScript:
        'तद्यथा ॐ भैषज्ये भैषज्ये महा भैषज्ये भैषज्ये राज समुद्गते स्वाहा',
    transliteration: 'Tadyathā Oṃ bhaiṣajye bhaiṣajye mahā bhaiṣajye bhaiṣajye rāja samudgate svāhā',
    translation: LocalizedText({
      'es': 'Así sea: Om, sanador, sanador, gran sanador; el rey de la medicina ha llegado, ¡así sea!',
      'en': 'Thus it is: Om, healer, healer, great healer; the king of medicine has arisen, so be it!',
      'de': 'So ist es: Om, Heiler, Heiler, großer Heiler; der König der Medizin ist erschienen, so sei es!',
      'fr': 'Ainsi soit-il : Om, guérisseur, guérisseur, grand guérisseur ; le roi de la médecine s’est levé, ainsi soit-il !',
      'it': 'Così è: Om, guaritore, guaritore, grande guaritore; il re della medicina è sorto, così sia!',
      'zh': '如是:Om,疗愈者,疗愈者,大疗愈者;药王已经降临,愿成就!',
    }),
    meditationNote: LocalizedText({
      'es': 'Bhaiṣajyaguru es el azul lapislázuli de la sanación. Reza por tu propio cuerpo y por el de otros, sin elegir favoritos: el Buda de la Medicina no distingue entre merecedores.',
      'en': 'Bhaisajyaguru is the lapis-lazuli blue of healing. Pray for your own body and for the bodies of others without choosing favourites: the Medicine Buddha makes no distinction between the deserving.',
      'de': 'Bhaishajyaguru ist das Lapislazuli-Blau der Heilung. Bete für deinen eigenen Körper und für die Körper anderer, ohne Lieblinge zu wählen: Der Medizinbuddha unterscheidet nicht zwischen denen, die es verdienen.',
      'fr': 'Bhaishajyaguru est le bleu lapis-lazuli de la guérison. Prie pour ton propre corps et pour celui des autres sans choisir de favoris : le Bouddha de la Médecine ne fait aucune distinction entre ceux qui le méritent.',
      'it': 'Bhaiṣajyaguru è il blu lapislazzuli della guarigione. Prega per il tuo corpo e per i corpi degli altri senza scegliere favoriti: il Buddha della Medicina non fa distinzione tra chi lo merita.',
      'zh': '药师佛(Bhaisajyaguru)是疗愈的琉璃蓝。为自己的身体、也为他人的身体祈祷,不偏爱任何人:药师佛不区分谁配得、谁不配得。',
    }),
    originalScriptLanguage: ScriptSystem.devanagari,
  ),
  PrayerContent(
    id: 'dedication_prayer',
    title: LocalizedText({
      'es': 'Dedicación del mérito',
      'en': 'Dedication of Merit',
      'de': 'Widmung des Verdienstes',
      'fr': 'Dédicace du mérite',
      'it': 'Dedica del merito',
      'zh': '功德回向',
    }),
    originalScript: 'དགེ་བ་འདི་ཡིས་འགྲོ་བ་ཐམས་ཅད་ལ་ཕན་པར་ཤོག',
    transliteration: 'Dge wa di yi dro wa tam che la phen par shog',
    translation: LocalizedText({
      'es': 'Por el mérito de esta práctica, que todos los seres reciban beneficio.',
      'en': 'By the merit of this practice, may every being receive benefit.',
      'de': 'Möge das Verdienst dieser Praxis jedem Wesen zugutekommen.',
      'fr':
          'Par le mérite de cette pratique, que tout être reçoive un bienfait.',
      'it': 'Per il merito di questa pratica, possa ogni essere riceverne beneficio.',
      'zh': '愿以此修行的功德,令一切众生受益。',
    }),
    meditationNote: LocalizedText({
      'es': 'Ninguna sesión termina en ti. La dedicación entrega el mérito y evita que la práctica se vuelva una posesión más del yo.',
      'en': 'No session ends with you. The dedication hands the merit onward and keeps the practice from becoming one more possession of the self.',
      'de': 'Keine Sitzung endet bei dir. Die Widmung gibt das Verdienst weiter und bewahrt die Praxis davor, ein weiterer Besitz des Ichs zu werden.',
      'fr': 'Aucune séance ne se termine en toi. La dédicace transmet le mérite et empêche la pratique de devenir une possession de plus du moi.',
      'it': 'Nessuna sessione finisce con te. La dedica trasmette il merito e impedisce alla pratica di diventare un altro possesso dell’io.',
      'zh': '没有一次修行以你自身为终点。回向将功德传递出去,使修行不致成为自我的又一件所有物。',
    }),
    originalScriptLanguage: ScriptSystem.tibetan,
  ),
];

// -----------------------------------------------------------------------------
// Prayer content — Christian
// -----------------------------------------------------------------------------

List<PrayerContent> _christianPrayers() => <PrayerContent>[
  const PrayerContent(
    id: 'sign_of_cross',
    title: LocalizedText({
      'es': 'Señal de la Cruz',
      'en': 'Sign of the Cross',
      'de': 'Kreuzzeichen',
      'fr': 'Signe de la Croix',
      'it': 'Segno della Croce',
      'zh': '十字圣号',
    }),
    originalScript: 'In nomine Patris, et Filii, et Spiritus Sancti. Amen.',
    transliteration: 'In nómine Pátris, et Fílii, et Spíritus Sáncti. Ámen.',
    translation: LocalizedText({
      'es': 'En el nombre del Padre, y del Hijo, y del Espíritu Santo. Amén.',
      'en': 'In the name of the Father, and of the Son, and of the Holy Spirit. Amen.',
      'de':
          'Im Namen des Vaters und des Sohnes und des Heiligen Geistes. Amen.',
      'fr': 'Au nom du Père, et du Fils, et du Saint-Esprit. Amen.',
      'it': 'Nel nome del Padre, e del Figlio, e dello Spirito Santo. Amen.',
      'zh': '因父、及子、及圣神之名。阿门。',
    }),
    meditationNote: LocalizedText({
      'es': 'El umbral del Rosario. La mano traza la cruz sobre el cuerpo antes de que la boca diga nada: el gesto abre el espacio de la oración.',
      'en': 'The threshold of the Rosary. The hand traces the cross over the body before the mouth says a word: the gesture opens the space of prayer.',
      'de': 'Die Schwelle des Rosenkranzes. Die Hand zeichnet das Kreuz über den Körper, bevor der Mund ein Wort sagt: Die Geste öffnet den Raum des Gebets.',
      'fr': 'Le seuil du Rosaire. La main trace la croix sur le corps avant que la bouche ne dise un mot : le geste ouvre l’espace de la prière.',
      'it': 'La soglia del Rosario. La mano traccia la croce sul corpo prima che la bocca dica una parola: il gesto apre lo spazio della preghiera.',
      'zh': '玫瑰经的门槛。在开口之前,手先在身上划十字:这个动作开启了祈祷的空间。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  const PrayerContent(
    id: 'apostles_creed',
    title: LocalizedText({
      'es': 'Credo de los Apóstoles',
      'en': 'Apostles Creed',
      'de': 'Apostolisches Glaubensbekenntnis',
      'fr': 'Credo des Apôtres',
      'it': 'Credo degli Apostoli',
      'zh': '宗徒信经',
    }),
    originalScript:
        'Credo in Deum Patrem omnipotentem, Creatorem caeli et terrae. '
        'Et in Iesum Christum, Filium eius unicum, Dominum nostrum, '
        'qui conceptus est de Spiritu Sancto, natus ex Maria Virgine, '
        'passus sub Pontio Pilato, crucifixus, mortuus, et sepultus, '
        'descendit ad inferos, tertia die resurrexit a mortuis, '
        'ascendit ad caelos, sedet ad dexteram Dei Patris omnipotentis, '
        'inde venturus est iudicare vivos et mortuos. '
        'Credo in Spiritum Sanctum, sanctam Ecclesiam catholicam, '
        'sanctorum communionem, remissionem peccatorum, '
        'carnis resurrectionem, vitam aeternam. Amen.',
    translation: LocalizedText({
      'es': 'Creo en Dios, Padre todopoderoso, Creador del cielo y de la tierra. Creo en Jesucristo, su único Hijo, nuestro Señor, que fue concebido por obra del Espíritu Santo, nació de santa María Virgen, padeció bajo el poder de Poncio Pilato, fue crucificado, muerto y sepultado, descendió a los infiernos, al tercer día resucitó de entre los muertos, subió a los cielos y está sentado a la derecha de Dios, Padre todopoderoso. Desde allí ha de venir a juzgar a los vivos y a los muertos. Creo en el Espíritu Santo, la santa Iglesia católica, la comunión de los santos, el perdón de los pecados, la resurrección de la carne y la vida eterna. Amén.',
      'en': 'I believe in God, the Father almighty, Creator of heaven and earth. I believe in Jesus Christ, his only Son, our Lord, who was conceived by the Holy Spirit, born of the Virgin Mary, suffered under Pontius Pilate, was crucified, died and was buried, descended into hell, on the third day rose again from the dead, ascended into heaven and sits at the right hand of God, the Father almighty. From there he will come to judge the living and the dead. I believe in the Holy Spirit, the holy catholic Church, the communion of saints, the forgiveness of sins, the resurrection of the body and life everlasting. Amen.',
      'de': 'Ich glaube an Gott, den Vater, den Allmächtigen, den Schöpfer des Himmels und der Erde, und an Jesus Christus, seinen eingeborenen Sohn, unseren Herrn, empfangen durch den Heiligen Geist, geboren von der Jungfrau Maria, gelitten unter Pontius Pilatus, gekreuzigt, gestorben und begraben, hinabgestiegen in das Reich des Todes, am dritten Tage auferstanden von den Toten, aufgefahren in den Himmel; er sitzt zur Rechten Gottes, des allmächtigen Vaters; von dort wird er kommen, zu richten die Lebenden und die Toten. Ich glaube an den Heiligen Geist, die heilige katholische Kirche, Gemeinschaft der Heiligen, Vergebung der Sünden, Auferstehung der Toten und das ewige Leben. Amen.',
      'fr': 'Je crois en Dieu, le Père tout-puissant, Créateur du ciel et de la terre. Et en Jésus-Christ, son Fils unique, notre Seigneur, qui a été conçu du Saint-Esprit, est né de la Vierge Marie, a souffert sous Ponce Pilate, a été crucifié, est mort et a été enseveli, est descendu aux enfers, le troisième jour est ressuscité des morts, est monté aux cieux, est assis à la droite de Dieu le Père tout-puissant, d’où il viendra juger les vivants et les morts. Je crois en l’Esprit Saint, à la sainte Église catholique, à la communion des saints, à la rémission des péchés, à la résurrection de la chair, à la vie éternelle. Amen.',
      'it': 'Io credo in Dio, Padre onnipotente, Creatore del cielo e della terra. E in Gesù Cristo, suo unico Figlio, nostro Signore, il quale fu concepito di Spirito Santo, nacque da Maria Vergine, patì sotto Ponzio Pilato, fu crocifisso, morì e fu sepolto; discese agli inferi; il terzo giorno risuscitò da morte; salì al cielo, siede alla destra di Dio Padre onnipotente; di là verrà a giudicare i vivi e i morti. Credo nello Spirito Santo, la santa Chiesa cattolica, la comunione dei santi, la remissione dei peccati, la risurrezione della carne, la vita eterna. Amen.',
      'zh': '我信全能的天主父,天地万物的创造者。我信祂的唯一子,我们的主耶稣基督。祂因圣神降孕,由童贞玛利亚诞生。祂在般雀比拉多执政时蒙难,被钉在十字架上,受死而被埋葬。祂降到阴府,第三天从死者中复活。祂升了天,坐在全能天主父的右边。祂还要从那里降来,审判生者死者。我信圣神。我信圣而公教会,诸圣的相通。我信罪过的赦免。我信肉身的复活。我信永恒的生命。阿门。',
    }),
    meditationNote: LocalizedText({
      'es': 'Antes de contar nada, el Rosario declara lo que se cree. El credo es el mapa; las decenas que siguen son el camino recorrido a pie.',
      'en': 'Before counting anything, the Rosary states what is believed. The creed is the map; the decades that follow are the road walked on foot.',
      'de': 'Bevor der Rosenkranz irgendetwas zählt, sagt er, was geglaubt wird. Das Glaubensbekenntnis ist die Landkarte; die folgenden Gesätze sind der zu Fuß gegangene Weg.',
      'fr': 'Avant de rien compter, le Rosaire déclare ce qui est cru. Le credo est la carte ; les dizaines qui suivent sont le chemin parcouru à pied.',
      'it': 'Prima di contare qualsiasi cosa, il Rosario dichiara ciò che si crede. Il credo è la mappa; le decine che seguono sono la strada percorsa a piedi.',
      'zh': '在计数之前,玫瑰经先宣明所信。信经是地图;随后的每一端奥迹,是徒步走过的道路。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  const PrayerContent(
    id: 'pater_noster',
    title: LocalizedText({
      'es': 'Padre Nuestro',
      'en': 'Our Father',
      'de': 'Vaterunser',
      'fr': 'Notre Père',
      'it': 'Padre Nostro',
      'zh': '天主经',
    }),
    originalScript:
        'Pater noster, qui es in caelis, sanctificetur nomen tuum. '
        'Adveniat regnum tuum. Fiat voluntas tua, sicut in caelo et in terra. '
        'Panem nostrum quotidianum da nobis hodie, '
        'et dimitte nobis debita nostra sicut et nos dimittimus debitoribus nostris. '
        'Et ne nos inducas in tentationem, sed libera nos a malo. Amen.',
    translation: LocalizedText({
      'es': 'Padre nuestro, que estás en el cielo, santificado sea tu Nombre; venga a nosotros tu reino; hágase tu voluntad en la tierra como en el cielo. Danos hoy nuestro pan de cada día; perdona nuestras ofensas, como también nosotros perdonamos a los que nos ofenden; no nos dejes caer en la tentación, y líbranos del mal. Amén.',
      'en': 'Our Father, who art in heaven, hallowed be thy name; thy kingdom come; thy will be done on earth as it is in heaven. Give us this day our daily bread; and forgive us our trespasses as we forgive those who trespass against us; and lead us not into temptation, but deliver us from evil. Amen.',
      'de': 'Vater unser im Himmel, geheiligt werde dein Name. Dein Reich komme. Dein Wille geschehe, wie im Himmel, so auf Erden. Unser tägliches Brot gib uns heute. Und vergib uns unsere Schuld, wie auch wir vergeben unseren Schuldigern. Und führe uns nicht in Versuchung, sondern erlöse uns von dem Bösen. Amen.',
      'fr': 'Notre Père, qui es aux cieux, que ton nom soit sanctifié, que ton règne vienne, que ta volonté soit faite sur la terre comme au ciel. Donne-nous aujourd’hui notre pain de ce jour. Pardonne-nous nos offenses, comme nous pardonnons aussi à ceux qui nous ont offensés. Et ne nous laisse pas entrer en tentation, mais délivre-nous du Mal. Amen.',
      'it': 'Padre nostro che sei nei cieli, sia santificato il tuo nome, venga il tuo regno, sia fatta la tua volontà, come in cielo così in terra. Dacci oggi il nostro pane quotidiano, e rimetti a noi i nostri debiti come anche noi li rimettiamo ai nostri debitori, e non abbandonarci alla tentazione, ma liberaci dal male. Amen.',
      'zh': '我们在天上的父,愿人都尊你的名为圣;愿你的国来临;愿你的旨意奉行在人间,如同在天上。求你今天赏给我们日用的食粮;求你宽恕我们的罪过,如同我们宽恕得罪我们的人;不要叫我们遇见试探,救我们脱离凶恶。阿门。',
    }),
    meditationNote: LocalizedText({
      'es': 'La cuenta grande que abre cada decena. Su tamaño en la cuerda recuerda que toda la decena cuelga de esta oración: primero el Padre, después los diez saludos.',
      'en': 'The large bead that opens every decade. Its size on the cord remembers that the whole decade hangs from this prayer: first the Father, then the ten greetings.',
      'de': 'Die große Perle, die jedes Gesätz eröffnet. Ihre Größe an der Schnur erinnert daran, dass das ganze Gesätz an diesem Gebet hängt: zuerst der Vater, dann die zehn Grüße.',
      'fr': 'Le gros grain qui ouvre chaque dizaine. Sa taille sur le cordon rappelle que toute la dizaine pend de cette prière : d’abord le Père, puis les dix salutations.',
      'it': 'Il grano grande che apre ogni decina. La sua misura sul cordone ricorda che l’intera decina pende da questa preghiera: prima il Padre, poi le dieci salutazioni.',
      'zh': '开启每一端的大念珠。它在绳上的大小提醒人:整端奥迹都系于这篇祷文——先是天父,然后是十遍致候。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  const PrayerContent(
    id: 'ave_maria',
    title: LocalizedText({
      'es': 'Ave María',
      'en': 'Hail Mary',
      'de': 'Ave Maria',
      'fr': 'Je vous salue, Marie',
      'it': 'Ave Maria',
      'zh': '圣母经',
    }),
    originalScript:
        'Ave Maria, gratia plena, Dominus tecum. '
        'Benedicta tu in mulieribus, et benedictus fructus ventris tui, Iesus. '
        'Sancta Maria, Mater Dei, ora pro nobis peccatoribus, '
        'nunc et in hora mortis nostrae. Amen.',
    translation: LocalizedText({
      'es': 'Dios te salve, María, llena eres de gracia, el Señor es contigo. Bendita tú eres entre todas las mujeres, y bendito es el fruto de tu vientre, Jesús. Santa María, Madre de Dios, ruega por nosotros, pecadores, ahora y en la hora de nuestra muerte. Amén.',
      'en': 'Hail Mary, full of grace, the Lord is with thee. Blessed art thou among women, and blessed is the fruit of thy womb, Jesus. Holy Mary, Mother of God, pray for us sinners, now and at the hour of our death. Amen.',
      'de': 'Gegrüßet seist du, Maria, voll der Gnade, der Herr ist mit dir. Du bist gebenedeit unter den Frauen, und gebenedeit ist die Frucht deines Leibes, Jesus. Heilige Maria, Mutter Gottes, bitte für uns Sünder jetzt und in der Stunde unseres Todes. Amen.',
      'fr': 'Je vous salue, Marie, pleine de grâce, le Seigneur est avec vous. Vous êtes bénie entre toutes les femmes, et Jésus, le fruit de vos entrailles, est béni. Sainte Marie, Mère de Dieu, priez pour nous, pauvres pécheurs, maintenant et à l’heure de notre mort. Amen.',
      'it': 'Ave, o Maria, piena di grazia, il Signore è con te. Tu sei benedetta fra le donne e benedetto è il frutto del tuo seno, Gesù. Santa Maria, Madre di Dio, prega per noi peccatori, adesso e nell’ora della nostra morte. Amen.',
      'zh': '万福玛利亚,你充满圣宠,主与你同在。你在妇女中受赞颂,你的亲子耶稣同受赞颂。天主圣母玛利亚,求你现在和我们临终时,为我们罪人祈求天主。阿门。',
    }),
    meditationNote: LocalizedText({
      'es': 'La jaculatoria que se repite diez veces por decena. Al repetirla tanto, la mente se cansa de pensar y el corazón empieza a escuchar: ese cansancio es la puerta del Misterio.',
      'en': 'The prayer repeated ten times in every decade. Repeated so often, the mind tires of thinking and the heart begins to listen: that fatigue is the door of the Mystery.',
      'de': 'Das Gebet, das in jedem Gesätz zehnmal wiederholt wird. So oft wiederholt, wird der Geist des Denkens müde, und das Herz beginnt zu hören: Diese Müdigkeit ist die Tür des Geheimnisses.',
      'fr': 'La prière répétée dix fois dans chaque dizaine. À force de répétition, l’esprit se lasse de penser et le cœur commence à écouter : cette lassitude est la porte du Mystère.',
      'it': 'La preghiera ripetuta dieci volte in ogni decina. Ripetuta così spesso, la mente si stanca di pensare e il cuore comincia ad ascoltare: quella stanchezza è la porta del Mistero.',
      'zh': '这篇祷文在每一端重复十遍。重复如此之多,心智厌倦了思考,心灵便开始聆听:那份疲倦正是奥迹之门。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  const PrayerContent(
    id: 'gloria_patri',
    title: LocalizedText({
      'es': 'Gloria al Padre',
      'en': 'Glory Be',
      'de': 'Ehre sei dem Vater',
      'fr': 'Gloire au Père',
      'it': 'Gloria al Padre',
      'zh': '光荣颂',
    }),
    originalScript:
        'Gloria Patri, et Filio, et Spiritui Sancto. '
        'Sicut erat in principio, et nunc, et semper, '
        'et in saecula saeculorum. Amen.',
    translation: LocalizedText({
      'es': 'Gloria al Padre, y al Hijo, y al Espíritu Santo. Como era en el principio, ahora y siempre, por los siglos de los siglos. Amén.',
      'en': 'Glory be to the Father, and to the Son, and to the Holy Spirit. As it was in the beginning, is now, and ever shall be, world without end. Amen.',
      'de': 'Ehre sei dem Vater und dem Sohn und dem Heiligen Geist, wie im Anfang, so auch jetzt und alle Zeit und in Ewigkeit. Amen.',
      'fr': 'Gloire au Père, et au Fils, et au Saint-Esprit. Comme il était au commencement, maintenant et toujours, et dans les siècles des siècles. Amen.',
      'it': 'Gloria al Padre e al Figlio e allo Spirito Santo. Come era nel principio, e ora e sempre, nei secoli dei secoli. Amen.',
      'zh': '愿光荣归于父、及子、及圣神。起初如何,今日亦然,直到永远,世世无尽。阿门。',
    }),
    meditationNote: LocalizedText({
      'es': 'La doxología cierra el círculo: lo que empezó en el Padre vuelve al Padre. Es el punto donde la decena se entrega y la siguiente puede comenzar.',
      'en': 'The doxology closes the circle: what began in the Father returns to the Father. It is where the decade is handed over so the next one may begin.',
      'de': 'Die Doxologie schließt den Kreis: Was im Vater begann, kehrt zum Vater zurück. Dort wird das Gesätz übergeben, damit das nächste beginnen kann.',
      'fr': 'La doxologie ferme le cercle : ce qui a commencé dans le Père retourne au Père. C’est là que la dizaine est remise, pour que la suivante puisse commencer.',
      'it': 'La dossologia chiude il cerchio: ciò che è cominciato nel Padre ritorna al Padre. È lì che la decina viene consegnata, perché la successiva possa cominciare.',
      'zh': '光荣颂闭合了圆环:始于父的,归回于父。正是在这里,这一端被交托出去,下一端得以开始。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  const PrayerContent(
    id: 'fatima_prayer',
    title: LocalizedText({
      'es': 'Oración de Fátima',
      'en': 'Fatima Prayer',
      'de': 'Fatima-Gebet',
      'fr': 'Prière de Fatima',
      'it': 'Preghiera di Fatima',
      'zh': '法蒂玛祷文',
    }),
    originalScript:
        'Domine Iesu, dimitte nobis debita nostra, '
        'libera nos ab igne inferni, '
        'conduc in caelum omnes animas, '
        'praesertim illas quae maxime indigent misericordia tua.',
    translation: LocalizedText({
      'es': 'Oh Jesús mío, perdona nuestros pecados, líbranos del fuego del infierno, lleva al cielo a todas las almas, especialmente a las más necesitadas de tu misericordia.',
      'en': 'O my Jesus, forgive us our sins, save us from the fires of hell, lead all souls to heaven, especially those most in need of thy mercy.',
      'de': 'O mein Jesus, verzeih uns unsere Sünden, bewahre uns vor dem Feuer der Hölle, führe alle Seelen in den Himmel, besonders jene, die deiner Barmherzigkeit am meisten bedürfen.',
      'fr': 'Ô mon Jésus, pardonnez-nous nos péchés, préservez-nous du feu de l’enfer, et conduisez au ciel toutes les âmes, surtout celles qui ont le plus besoin de votre miséricorde.',
      'it': 'O Gesù mio, perdonate le nostre colpe, preservateci dal fuoco dell’inferno, portate in cielo tutte le anime, specialmente le più bisognose della vostra misericordia.',
      'zh': '我的耶稣,请宽恕我们的罪过,救我们于地狱之火,引领所有灵魂进入天国,尤其是那些最需要你怜悯的灵魂。',
    }),
    meditationNote: LocalizedText({
      'es': 'Añadida en Fátima en 1917, la jaculatoria ensancha el Rosario de la propia vida a la de todos. No se reza solo por uno mismo.',
      'en': 'Added at Fatima in 1917, this invocation widens the Rosary from one life to every life. One does not pray only for oneself.',
      'de': '1917 in Fatima hinzugefügt, weitet diese Anrufung den Rosenkranz vom eigenen Leben auf jedes Leben. Man betet nicht nur für sich selbst.',
      'fr': 'Ajoutée à Fatima en 1917, cette invocation élargit le Rosaire d’une seule vie à toutes les vies. On ne prie pas seulement pour soi-même.',
      'it': 'Aggiunta a Fatima nel 1917, questa invocazione allarga il Rosario da una sola vita a ogni vita. Non si prega solo per se stessi.',
      'zh': '这篇祷文于1917年在法蒂玛加入,它将玫瑰经从一个人的一生扩展到所有人的一生。人不只为自己祈祷。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  const PrayerContent(
    id: 'salve_regina',
    title: LocalizedText({
      'es': 'Salve Regina',
      'en': 'Hail Holy Queen',
      'de': 'Salve Regina',
      'fr': 'Salve Regina',
      'it': 'Salve Regina',
      'zh': '又圣母经',
    }),
    originalScript:
        'Salve, Regina, Mater misericordiae, vita, dulcedo, et spes nostra, salve. '
        'Ad te clamamus, exsules filii Hevae. '
        'Ad te suspiramus, gementes et flentes in hac lacrimarum valle. '
        'Eia ergo, Advocata nostra, illos tuos misericordes oculos ad nos converte. '
        'Et Iesum, benedictum fructum ventris tui, nobis post hoc exsilium ostende. '
        'O clemens, o pia, o dulcis Virgo Maria.',
    translation: LocalizedText({
      'es': 'Dios te salve, Reina y Madre de misericordia, vida, dulzura y esperanza nuestra. A ti clamamos los desterrados hijos de Eva; a ti suspiramos, gimiendo y llorando en este valle de lágrimas. Vuelve a nosotros esos tus ojos misericordiosos y, después de este destierro, muéstranos a Jesús, fruto bendito de tu vientre. ¡Oh clementísima, oh piadosa, oh dulce Virgen María!',
      'en': 'Hail, holy Queen, Mother of mercy, our life, our sweetness and our hope. To thee do we cry, poor banished children of Eve; to thee do we send up our sighs, mourning and weeping in this valley of tears. Turn then, most gracious advocate, thine eyes of mercy toward us; and after this our exile show unto us the blessed fruit of thy womb, Jesus. O clement, O loving, O sweet Virgin Mary.',
      'de': 'Sei gegrüßt, o Königin, Mutter der Barmherzigkeit, unser Leben, unsere Wonne und unsere Hoffnung, sei gegrüßt. Zu dir rufen wir verbannte Kinder Evas; zu dir seufzen wir trauernd und weinend in diesem Tal der Tränen. Wohlan denn, unsere Fürsprecherin, wende deine barmherzigen Augen uns zu, und nach diesem Elend zeige uns Jesus, die gebenedeite Frucht deines Leibes. O gütige, o milde, o süße Jungfrau Maria.',
      'fr': 'Salut, ô Reine, Mère de miséricorde, notre vie, notre douceur et notre espérance, salut. Enfants exilés d’Ève, nous crions vers vous ; vers vous nous soupirons, gémissant et pleurant dans cette vallée de larmes. Ô vous, notre avocate, tournez vers nous vos regards miséricordieux ; et après cet exil, montrez-nous Jésus, le fruit béni de vos entrailles. Ô clémente, ô douce, ô pieuse Vierge Marie.',
      'it': 'Salve, o Regina, madre di misericordia; vita, dolcezza e speranza nostra, salve. A te ricorriamo, esuli figli di Eva; a te sospiriamo, gementi e piangenti in questa valle di lacrime. Orsù dunque, avvocata nostra, rivolgi a noi gli occhi tuoi misericordiosi. E mostraci, dopo questo esilio, Gesù, il frutto benedetto del tuo seno. O clemente, o pia, o dolce Vergine Maria.',
      'zh': '万福母后,仁慈的母亲,我们的生命、甘饴和希望。厄娃子孙,在此尘世向你哀呼;在这涕泣之谷,向你叹息哭求。我们的主保,求你回顾,怜视我们。一旦流亡期满,使我们得见你的圣子,万民赞颂的耶稣。宽仁的、慈悲的、甘饴的童贞玛利亚。',
    }),
    meditationNote: LocalizedText({
      'es': 'La oración de cierre devuelve al orante de la contemplación al mundo, pero de pie y con la mano de la Madre en el hombro.',
      'en': 'The closing prayer returns the pray-er from contemplation to the world, but on their feet and with the Mother\'s hand on their shoulder.',
      'de': 'Das Schlussgebet bringt den Betenden aus der Betrachtung in die Welt zurück, aber auf seinen Füßen und mit der Hand der Mutter auf seiner Schulter.',
      'fr': 'La prière de clôture ramène celui qui prie de la contemplation vers le monde, mais debout, et avec la main de la Mère sur son épaule.',
      'it': 'La preghiera di chiusura riporta chi prega dalla contemplazione al mondo, ma in piedi e con la mano della Madre sulla spalla.',
      'zh': '结尾的祷文将祈祷者从默观带回世界,但让他站立着,肩上有圣母的手扶持。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  const PrayerContent(
    id: 'kyrie_eleison',
    title: LocalizedText({
      'es': 'Kyrie Eleison',
      'en': 'Kyrie Eleison',
      'de': 'Kyrie Eleison',
      'fr': 'Kyrie Eleison',
      'it': 'Kyrie Eleison',
      'zh': 'Kyrie Eleison',
    }),
    originalScript: 'Κύριε ἐλέησον, Χριστὲ ἐλέησον, Κύριε ἐλέησον',
    transliteration: 'Kýrie eléison, Christé eléison, Kýrie eléison',
    translation: LocalizedText({
      'es': 'Señor, ten piedad; Cristo, ten piedad; Señor, ten piedad.',
      'en': 'Lord, have mercy; Christ, have mercy; Lord, have mercy.',
      'de': 'Herr, erbarme dich; Christus, erbarme dich; Herr, erbarme dich.',
      'fr': 'Seigneur, aie pitié ; Christ, aie pitié ; Seigneur, aie pitié.',
      'it': 'Signore, pietà; Cristo, pietà; Signore, pietà.',
      'zh': '上主,求你垂怜;基督,求你垂怜;上主,求你垂怜。',
    }),
    meditationNote: LocalizedText({
      'es': 'La fórmula más antigua de la liturgia cristiana y el descanso del chotki: aquí no se pide nada concreto, solo se reconoce la propia indigencia.',
      'en': 'The oldest formula of the Christian liturgy and the resting point of the chotki: nothing specific is asked here, only one\'s own neediness acknowledged.',
      'de': 'Die älteste Formel der christlichen Liturgie und der Ruhepunkt des Chotki: Hier wird nichts Bestimmtes erbeten, nur die eigene Bedürftigkeit anerkannt.',
      'fr': 'La plus ancienne formule de la liturgie chrétienne et le point de repos du tchotki : ici, on ne demande rien de précis, on reconnaît seulement son propre dénuement.',
      'it': 'La formula più antica della liturgia cristiana e il punto di riposo del chotki: qui non si chiede nulla di specifico, si riconosce soltanto la propria indigenza.',
      'zh': '这是基督教礼仪最古老的祷词,也是 chotki 的安息点:这里不求任何具体的事,只承认自己的贫乏。',
    }),
    originalScriptLanguage: ScriptSystem.greek,
  ),
  const PrayerContent(
    id: 'jesus_prayer_greek',
    title: LocalizedText({
      'es': 'Oración de Jesús',
      'en': 'Jesus Prayer',
      'de': 'Jesusgebet',
      'fr': 'Prière de Jésus',
      'it': 'Preghiera di Gesù',
      'zh': '耶稣祷文',
    }),
    originalScript:
        'Κύριε Ἰησοῦ Χριστέ, Υἱὲ τοῦ Θεοῦ, ἐλέησόν με τὸν ἁμαρτωλόν',
    transliteration:
        'Kýrie Iēsoû Christé, Huiè toû Theoû, eléēsón me tòn hamartōlón',
    translation: LocalizedText({
      'es':
          'Señor Jesucristo, Hijo de Dios, ten piedad de mí, que soy pecador.',
      'en': 'Lord Jesus Christ, Son of God, have mercy on me, a sinner.',
      'de': 'Herr Jesus Christus, Sohn Gottes, erbarme dich meiner, eines Sünders.',
      'fr': 'Seigneur Jésus-Christ, Fils de Dieu, aie pitié de moi, pécheur.',
      'it': 'Signore Gesù Cristo, Figlio di Dio, abbi pietà di me peccatore.',
      'zh': '主耶稣基督,天主之子,怜悯我这个罪人',
    }),
    meditationNote: LocalizedText({
      'es': 'En el monte Athos la oración migra de la boca a la mente y de la mente al corazón, donde se vuelve continua y prescinde de las palabras. Los nudos del chotki solo acompañan ese descenso.',
      'en': 'On Mount Athos the prayer migrates from the lips to the mind and from the mind into the heart, where it becomes continuous and does without words. The knots of the chotki merely accompany that descent.',
      'de': 'Auf dem Berg Athos wandert das Gebet von den Lippen in den Geist und vom Geist ins Herz, wo es unaufhörlich wird und ohne Worte auskommt. Die Knoten des Chotki begleiten lediglich diesen Abstieg.',
      'fr': 'Sur le mont Athos, la prière migre des lèvres à l’esprit et de l’esprit au cœur, où elle devient continuelle et se passe de paroles. Les nœuds du tchotki accompagnent seulement cette descente.',
      'it': 'Sul Monte Athos la preghiera migra dalle labbra alla mente e dalla mente nel cuore, dove diventa continua e fa a meno delle parole. I nodi del chotki accompagnano soltanto quella discesa.',
      'zh': '在阿陀斯山上,这祷文从唇间迁移到心智,再从心智进入心灵,在那里变得不间断,不再需要言语。chotki 的绳结只是陪伴这一沉降。',
    }),
    originalScriptLanguage: ScriptSystem.greek,
  ),
  ..._rosaryMysteries(),
];

// -----------------------------------------------------------------------------
// Prayer content — the 20 Rosary mysteries
// -----------------------------------------------------------------------------

List<PrayerContent> _rosaryMysteries() => const <PrayerContent>[
  // --- Joyful -------------------------------------------------------------
  PrayerContent(
    id: 'mystery_joyful_1',
    title: LocalizedText({
      'es': 'La Anunciación',
      'en': 'The Annunciation',
      'de': 'Die Verkündigung',
      'fr': 'L’Annonciation',
      'it': 'L’Annunciazione',
      'zh': '天使报喜',
    }),
    originalScript: 'Annuntiatio',
    translation: LocalizedText({
      'es': 'El ángel Gabriel anuncia a María que dará a luz al Hijo del Altísimo, y ella responde: hágase en mí según tu palabra.',
      'en': 'The angel Gabriel announces to Mary that she will bear the Son of the Most High, and she answers: let it be done unto me according to thy word.',
      'de': 'Der Engel Gabriel verkündet Maria, dass sie den Sohn des Höchsten gebären wird, und sie antwortet: Mir geschehe nach deinem Wort.',
      'fr': 'L’ange Gabriel annonce à Marie qu’elle enfantera le Fils du Très-Haut, et elle répond : qu’il me soit fait selon ta parole.',
      'it': 'L’angelo Gabriele annuncia a Maria che darà alla luce il Figlio dell’Altissimo, e lei risponde: avvenga per me secondo la tua parola.',
      'zh': '天使加俾额尔向玛利亚宣告,她将生下至高者的儿子,她回答:愿照你的话成就于我。',
    }),
    meditationNote: LocalizedText({
      'es': 'Contempla la escucha antes del sí. Toda vocación empieza por dejar entrar una palabra que no habíamos pedido.',
      'en': 'Contemplate the listening before the yes. Every vocation begins by letting in a word we never asked for.',
      'de': 'Betrachte das Hören vor dem Ja. Jede Berufung beginnt damit, ein Wort hereinzulassen, um das wir nie gebeten haben.',
      'fr': 'Contemple l’écoute avant le oui. Toute vocation commence par laisser entrer une parole que nous n’avions pas demandée.',
      'it': 'Contempla l’ascolto prima del sì. Ogni vocazione comincia lasciando entrare una parola che non avevamo chiesto.',
      'zh': '默观那声「是」之前的聆听。每一种圣召,都始于让一句从未求过的话进入心中。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_joyful_2',
    title: LocalizedText({
      'es': 'La Visitación',
      'en': 'The Visitation',
      'de': 'Die Heimsuchung',
      'fr': 'La Visitation',
      'it': 'La Visitazione',
      'zh': '圣母访亲',
    }),
    originalScript: 'Visitatio',
    translation: LocalizedText({
      'es': 'María visita a su prima Isabel y, al saludarse, el niño salta en el vientre de Isabel y ambas prorrumpen en bendiciones.',
      'en': 'Mary visits her cousin Elizabeth, and at their greeting the child leaps in Elizabeth\'s womb and both women break into blessing.',
      'de': 'Maria besucht ihre Verwandte Elisabet, und bei ihrer Begrüßung hüpft das Kind im Leib der Elisabet, und beide Frauen brechen in Segen aus.',
      'fr': 'Marie rend visite à sa cousine Élisabeth et, à leur salutation, l’enfant tressaille dans le sein d’Élisabeth et les deux femmes éclatent en bénédictions.',
      'it': 'Maria visita sua cugina Elisabetta e, al loro saluto, il bambino sussulta nel grembo di Elisabetta ed entrambe prorompono in benedizioni.',
      'zh': '玛利亚探访她的表姐依撒伯尔,两人相见问候时,胎儿在依撒伯尔腹中欢跃,两位妇女都迸发出祝福。',
    }),
    meditationNote: LocalizedText({
      'es': 'La alegría que no se guarda se vuelve servicio. María camina por la montaña para llevar lo que ha recibido.',
      'en': 'Joy that is not hoarded turns into service. Mary walks into the hill country to carry what she has received.',
      'de': 'Freude, die nicht gehortet wird, wird zu Dienst. Maria geht in das Bergland, um zu tragen, was sie empfangen hat.',
      'fr': 'La joie qui n’est pas thésaurisée se change en service. Marie marche vers la montagne pour porter ce qu’elle a reçu.',
      'it': 'La gioia che non viene tesaurizzata si trasforma in servizio. Maria cammina verso la regione montuosa per portare ciò che ha ricevuto.',
      'zh': '不被囤积的喜乐会转化为服务。玛利亚走进山地,去传递她所领受的。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_joyful_3',
    title: LocalizedText({
      'es': 'La Natividad',
      'en': 'The Nativity',
      'de': 'Die Geburt',
      'fr': 'La Nativité',
      'it': 'La Natività',
      'zh': '耶稣诞生',
    }),
    originalScript: 'Nativitas',
    translation: LocalizedText({
      'es': 'Jesús nace en Belén y es recostado en un pesebre, porque no había lugar para ellos en la posada.',
      'en': 'Jesus is born in Bethlehem and laid in a manger, because there was no room for them in the inn.',
      'de': 'Jesus wird in Betlehem geboren und in eine Krippe gelegt, weil in der Herberge kein Platz für sie war.',
      'fr': 'Jésus naît à Bethléem et est couché dans une mangeoire, parce qu’il n’y avait pas de place pour eux dans l’hôtellerie.',
      'it': 'Gesù nasce a Betlemme ed è deposto in una mangiatoia, perché non c’era posto per loro nell’alloggio.',
      'zh': '耶稣诞生在白冷,被安放在马槽里,因为客栈里没有他们的地方。',
    }),
    meditationNote: LocalizedText({
      'es': 'Dios elige la estrechez como cuna. Contempla la pobreza como lugar donde algo infinito cabe.',
      'en': 'God chooses narrowness as a cradle. Contemplate poverty as the place where something infinite fits.',
      'de': 'Gott wählt die Enge als Wiege. Betrachte die Armut als den Ort, an dem etwas Unendliches Platz findet.',
      'fr': 'Dieu choisit l’étroitesse pour berceau. Contemple la pauvreté comme le lieu où quelque chose d’infini peut tenir.',
      'it': 'Dio sceglie la strettezza come culla. Contempla la povertà come il luogo in cui qualcosa di infinito trova posto.',
      'zh': '天主选择狭窄作为摇篮。默观贫穷:那是无限得以容身之处。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_joyful_4',
    title: LocalizedText({
      'es': 'La Presentación',
      'en': 'The Presentation',
      'de': 'Die Darstellung im Tempel',
      'fr': 'La Présentation au Temple',
      'it': 'La Presentazione al Tempio',
      'zh': '献耶稣于圣殿',
    }),
    originalScript: 'Praesentatio in Templo',
    translation: LocalizedText({
      'es': 'María y José presentan al Niño en el Templo, donde Simeón lo reconoce como luz de las naciones.',
      'en': 'Mary and Joseph present the Child in the Temple, where Simeon recognises him as a light for the nations.',
      'de': 'Maria und Josef bringen das Kind in den Tempel, wo Simeon es als Licht für die Völker erkennt.',
      'fr': 'Marie et Joseph présentent l’Enfant au Temple, où Syméon le reconnaît comme la lumière des nations.',
      'it': 'Maria e Giuseppe presentano il Bambino al Tempio, dove Simeone lo riconosce come luce per le nazioni.',
      'zh': '玛利亚和若瑟将孩子奉献于圣殿,西默盎在那里认出祂是照耀万民的光。',
    }),
    meditationNote: LocalizedText({
      'es': 'Ofrecer es dejar de poseer. Simeón esperó toda una vida para ver lo que ahora sostiene en brazos.',
      'en': 'To offer is to stop possessing. Simeon waited a lifetime to see what he now holds in his arms.',
      'de': 'Darbringen heißt aufhören zu besitzen. Simeon wartete ein Leben lang darauf, zu sehen, was er nun in seinen Armen hält.',
      'fr': 'Offrir, c’est cesser de posséder. Syméon a attendu toute une vie pour voir ce qu’il tient maintenant dans ses bras.',
      'it': 'Offrire è smettere di possedere. Simeone ha atteso una vita intera per vedere ciò che ora tiene tra le braccia.',
      'zh': '奉献就是停止占有。西默盎等待了一生,才见到如今抱在怀中的这一位。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_joyful_5',
    title: LocalizedText({
      'es': 'El Hallazgo en el Templo',
      'en': 'The Finding in the Temple',
      'de': 'Die Auffindung im Tempel',
      'fr': 'Le Recouvrement au Temple',
      'it': 'Il Ritrovamento al Tempio',
      'zh': '在圣殿中寻回耶稣',
    }),
    originalScript: 'Inventio in Templo',
    translation: LocalizedText({
      'es': 'Tras tres días de búsqueda, María y José encuentran a Jesús en el Templo, sentado entre los doctores.',
      'en': 'After three days of searching, Mary and Joseph find Jesus in the Temple, sitting among the teachers.',
      'de': 'Nach drei Tagen der Suche finden Maria und Josef Jesus im Tempel, wie er unter den Lehrern sitzt.',
      'fr': 'Après trois jours de recherche, Marie et Joseph retrouvent Jésus au Temple, assis au milieu des docteurs.',
      'it': 'Dopo tre giorni di ricerca, Maria e Giuseppe trovano Gesù nel Tempio, seduto in mezzo ai maestri.',
      'zh': '寻找三天之后,玛利亚和若瑟在圣殿里找到耶稣,祂正坐在经师中间。',
    }),
    meditationNote: LocalizedText({
      'es': 'La ansiedad de la búsqueda es parte del camino. La pérdida también educa a quien ama.',
      'en': 'The anxiety of the search is part of the road. Losing also educates the one who loves.',
      'de': 'Die Angst der Suche gehört zum Weg. Auch das Verlieren erzieht den, der liebt.',
      'fr': 'L’angoisse de la recherche fait partie du chemin. Perdre éduque aussi celui qui aime.',
      'it': 'L’ansia della ricerca fa parte della strada. Anche perdere educa chi ama.',
      'zh': '寻找的焦虑是道路的一部分。失去也教育着那爱的人。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),

  // --- Sorrowful ----------------------------------------------------------
  PrayerContent(
    id: 'mystery_sorrowful_1',
    title: LocalizedText({
      'es': 'La Agonía en el Huerto',
      'en': 'The Agony in the Garden',
      'de': 'Das Gebet am Ölberg',
      'fr': 'L’Agonie au jardin des Oliviers',
      'it': 'L’Agonia nel Getsemani',
      'zh': '山园祈祷',
    }),
    originalScript: 'Agonia in Horto',
    translation: LocalizedText({
      'es': 'Jesús ora en Getsemaní presa de angustia, y su sudor se vuelve como gotas de sangre que caen a la tierra.',
      'en': 'Jesus prays in Gethsemane in anguish, and his sweat becomes like drops of blood falling to the ground.',
      'de': 'Jesus betet in Getsemani in Angst, und sein Schweiß wird wie Blutstropfen, die zur Erde fallen.',
      'fr': 'Jésus prie à Gethsémani dans l’angoisse, et sa sueur devient comme des gouttes de sang qui tombent à terre.',
      'it': 'Gesù prega nel Getsemani nell’angoscia, e il suo sudore diventa come gocce di sangue che cadono a terra.',
      'zh': '耶稣在革责玛尼山园中忧闷祈祷,祂的汗如同血滴落在地上。',
    }),
    meditationNote: LocalizedText({
      'es': 'Contempla la voluntad que se rinde sin dejar de temblar. El miedo no es lo contrario de la entrega.',
      'en': 'Contemplate a will that surrenders without ceasing to tremble. Fear is not the opposite of surrender.',
      'de': 'Betrachte einen Willen, der sich hingibt, ohne aufzuhören zu zittern. Angst ist nicht das Gegenteil von Hingabe.',
      'fr': 'Contemple une volonté qui se livre sans cesser de trembler. La peur n’est pas le contraire de l’abandon.',
      'it': 'Contempla una volontà che si arrende senza smettere di tremare. La paura non è il contrario della resa.',
      'zh': '默观那在颤抖中依然顺服的意志。恐惧不是顺服的反面。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_sorrowful_2',
    title: LocalizedText({
      'es': 'La Flagelación',
      'en': 'The Scourging at the Pillar',
      'de': 'Die Geißelung',
      'fr': 'La Flagellation',
      'it': 'La Flagellazione',
      'zh': '耶稣受鞭打',
    }),
    originalScript: 'Flagellatio',
    translation: LocalizedText({
      'es': 'Jesús es atado a la columna y azotado por orden de Pilato.',
      'en': 'Jesus is bound to the pillar and scourged at the order of Pilate.',
      'de': 'Jesus wird an die Säule gebunden und auf Befehl des Pilatus gegeißelt.',
      'fr': 'Jésus est lié à la colonne et flagellé sur l’ordre de Pilate.',
      'it': 'Gesù è legato alla colonna e flagellato per ordine di Pilato.',
      'zh': '耶稣被绑在柱子上,奉比拉多的命令受鞭打。',
    }),
    meditationNote: LocalizedText({
      'es': 'El cuerpo importa. Aquí la devoción contempla el dolor físico sin adornos, tal como ocurre.',
      'en': 'The body matters. Here devotion contemplates physical pain without adornment, exactly as it happens.',
      'de': 'Der Körper zählt. Hier betrachtet die Andacht körperlichen Schmerz ohne Schmuck, genau so, wie er geschieht.',
      'fr': 'Le corps compte. Ici, la dévotion contemple la douleur physique sans ornements, exactement telle qu’elle advient.',
      'it': 'Il corpo conta. Qui la devozione contempla il dolore fisico senza ornamenti, esattamente come accade.',
      'zh': '身体是重要的。在这里,敬礼默观毫无修饰的肉体痛苦,正如它所发生的那样。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_sorrowful_3',
    title: LocalizedText({
      'es': 'La Coronación de Espinas',
      'en': 'The Crowning with Thorns',
      'de': 'Die Dornenkrönung',
      'fr': 'Le Couronnement d’épines',
      'it': 'La Coronazione di spine',
      'zh': '荆棘冠冕',
    }),
    originalScript: 'Coronatio Spinis',
    translation: LocalizedText({
      'es': 'Los soldados tejen una corona de espinas, la colocan sobre su cabeza y se burlan llamándolo rey.',
      'en': 'The soldiers weave a crown of thorns, place it on his head and mock him, calling him king.',
      'de': 'Die Soldaten flechten eine Dornenkrone, setzen sie ihm auf den Kopf und verspotten ihn, indem sie ihn König nennen.',
      'fr': 'Les soldats tressent une couronne d’épines, la posent sur sa tête et se moquent de lui en l’appelant roi.',
      'it': 'I soldati intrecciano una corona di spine, gliela pongono sul capo e lo deridono chiamandolo re.',
      'zh': '兵士编了一个荆棘冠,戴在祂头上,戏弄祂,称祂为王。',
    }),
    meditationNote: LocalizedText({
      'es': 'La burla convierte el poder en caricatura. Contempla al rey que no se defiende.',
      'en': 'Mockery turns power into caricature. Contemplate the king who offers no defence.',
      'de': 'Spott macht Macht zur Karikatur. Betrachte den König, der sich nicht verteidigt.',
      'fr': 'La moquerie change le pouvoir en caricature. Contemple le roi qui ne se défend pas.',
      'it': 'La derisione trasforma il potere in caricatura. Contempla il re che non oppone difesa.',
      'zh': '嘲弄把权力变成了漫画。默观那位不为自己辩护的君王。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_sorrowful_4',
    title: LocalizedText({
      'es': 'El Camino del Calvario',
      'en': 'The Carrying of the Cross',
      'de': 'Die Kreuztragung',
      'fr': 'Le Portement de la Croix',
      'it': 'Il Trasporto della Croce',
      'zh': '背负十字架',
    }),
    originalScript: 'Via Crucis',
    translation: LocalizedText({
      'es': 'Jesús carga con la cruz hacia el Gólgota y cae, se levanta y sigue, acompañado por Simón de Cirene.',
      'en': 'Jesus carries the cross toward Golgotha and falls, rises and goes on, accompanied by Simon of Cyrene.',
      'de': 'Jesus trägt das Kreuz nach Golgota und fällt, steht auf und geht weiter, begleitet von Simon von Kyrene.',
      'fr': 'Jésus porte la croix vers le Golgotha ; il tombe, se relève et continue, accompagné de Simon de Cyrène.',
      'it': 'Gesù porta la croce verso il Golgota e cade, si rialza e prosegue, accompagnato da Simone di Cirene.',
      'zh': '耶稣背着十字架走向哥耳哥达,跌倒、起身、继续前行,有基勒乃人西满陪伴。',
    }),
    meditationNote: LocalizedText({
      'es': 'El peso compartido es más ligero y sigue siendo el mismo peso. Acepta la ayuda ajena.',
      'en': 'A shared weight is lighter and remains the same weight. Accept the help of others.',
      'de': 'Ein geteiltes Gewicht ist leichter und bleibt dasselbe Gewicht. Nimm die Hilfe anderer an.',
      'fr': 'Un poids partagé est plus léger tout en restant le même poids. Accepte l’aide des autres.',
      'it': 'Un peso condiviso è più leggero e resta lo stesso peso. Accetta l’aiuto degli altri.',
      'zh': '分担的重量更轻,却仍是同样的重量。接受他人的帮助。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_sorrowful_5',
    title: LocalizedText({
      'es': 'La Crucifixión',
      'en': 'The Crucifixion',
      'de': 'Die Kreuzigung',
      'fr': 'La Crucifixion',
      'it': 'La Crocifissione',
      'zh': '耶稣受钉',
    }),
    originalScript: 'Crucifixio',
    translation: LocalizedText({
      'es': 'Jesús es crucificado en el Gólgota, junto a dos ladrones, y entrega el espíritu encomendando todo al Padre.',
      'en': 'Jesus is crucified at Golgotha between two thieves, and gives up his spirit, entrusting everything to the Father.',
      'de': 'Jesus wird auf Golgota zwischen zwei Räubern gekreuzigt und gibt seinen Geist auf, indem er alles dem Vater anvertraut.',
      'fr': 'Jésus est crucifié au Golgotha entre deux larrons, et il remet son esprit en confiant tout au Père.',
      'it': 'Gesù è crocifisso sul Golgota tra due ladroni e rende lo spirito, affidando tutto al Padre.',
      'zh': '耶稣在哥耳哥达被钉在十字架上,夹在两个强盗之间,祂将一切交托于父,交付了自己的神魂。',
    }),
    meditationNote: LocalizedText({
      'es': 'El centro del Rosario es un fracaso visible. Contempla ahí, y no en el triunfo, la medida del amor.',
      'en': 'The centre of the Rosary is a visible failure. Contemplate the measure of love there, and not in triumph.',
      'de': 'Die Mitte des Rosenkranzes ist ein sichtbares Scheitern. Betrachte das Maß der Liebe dort, und nicht im Triumph.',
      'fr': 'Le centre du Rosaire est un échec visible. Contemple là, et non dans le triomphe, la mesure de l’amour.',
      'it': 'Il centro del Rosario è un fallimento visibile. Contempla lì, e non nel trionfo, la misura dell’amore.',
      'zh': '玫瑰经的中心是一次显而易见的失败。在那里、而非在凯旋中,默观爱的尺度。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),

  // --- Glorious -----------------------------------------------------------
  PrayerContent(
    id: 'mystery_glorious_1',
    title: LocalizedText({
      'es': 'La Resurrección',
      'en': 'The Resurrection',
      'de': 'Die Auferstehung',
      'fr': 'La Résurrection',
      'it': 'La Risurrezione',
      'zh': '耶稣复活',
    }),
    originalScript: 'Resurrectio',
    translation: LocalizedText({
      'es': 'Al tercer día Jesús resucita de entre los muertos, y la piedra del sepulcro ha sido corrida.',
      'en': 'On the third day Jesus rises from the dead, and the stone of the tomb has been rolled away.',
      'de': 'Am dritten Tag steht Jesus von den Toten auf, und der Stein des Grabes ist weggerollt.',
      'fr': 'Le troisième jour, Jésus ressuscite d’entre les morts, et la pierre du tombeau a été roulée.',
      'it': 'Il terzo giorno Gesù risorge dai morti, e la pietra del sepolcro è stata rotolata via.',
      'zh': '第三天,耶稣从死者中复活,坟墓的石头已被滚开。',
    }),
    meditationNote: LocalizedText({
      'es': 'La muerte no tiene la última palabra. Contempla la novedad que irrumpe donde todo estaba cerrado.',
      'en': 'Death does not have the last word. Contemplate the newness that breaks in where everything was sealed.',
      'de': 'Der Tod hat nicht das letzte Wort. Betrachte das Neue, das dort einbricht, wo alles versiegelt war.',
      'fr': 'La mort n’a pas le dernier mot. Contemple la nouveauté qui fait irruption là où tout était scellé.',
      'it': 'La morte non ha l’ultima parola. Contempla la novità che irrompe dove tutto era sigillato.',
      'zh': '死亡没有最后的话语权。默观那在一切都被封死之处闯入的新意。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_glorious_2',
    title: LocalizedText({
      'es': 'La Ascensión',
      'en': 'The Ascension',
      'de': 'Die Himmelfahrt',
      'fr': 'L’Ascension',
      'it': 'L’Ascensione',
      'zh': '耶稣升天',
    }),
    originalScript: 'Ascensio',
    translation: LocalizedText({
      'es': 'Cuarenta días después, Jesús asciende al cielo ante sus discípulos y les envía a anunciar el Evangelio.',
      'en': 'Forty days later Jesus ascends into heaven before his disciples and sends them out to proclaim the Gospel.',
      'de': 'Vierzig Tage später fährt Jesus vor seinen Jüngern in den Himmel auf und sendet sie aus, das Evangelium zu verkünden.',
      'fr': 'Quarante jours plus tard, Jésus monte au ciel devant ses disciples et les envoie annoncer l’Évangile.',
      'it': 'Quaranta giorni dopo Gesù ascende al cielo davanti ai suoi discepoli e li manda ad annunciare il Vangelo.',
      'zh': '四十天后,耶稣在门徒面前升天,并派遣他们去宣讲福音。',
    }),
    meditationNote: LocalizedText({
      'es': 'Irse también es un modo de quedarse, si se deja una misión. Contempla la despedida que empodera.',
      'en': 'Leaving is also a way of staying, when a mission is left behind. Contemplate the farewell that empowers.',
      'de': 'Weggehen ist auch eine Weise zu bleiben, wenn eine Sendung zurückbleibt. Betrachte den Abschied, der ermächtigt.',
      'fr': 'Partir est aussi une manière de rester, quand on laisse une mission derrière soi. Contemple l’adieu qui rend capable.',
      'it': 'Partire è anche un modo di restare, quando si lascia dietro di sé una missione. Contempla l’addio che rende capaci.',
      'zh': '离开也是一种留下,当留下一项使命时。默观那赋予人能力的告别。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_glorious_3',
    title: LocalizedText({
      'es': 'La Venida del Espíritu Santo',
      'en': 'The Descent of the Holy Spirit',
      'de': 'Die Herabkunft des Heiligen Geistes',
      'fr': 'La Descente du Saint-Esprit',
      'it': 'La Discesa dello Spirito Santo',
      'zh': '圣神降临',
    }),
    originalScript: 'Descensus Spiritus Sancti',
    translation: LocalizedText({
      'es': 'Reunidos en Pentecostés, los discípulos reciben el Espíritu Santo en forma de lenguas de fuego.',
      'en': 'Gathered at Pentecost, the disciples receive the Holy Spirit in the form of tongues of fire.',
      'de': 'Zu Pfingsten versammelt, empfangen die Jünger den Heiligen Geist in Gestalt von Feuerzungen.',
      'fr': 'Réunis à la Pentecôte, les disciples reçoivent le Saint-Esprit sous la forme de langues de feu.',
      'it': 'Riuniti a Pentecoste, i discepoli ricevono lo Spirito Santo in forma di lingue di fuoco.',
      'zh': '五旬节那天,门徒聚集在一起,以火舌的形状领受了圣神。',
    }),
    meditationNote: LocalizedText({
      'es': 'El miedo se vuelve palabra. Contempla a quien habla sin audiencia y con fuego.',
      'en': 'Fear becomes speech. Contemplate the one who speaks without an audience and with fire.',
      'de': 'Angst wird zu Sprache. Betrachte den, der ohne Publikum und mit Feuer spricht.',
      'fr': 'La peur devient parole. Contemple celui qui parle sans public et avec du feu.',
      'it': 'La paura diventa parola. Contempla colui che parla senza pubblico e con il fuoco.',
      'zh': '恐惧变成了言语。默观那位没有听众、却带着火说话的人。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_glorious_4',
    title: LocalizedText({
      'es': 'La Asunción',
      'en': 'The Assumption',
      'de': 'Die Aufnahme Mariens in den Himmel',
      'fr': 'L’Assomption',
      'it': 'L’Assunzione',
      'zh': '圣母蒙召升天',
    }),
    originalScript: 'Assumptio Beatae Mariae Virginis',
    translation: LocalizedText({
      'es': 'Terminado el curso de su vida terrena, María es elevada en cuerpo y alma a la gloria del cielo.',
      'en': 'Her earthly life completed, Mary is taken up body and soul into the glory of heaven.',
      'de': 'Nach Vollendung ihres Erdenlebens wird Maria mit Leib und Seele in die Herrlichkeit des Himmels aufgenommen.',
      'fr': 'Au terme de sa vie terrestre, Marie est élevée corps et âme dans la gloire du ciel.',
      'it': 'Compiuta la sua vita terrena, Maria è assunta in corpo e anima nella gloria del cielo.',
      'zh': '玛利亚完成了尘世的生命,连灵带肉被提升到天国的光荣中。',
    }),
    meditationNote: LocalizedText({
      'es': 'El cuerpo que sostuvo al mundo es sostenido. La materia no es desechable.',
      'en': 'The body that held the world is held. Matter is not disposable.',
      'de': 'Der Leib, der die Welt hielt, wird gehalten. Materie ist nicht wegwerfbar.',
      'fr': 'Le corps qui a porté le monde est porté. La matière n’est pas jetable.',
      'it': 'Il corpo che ha tenuto il mondo è tenuto. La materia non è usa e getta.',
      'zh': '曾承载世界的身体被承载了。物质不是用完即弃的。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_glorious_5',
    title: LocalizedText({
      'es': 'La Coronación de María',
      'en': 'The Coronation of Mary',
      'de': 'Die Krönung Mariens',
      'fr': 'Le Couronnement de Marie',
      'it': 'La Coronazione di Maria',
      'zh': '圣母加冕为后',
    }),
    originalScript: 'Coronatio Mariae',
    translation: LocalizedText({
      'es':
          'María es coronada Reina del cielo y de la tierra, junto a su Hijo.',
      'en': 'Mary is crowned Queen of heaven and earth, beside her Son.',
      'de': 'Maria wird neben ihrem Sohn zur Königin des Himmels und der Erde gekrönt.',
      'fr': 'Marie est couronnée Reine du ciel et de la terre, auprès de son Fils.',
      'it': 'Maria è coronata Regina del cielo e della terra, accanto a suo Figlio.',
      'zh': '玛利亚在她的圣子身旁,被加冕为天地之后。',
    }),
    meditationNote: LocalizedText({
      'es': 'El Rosario termina en una mujer de pie y coronada: la humildad, al final, es la única que reina.',
      'en': 'The Rosary ends with a woman standing and crowned: humility, in the end, is the only thing that reigns.',
      'de': 'Der Rosenkranz endet mit einer Frau, die steht und gekrönt ist: Demut ist am Ende das Einzige, was herrscht.',
      'fr': 'Le Rosaire se termine par une femme debout et couronnée : l’humilité, à la fin, est la seule chose qui règne.',
      'it': 'Il Rosario si conclude con una donna in piedi e coronata: l’umiltà, alla fine, è l’unica cosa che regna.',
      'zh': '玫瑰经以一位站立并加冕的女子作结:谦逊,到最后,是唯一为王的东西。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),

  // --- Luminous -----------------------------------------------------------
  PrayerContent(
    id: 'mystery_luminous_1',
    title: LocalizedText({
      'es': 'El Bautismo en el Jordán',
      'en': 'The Baptism in the Jordan',
      'de': 'Die Taufe im Jordan',
      'fr': 'Le Baptême dans le Jourdain',
      'it': 'Il Battesimo nel Giordano',
      'zh': '在约旦河受洗',
    }),
    originalScript: 'Baptismus in Iordane',
    translation: LocalizedText({
      'es': 'Jesús es bautizado por Juan en el Jordán y el cielo se abre: este es mi Hijo amado.',
      'en': 'Jesus is baptised by John in the Jordan and the heavens open: this is my beloved Son.',
      'de': 'Jesus wird von Johannes im Jordan getauft, und der Himmel öffnet sich: Dies ist mein geliebter Sohn.',
      'fr': 'Jésus est baptisé par Jean dans le Jourdain et les cieux s’ouvrent : celui-ci est mon Fils bien-aimé.',
      'it': 'Gesù è battezzato da Giovanni nel Giordano e i cieli si aprono: questi è il mio Figlio amato.',
      'zh': '耶稣由若翰在约旦河受洗,天开了:这是我的爱子。',
    }),
    meditationNote: LocalizedText({
      'es': 'El agua reconoce antes que la voz. Contempla el comienzo público de una vida escondida.',
      'en': 'The water recognises before the voice does. Contemplate the public beginning of a hidden life.',
      'de': 'Das Wasser erkennt, bevor die Stimme es tut. Betrachte den öffentlichen Anfang eines verborgenen Lebens.',
      'fr': 'L’eau reconnaît avant la voix. Contemple le commencement public d’une vie cachée.',
      'it': 'L’acqua riconosce prima della voce. Contempla l’inizio pubblico di una vita nascosta.',
      'zh': '水比声音更先认出祂。默观一段隐秘生命的公开开端。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_luminous_2',
    title: LocalizedText({
      'es': 'Las Bodas de Caná',
      'en': 'The Wedding at Cana',
      'de': 'Die Hochzeit zu Kana',
      'fr': 'Les Noces de Cana',
      'it': 'Le Nozze di Cana',
      'zh': '加纳婚宴',
    }),
    originalScript: 'Nuptiae in Cana Galilaeae',
    translation: LocalizedText({
      'es': 'En las bodas de Caná falta el vino, y a petición de su madre Jesús convierte el agua en vino.',
      'en': 'At the wedding of Cana the wine runs out, and at his mother\'s request Jesus turns water into wine.',
      'de': 'Bei der Hochzeit zu Kana geht der Wein aus, und auf die Bitte seiner Mutter hin verwandelt Jesus Wasser in Wein.',
      'fr': 'Aux noces de Cana, le vin vient à manquer et, à la demande de sa mère, Jésus change l’eau en vin.',
      'it': 'Alle nozze di Cana il vino viene a mancare e, su richiesta di sua madre, Gesù trasforma l’acqua in vino.',
      'zh': '在加纳的婚宴上酒喝完了,应祂母亲的请求,耶稣把水变成了酒。',
    }),
    meditationNote: LocalizedText({
      'es': 'Lo ordinario se vuelve abundante. Contempla la alegría como milagro doméstico.',
      'en': 'The ordinary becomes abundant. Contemplate joy as a domestic miracle.',
      'de': 'Das Gewöhnliche wird überreich. Betrachte Freude als häusliches Wunder.',
      'fr': 'L’ordinaire devient abondant. Contemple la joie comme un miracle domestique.',
      'it': 'L’ordinario diventa abbondante. Contempla la gioia come un miracolo domestico.',
      'zh': '平凡变得丰盛。默观喜乐:一个家庭中的奇迹。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_luminous_3',
    title: LocalizedText({
      'es': 'El Anuncio del Reino',
      'en': 'The Proclamation of the Kingdom',
      'de': 'Die Verkündigung des Reiches Gottes',
      'fr': 'L’Annonce du Royaume',
      'it': 'L’Annuncio del Regno',
      'zh': '宣讲天国',
    }),
    originalScript: 'Regnum Dei Annuntiatum',
    translation: LocalizedText({
      'es': 'Jesús recorre Galilea anunciando el Reino de Dios y llamando a la conversión.',
      'en': 'Jesus goes through Galilee proclaiming the Kingdom of God and calling for conversion.',
      'de': 'Jesus zieht durch Galiläa, verkündet das Reich Gottes und ruft zur Umkehr.',
      'fr': 'Jésus parcourt la Galilée en annonçant le Royaume de Dieu et en appelant à la conversion.',
      'it': 'Gesù percorre la Galilea annunciando il Regno di Dio e chiamando alla conversione.',
      'zh': '耶稣走遍加里肋亚,宣讲天主的国,呼唤人悔改。',
    }),
    meditationNote: LocalizedText({
      'es': 'El Reino no se impone: se anuncia y se acerca. Contempla una predicación sin escoltas.',
      'en': 'The Kingdom is not imposed: it is announced and drawn near. Contemplate a preaching without escorts.',
      'de': 'Das Reich wird nicht aufgezwungen: Es wird verkündet und nahegebracht. Betrachte eine Verkündigung ohne Begleitung.',
      'fr': 'Le Royaume ne s’impose pas : il s’annonce et s’approche. Contemple une prédication sans escorte.',
      'it': 'Il Regno non si impone: si annuncia e si avvicina. Contempla una predicazione senza scorte.',
      'zh': '天国不是强加的:它被宣讲、被拉近。默观一场没有护卫的宣讲。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_luminous_4',
    title: LocalizedText({
      'es': 'La Transfiguración',
      'en': 'The Transfiguration',
      'de': 'Die Verklärung',
      'fr': 'La Transfiguration',
      'it': 'La Trasfigurazione',
      'zh': '显圣容',
    }),
    originalScript: 'Transfiguratio',
    translation: LocalizedText({
      'es': 'En el monte Tabor el rostro de Jesús resplandece como el sol y sus vestidos se vuelven blancos como la luz.',
      'en': 'On Mount Tabor the face of Jesus shines like the sun and his garments become white as light.',
      'de': 'Auf dem Berg Tabor leuchtet das Antlitz Jesu wie die Sonne, und seine Kleider werden weiß wie das Licht.',
      'fr': 'Sur le mont Thabor, le visage de Jésus resplendit comme le soleil et ses vêtements deviennent blancs comme la lumière.',
      'it': 'Sul Monte Tabor il volto di Gesù risplende come il sole e le sue vesti diventano bianche come la luce.',
      'zh': '在大博尔山上,耶稣的面容发光如太阳,祂的衣服洁白如光。',
    }),
    meditationNote: LocalizedText({
      'es': 'La luz muestra brevemente lo que se sostiene siempre. Contempla el instante que sostiene la subida.',
      'en': 'The light briefly shows what always holds. Contemplate the instant that sustains the climb.',
      'de': 'Das Licht zeigt kurz, was immer trägt. Betrachte den Augenblick, der den Aufstieg stützt.',
      'fr': 'La lumière montre brièvement ce qui tient toujours. Contemple l’instant qui soutient la montée.',
      'it': 'La luce mostra brevemente ciò che regge sempre. Contempla l’istante che sostiene la salita.',
      'zh': '光短暂地显明那始终成立的。默观那支撑攀登的瞬间。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_luminous_5',
    title: LocalizedText({
      'es': 'La Institución de la Eucaristía',
      'en': 'The Institution of the Eucharist',
      'de': 'Die Einsetzung der Eucharistie',
      'fr': 'L’Institution de l’Eucharistie',
      'it': 'L’Istituzione dell’Eucaristia',
      'zh': '建立圣体圣事',
    }),
    originalScript: 'Eucharistia Instituta',
    translation: LocalizedText({
      'es': 'En la Última Cena Jesús se entrega bajo las especies del pan y del vino y lava los pies de sus discípulos.',
      'en': 'At the Last Supper Jesus gives himself under the forms of bread and wine and washes the feet of his disciples.',
      'de': 'Beim Letzten Abendmahl gibt sich Jesus unter den Gestalten von Brot und Wein hin und wäscht seinen Jüngern die Füße.',
      'fr': 'À la dernière Cène, Jésus se donne sous les espèces du pain et du vin et lave les pieds de ses disciples.',
      'it': 'Nell’Ultima Cena Gesù dona se stesso sotto le specie del pane e del vino e lava i piedi dei suoi discepoli.',
      'zh': '在最后晚餐中,耶稣在饼和酒的形下交付自己,并为门徒洗脚。',
    }),
    meditationNote: LocalizedText({
      'es': 'La víspera de la traición, el Maestro se arrodilla. Contempla el servicio que se adelanta al dolor.',
      'en': 'On the eve of betrayal, the Master kneels. Contemplate the service that comes before the suffering.',
      'de': 'Am Vorabend des Verrats kniet der Meister nieder. Betrachte den Dienst, der dem Leiden vorausgeht.',
      'fr': 'À la veille de la trahison, le Maître s’agenouille. Contemple le service qui précède la souffrance.',
      'it': 'Alla vigilia del tradimento, il Maestro si inginocchia. Contempla il servizio che precede la sofferenza.',
      'zh': '在被出卖的前夜,师傅跪了下来。默观那先于苦难的服务。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
];

// -----------------------------------------------------------------------------
// Prayer content — Islamic
// -----------------------------------------------------------------------------

List<PrayerContent> _islamicPrayers() => const <PrayerContent>[
  PrayerContent(
    id: 'bismillah',
    title: LocalizedText({
      'es': 'Bismillah',
      'en': 'Bismillah',
      'de': 'Bismillah',
      'fr': 'Bismillah',
      'it': 'Bismillah',
      'zh': 'Bismillah',
    }),
    originalScript: 'بِسْمِ ٱللَّٰهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
    transliteration: 'Bismillāhi r-raḥmāni r-raḥīm',
    translation: LocalizedText({
      'es': 'En el nombre de Dios, el Misericordioso, el Compasivo.',
      'en': 'In the name of God, the Most Merciful, the Most Compassionate.',
      'de': 'Im Namen Gottes, des Allerbarmers, des Barmherzigen.',
      'fr': 'Au nom de Dieu, le Tout Miséricordieux, le Très Miséricordieux.',
      'it': 'Nel nome di Dio, il Misericordioso, il Compassionevole.',
      'zh': '奉至仁至慈的真主之名。',
    }),
    meditationNote: LocalizedText({
      'es': 'Todo acto comienza nombrando la fuente. Antes de contar la primera cuenta, la intención ya está dicha.',
      'en': 'Every act begins by naming the source. Before the first bead is counted, the intention is already spoken.',
      'de': 'Jede Handlung beginnt damit, die Quelle zu benennen. Bevor die erste Perle gezählt wird, ist die Absicht schon ausgesprochen.',
      'fr': 'Tout acte commence en nommant la source. Avant que la première perle soit comptée, l’intention est déjà dite.',
      'it': 'Ogni atto comincia nominando la fonte. Prima che il primo grano sia contato, l’intenzione è già pronunciata.',
      'zh': '每一个行动都以呼唤源头开始。在数第一颗珠子之前,意图已经被说出。',
    }),
    originalScriptLanguage: ScriptSystem.arabic,
  ),
  PrayerContent(
    id: 'subhan_allah',
    title: LocalizedText({
      'es': 'SubhanAllah',
      'en': 'SubhanAllah',
      'de': 'SubhanAllah',
      'fr': 'SubhanAllah',
      'it': 'SubhanAllah',
      'zh': 'SubhanAllah',
    }),
    originalScript: 'سُبْحَانَ ٱللَّٰهِ',
    transliteration: 'Subḥān Allāh',
    translation: LocalizedText({
      'es': 'Gloria a Dios: libre de toda imperfección.',
      'en': 'Glory be to God: free of every imperfection.',
      'de': 'Preis sei Gott: frei von jeder Unvollkommenheit.',
      'fr': 'Gloire à Dieu : libre de toute imperfection.',
      'it': 'Gloria a Dio: libero da ogni imperfezione.',
      'zh': '荣耀归于真主:祂毫无瑕疵。',
    }),
    meditationNote: LocalizedText({
      'es': 'La primera fase libera la lengua de la queja. Treinta y tres veces se recuerda que la realidad no nos debe nada.',
      'en': 'The first phase frees the tongue from complaint. Thirty-three times one remembers that reality owes us nothing.',
      'de': 'Die erste Phase befreit die Zunge von der Klage. Dreiunddreißigmal erinnert man sich, dass die Wirklichkeit uns nichts schuldet.',
      'fr': 'La première phase libère la langue de la plainte. Trente-trois fois, on se souvient que la réalité ne nous doit rien.',
      'it': 'La prima fase libera la lingua dal lamento. Trentatré volte ci si ricorda che la realtà non ci deve nulla.',
      'zh': '第一阶段让舌头摆脱抱怨。三十三次,人记起:现实并不欠我们什么。',
    }),
    originalScriptLanguage: ScriptSystem.arabic,
  ),
  PrayerContent(
    id: 'alhamdulillah',
    title: LocalizedText({
      'es': 'Alhamdulillah',
      'en': 'Alhamdulillah',
      'de': 'Alhamdulillah',
      'fr': 'Alhamdulillah',
      'it': 'Alhamdulillah',
      'zh': 'Alhamdulillah',
    }),
    originalScript: 'ٱلْحَمْدُ لِلَّٰهِ',
    transliteration: 'Al-ḥamdu li-llāh',
    translation: LocalizedText({
      'es': 'Toda alabanza y toda gratitud pertenecen a Dios.',
      'en': 'All praise and all gratitude belong to God.',
      'de': 'Alles Lob und aller Dank gebühren Gott.',
      'fr': 'Toute louange et toute gratitude appartiennent à Dieu.',
      'it': 'Ogni lode e ogni gratitudine appartengono a Dio.',
      'zh': '一切赞颂与感恩都归于真主。',
    }),
    meditationNote: LocalizedText({
      'es': 'La segunda fase es la del agradecimiento, que no depende de que las cosas vayan bien. La cuenta divisoria marca el cambio de rumbo interior.',
      'en': 'The second phase is gratitude, which does not depend on things going well. The divider bead marks the change of inner direction.',
      'de': 'Die zweite Phase ist Dankbarkeit, die nicht davon abhängt, dass die Dinge gut laufen. Die Trennperle markiert den Wechsel der inneren Richtung.',
      'fr': 'La deuxième phase est celle de la gratitude, qui ne dépend pas de ce que les choses aillent bien. La perle de séparation marque le changement de direction intérieure.',
      'it': 'La seconda fase è la gratitudine, che non dipende dal fatto che le cose vadano bene. Il grano divisorio segna il cambio di direzione interiore.',
      'zh': '第二阶段是感恩,它不取决于事情是否顺利。隔珠标志着内心方向的转变。',
    }),
    originalScriptLanguage: ScriptSystem.arabic,
  ),
  PrayerContent(
    id: 'allahu_akbar',
    title: LocalizedText({
      'es': 'Allahu Akbar',
      'en': 'Allahu Akbar',
      'de': 'Allahu Akbar',
      'fr': 'Allahu Akbar',
      'it': 'Allahu Akbar',
      'zh': 'Allahu Akbar',
    }),
    originalScript: 'ٱللَّٰهُ أَكْبَرُ',
    transliteration: 'Allāhu Akbar',
    translation: LocalizedText({
      'es': 'Dios es más grande: más grande que cualquier cosa que pueda imaginarse.',
      'en': 'God is greater: greater than anything that can be imagined.',
      'de': 'Gott ist größer: größer als alles, was man sich vorstellen kann.',
      'fr': 'Dieu est plus grand : plus grand que tout ce que l’on peut imaginer.',
      'it':
          'Dio è più grande: più grande di qualsiasi cosa si possa immaginare.',
      'zh': '真主至大:比任何可以想象的都大。',
    }),
    meditationNote: LocalizedText({
      'es': 'La tercera fase desactiva la medida propia. Lo que contamos se vuelve pequeño frente a lo que se nombra.',
      'en': 'The third phase switches off our own measure. What we count shrinks before what is named.',
      'de': 'Die dritte Phase schaltet unser eigenes Maß aus. Was wir zählen, schrumpft vor dem, was benannt wird.',
      'fr': 'La troisième phase éteint notre propre mesure. Ce que nous comptons rapetisse devant ce qui est nommé.',
      'it': 'La terza fase spegne la nostra misura. Ciò che contiamo si rimpicciolisce davanti a ciò che viene nominato.',
      'zh': '第三阶段关闭了我们自己的尺度。在被呼唤者面前,我们所数的变得渺小。',
    }),
    originalScriptLanguage: ScriptSystem.arabic,
  ),
  PrayerContent(
    id: 'tahlil',
    title: LocalizedText({
      'es': 'Tahlil · La ilaha illallah',
      'en': 'Tahlil · La ilaha illallah',
      'de': 'Tahlil · La ilaha illallah',
      'fr': 'Tahlil · La ilaha illallah',
      'it': 'Tahlil · La ilaha illallah',
      'zh': 'Tahlil · La ilaha illallah',
    }),
    originalScript: 'لَا إِلَٰهَ إِلَّا ٱللَّٰهُ',
    transliteration: 'Lā ilāha illā Allāh',
    translation: LocalizedText({
      'es': 'No hay más dios que Dios.',
      'en': 'There is no god but God.',
      'de': 'Es gibt keinen Gott außer Gott.',
      'fr': 'Il n’y a de dieu que Dieu.',
      'it': 'Non c’è altro dio che Dio.',
      'zh': '万物非主,唯有真主。',
    }),
    meditationNote: LocalizedText({
      'es': 'El tahlil cierra las tres fases sobre la cuenta del imán, la que no se cuenta. El misbaha vuelve al principio sin haber terminado nunca del todo.',
      'en': 'The tahlil closes the three phases on the imam bead, the one that is not counted. The misbaha returns to the beginning without ever quite finishing.',
      'de': 'Der Tahlil schließt die drei Phasen auf der Imam-Perle, derjenigen, die nicht gezählt wird. Die Misbaha kehrt an den Anfang zurück, ohne je ganz zu enden.',
      'fr': 'Le tahlil clôt les trois phases sur la perle de l’imam, celle qui ne se compte pas. Le misbaha revient au commencement sans jamais tout à fait se terminer.',
      'it': 'Il tahlil chiude le tre fasi sul grano dell’imam, quello che non si conta. Il misbaha ritorna al principio senza mai finire del tutto.',
      'zh': 'tahlil 在伊玛目珠上结束三个阶段,那颗珠子不计数。misbaha 回到起点,却从未真正结束。',
    }),
    originalScriptLanguage: ScriptSystem.arabic,
  ),
];

// -----------------------------------------------------------------------------
// Prayer content — Secular / Stoic
// -----------------------------------------------------------------------------

List<PrayerContent> _secularPrayers() => const <PrayerContent>[
  PrayerContent(
    id: 'stoic_keystone',
    title: LocalizedText({
      'es': 'Piedra angular',
      'en': 'Keystone',
      'de': 'Schlussstein',
      'fr': 'Pierre angulaire',
      'it': 'Pietra angolare',
      'zh': '基石',
    }),
    originalScript: 'Τῶν ὄντων τὰ μέν ἐστιν ἐφ’ ἡμῖν, τὰ δὲ οὐκ ἐφ’ ἡμῖν.',
    transliteration: 'Tōn ontōn ta men estin eph’ hēmin, ta de ouk eph’ hēmin.',
    translation: LocalizedText({
      'es': 'De las cosas que existen, unas dependen de nosotros y otras no. (Epicteto, Enquiridión 1.1)',
      'en': 'Of things that exist, some depend on us and some do not. (Epictetus, Enchiridion 1.1)',
      'de': 'Von den Dingen, die es gibt, hängen einige von uns ab und andere nicht. (Epiktet, Handbüchlein 1,1)',
      'fr': 'Des choses qui existent, les unes dépendent de nous et les autres non. (Épictète, Manuel 1,1)',
      'it': 'Delle cose che esistono, alcune dipendono da noi e altre no. (Epitteto, Manuale 1,1)',
      'zh': '存在的事物中,有些取决于我们,有些不取决于我们。(爱比克泰德,《手册》1.1)',
    }),
    meditationNote: LocalizedText({
      'es': 'La piedra angular no se cuenta: en ella solo se asienta la intención de la práctica. Antes de empezar, se acepta la regla del juego.',
      'en': 'The keystone is not counted: it is where the intention of the practice rests. Before beginning, one accepts the rule of the game.',
      'de': 'Der Schlussstein wird nicht gezählt: Auf ihm ruht die Absicht der Praxis. Bevor du beginnst, nimm die Spielregel an.',
      'fr': 'La pierre angulaire ne se compte pas : c’est sur elle que repose l’intention de la pratique. Avant de commencer, on accepte la règle du jeu.',
      'it': 'La pietra angolare non si conta: è dove riposa l’intenzione della pratica. Prima di cominciare, si accetta la regola del gioco.',
      'zh': '基石不计数:修行的意图安放在它上面。开始之前,人接受游戏的规则。',
    }),
    originalScriptLanguage: ScriptSystem.greek,
  ),
  PrayerContent(
    id: 'stoic_memento_mori',
    title: LocalizedText({
      'es': 'Memento Mori',
      'en': 'Memento Mori',
      'de': 'Memento Mori',
      'fr': 'Memento Mori',
      'it': 'Memento Mori',
      'zh': 'Memento Mori',
    }),
    originalScript: 'Cotidie morimur, cotidie enim demitur aliqua pars vitae.',
    translation: LocalizedText({
      'es': 'Morimos cada día: cada día se nos quita una parte de la vida. (Séneca, Epístolas 24.20)',
      'en': 'We die every day: every day some part of life is taken from us. (Seneca, Letters 24.20)',
      'de': 'Wir sterben jeden Tag: Jeden Tag wird uns ein Teil des Lebens genommen. (Seneca, Briefe 24,20)',
      'fr': 'Nous mourons chaque jour : chaque jour, une part de la vie nous est retirée. (Sénèque, Lettres 24,20)',
      'it': 'Moriamo ogni giorno: ogni giorno ci viene tolta una parte della vita. (Seneca, Lettere 24,20)',
      'zh': '我们每天都在死去:每天,生命的一部分从我们身上被取走。(塞涅卡,《书信集》24.20)',
    }),
    meditationNote: LocalizedText({
      'es': 'No es una amenaza sino un filtro: si hoy fuera el último día, ¿qué de lo que me preocupa seguiría importando? Repite la cuenta y examina la respuesta.',
      'en': 'This is not a threat but a filter: if today were the last day, which of my worries would still matter? Repeat the bead and examine the answer.',
      'de': 'Dies ist keine Drohung, sondern ein Filter: Wenn heute der letzte Tag wäre, welche meiner Sorgen würden noch zählen? Wiederhole die Perle und prüfe die Antwort.',
      'fr': 'Ce n’est pas une menace mais un filtre : si aujourd’hui était le dernier jour, lesquelles de mes inquiétudes compteraient encore ? Répète la perle et examine la réponse.',
      'it': 'Non è una minaccia ma un filtro: se oggi fosse l’ultimo giorno, quali delle mie preoccupazioni conterebbero ancora? Ripeti il grano ed esamina la risposta.',
      'zh': '这不是威胁,而是一个过滤器:如果今天是最后一天,我的忧虑中还有哪些会在意?重复这颗珠子,审视答案。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'stoic_amor_fati',
    title: LocalizedText({
      'es': 'Amor Fati',
      'en': 'Amor Fati',
      'de': 'Amor Fati',
      'fr': 'Amor Fati',
      'it': 'Amor Fati',
      'zh': 'Amor Fati',
    }),
    originalScript: 'Ducunt volentem fata, nolentem trahunt.',
    translation: LocalizedText({
      'es': 'El destino guía al que consiente y arrastra al que se resiste. (Cleantes, citado por Séneca, Epístolas 107.11)',
      'en': 'Fate leads the willing and drags the unwilling. (Cleanthes, quoted by Seneca, Letters 107.11)',
      'de': 'Das Schicksal führt den Willigen und zieht den Unwilligen mit sich. (Kleanthes, zitiert von Seneca, Briefe 107,11)',
      'fr': 'Le destin conduit celui qui consent et traîne celui qui refuse. (Cléanthe, cité par Sénèque, Lettres 107,11)',
      'it': 'Il destino guida chi acconsente e trascina chi si rifiuta. (Cleante, citato da Seneca, Lettere 107,11)',
      'zh': '命运引导愿意者,拖拽不愿意者。(克莱安塞斯,塞涅卡《书信集》107.11 引)',
    }),
    meditationNote: LocalizedText({
      'es': 'No se trata de resignarse sino de querer lo que ya está ocurriendo. La resistencia es el sufrimiento añadido al hecho.',
      'en': 'This is not resignation but wanting what is already happening. Resistance is the suffering added on top of the fact.',
      'de': 'Hier geht es nicht um Resignation, sondern darum, zu wollen, was bereits geschieht. Widerstand ist das Leiden, das zur Tatsache hinzukommt.',
      'fr': 'Il ne s’agit pas de résignation, mais de vouloir ce qui est déjà en train d’arriver. La résistance est la souffrance ajoutée au fait.',
      'it': 'Non è rassegnazione, ma volere ciò che sta già accadendo. La resistenza è la sofferenza aggiunta al fatto.',
      'zh': '这不是认命,而是意愿那已经在发生的事。抗拒是叠加在事实之上的痛苦。',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'stoic_dichotomy',
    title: LocalizedText({
      'es': 'Dicotomía del Control',
      'en': 'Dichotomy of Control',
      'de': 'Dichotomie der Kontrolle',
      'fr': 'Dichotomie du contrôle',
      'it': 'Dicotomia del controllo',
      'zh': '控制二分法',
    }),
    originalScript: 'Ταράσσει τοὺς ἀνθρώπους οὐ τὰ πράγματα, ἀλλὰ τὰ περὶ τῶν πραγμάτων δόγματα.',
    transliteration: 'Tarassei tous anthrōpous ou ta pragmata, alla ta peri tōn pragmatōn dogmata.',
    translation: LocalizedText({
      'es': 'No son las cosas las que perturban a los hombres, sino las opiniones que tienen de ellas. (Epicteto, Enquiridión 5)',
      'en': 'Men are disturbed not by things, but by the views they take of them. (Epictetus, Enchiridion 5)',
      'de': 'Nicht die Dinge beunruhigen die Menschen, sondern die Ansichten, die sie von ihnen haben. (Epiktet, Handbüchlein 5)',
      'fr': 'Ce ne sont pas les choses qui troublent les hommes, mais les opinions qu’ils en ont. (Épictète, Manuel 5)',
      'it': 'Gli uomini non sono turbati dalle cose, ma dalle opinioni che hanno di esse. (Epitteto, Manuale 5)',
      'zh': '困扰人的不是事物本身,而是人对事物的看法。(爱比克泰德,《手册》5)',
    }),
    meditationNote: LocalizedText({
      'es': 'Separa en dos columnas: lo que está en tu mano y lo que no. Todo el esfuerzo va a la primera; la segunda solo se observa.',
      'en': 'Split it into two columns: what is in your power and what is not. All effort goes to the first; the second is only observed.',
      'de': 'Teile es in zwei Spalten: was in deiner Macht steht und was nicht. Alle Mühe gilt der ersten; die zweite wird nur beobachtet.',
      'fr': 'Sépare en deux colonnes : ce qui est en ton pouvoir et ce qui ne l’est pas. Tout l’effort va à la première ; la seconde s’observe seulement.',
      'it': 'Dividilo in due colonne: ciò che è in tuo potere e ciò che non lo è. Ogni sforzo va alla prima; la seconda si osserva soltanto.',
      'zh': '把它分成两栏:在你能力之内的,和不在你能力之内的。全部努力投向第一栏;第二栏只被观察。',
    }),
    originalScriptLanguage: ScriptSystem.greek,
  ),
  PrayerContent(
    id: 'stoic_premeditatio',
    title: LocalizedText({
      'es': 'Premeditatio Malorum',
      'en': 'Premeditatio Malorum',
      'de': 'Premeditatio Malorum',
      'fr': 'Premeditatio Malorum',
      'it': 'Premeditatio Malorum',
      'zh': 'Premeditatio Malorum',
    }),
    originalScript: 'Θάνατος καὶ φυγὴ καὶ πάντα τὰ δεινὰ φαινόμενα ἔστω σοι καθ’ ἡμέραν πρὸ ὀφθαλμῶν, μάλιστα δὲ πάντων ὁ θάνατος· καὶ οὐδέν ποτε ταπεινὸν ἐνθυμήσῃ, οὐδ’ ἄγαν τινὸς ἐπιθυμήσεις.',
    transliteration: 'Thanatos kai phygē kai panta ta deina phainomena estō soi kath’ hēmeran pro ophthalmōn, malista de pantōn ho thanatos; kai ouden pote tapeinon enthymēsē, oud’ agan tinos epithymēseis.',
    translation: LocalizedText({
      'es': 'Ten cada día ante tus ojos la muerte, el exilio y todo lo que parece terrible, sobre todo la muerte; así nunca pensarás nada vil ni desearás nada en exceso. (Epicteto, Enquiridión 21)',
      'en': 'Let death and exile, and all that appear terrible, be set before your eyes each day, and above all death; then you will never conceive a mean thought, nor long for anything beyond measure. (Epictetus, Enchiridion 21)',
      'de': 'Halte dir Tod und Verbannung und alles, was furchtbar erscheint, täglich vor Augen, vor allem den Tod; dann wirst du nie einen niedrigen Gedanken denken noch etwas über das Maß hinaus begehren. (Epiktet, Handbüchlein 21)',
      'fr': 'Que la mort, l’exil et tout ce qui paraît terrible soient chaque jour devant tes yeux, et surtout la mort ; alors tu ne concevras jamais de pensée vile et ne désireras rien avec excès. (Épictète, Manuel 21)',
      'it': 'Tieni ogni giorno davanti agli occhi la morte, l’esilio e tutto ciò che sembra terribile, soprattutto la morte; allora non concepirai mai un pensiero vile né desidererai nulla oltre misura. (Epitteto, Manuale 21)',
      'zh': '让死亡、流放和一切看似可怕的事物每天都在你眼前,尤其是死亡;这样你永远不会有卑劣的念头,也不会过度渴望任何事物。(爱比克泰德,《手册》21)',
    }),
    meditationNote: LocalizedText({
      'es': 'Ensaya por adelantado la pérdida y la dificultad para llegar a ellas sin sorpresa. La misma facultad de imaginar que crea el miedo puede crear la calma.',
      'en': 'Rehearse loss and difficulty in advance so you meet them without surprise. The same power of imagination that creates fear can create calm.',
      'de': 'Übe Verlust und Schwierigkeit im Voraus ein, damit du ihnen ohne Überraschung begegnest. Dieselbe Vorstellungskraft, die Angst erzeugt, kann Ruhe erzeugen.',
      'fr': 'Répète à l’avance la perte et la difficulté pour les rencontrer sans surprise. La même faculté d’imagination qui crée la peur peut créer le calme.',
      'it': 'Prova in anticipo la perdita e la difficoltà, così da incontrarle senza sorpresa. La stessa facoltà di immaginazione che crea la paura può creare la calma.',
      'zh': '提前演练失去与困境,这样当它们到来时你不会措手不及。制造恐惧的想象力,同样能制造安宁。',
    }),
    originalScriptLanguage: ScriptSystem.greek,
  ),
];

// -----------------------------------------------------------------------------
// Jewish tradition — tzitzit counting cord
// -----------------------------------------------------------------------------

List<PrayerContent> _jewishPrayers() => <PrayerContent>[
  ..._middotPrayers(),
  ..._shirHaMaalotPrayers(),
];

/// The shamash (leader) knot at the head of the tzitzit cord.
List<PrayerContent> _shamashPrayers() => const <PrayerContent>[
  PrayerContent(
    id: 'jewish_shamash_knot',
    title: LocalizedText({
      'es': 'Nudo Shamash',
      'en': 'Shamash Knot',
      'de': 'Schamasch-Knoten',
      'fr': 'Nœud Shamash',
      'it': 'Nodo Shamash',
      'zh': 'Shamash 结',
    }),
    originalScript: 'שַׁמָּשׁ',
    transliteration: 'Shamash',
    translation: LocalizedText({
      'es': 'El nudo maestro que abre y cierra el cordón: no se cuenta, marca el umbral entre una ronda y la siguiente.',
      'en': 'The master knot that opens and closes the cord: it is not counted, it marks the threshold between one round and the next.',
      'de': 'Der Meisterknoten, der die Schnur öffnet und schließt: Er wird nicht gezählt, er markiert die Schwelle zwischen einer Runde und der nächsten.',
      'fr': 'Le nœud maître qui ouvre et ferme le cordon : il ne se compte pas, il marque le seuil entre un tour et le suivant.',
      'it': 'Il nodo maestro che apre e chiude il cordone: non si conta, segna la soglia tra un giro e il successivo.',
      'zh': '开启并收束绳子的主结:它不计数,它标记一轮与下一轮之间的门槛。',
    }),
    meditationNote: LocalizedText({
      'es': 'Al tocar el shamash se recoge lo recitado y se vuelve a empezar: como quien cierra la puerta antes de entrar de nuevo.',
      'en': 'Touching the shamash gathers in what was recited and begins again: like closing the door before entering once more.',
      'de': 'Den Schamasch zu berühren sammelt ein, was rezitiert wurde, und beginnt von neuem: wie eine Tür zu schließen, bevor man wieder eintritt.',
      'fr': 'Toucher le shamash rassemble ce qui a été récité et recommence : comme fermer la porte avant d’entrer de nouveau.',
      'it': 'Toccare lo shamash raccoglie ciò che è stato recitato e ricomincia: come chiudere la porta prima di entrare di nuovo.',
      'zh': '触摸 shamash,收拢所诵念的,并重新开始:如同在再次进入之前先关上门。',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'middot_kavanah_intro',
    title: LocalizedText({
      'es': 'Kavaná · Los 13 Atributos de Misericordia',
      'en': 'Kavanah · The 13 Attributes of Mercy',
      'de': 'Kavanah · Die 13 Attribute der Barmherzigkeit',
      'fr': 'Kavana · Les 13 Attributs de la Miséricorde',
      'it': 'Kavanah · I 13 Attributi di Misericordia',
      'zh': 'Kavanah · 十三慈悲属性',
    }),
    originalScript: 'יְהוָה יְהוָה אֵל רַחוּם וְחַנּוּן',
    transliteration: 'Adonai, Adonai, El rachum ve-chanun',
    translation: LocalizedText({
      'es': '«Adonai, Adonai, Dios compasivo y misericordioso, tardo para la ira y abundante en misericordia y verdad.» (Éxodo 34:6)',
      'en': '"The Lord, the Lord, a God merciful and gracious, slow to anger and abounding in steadfast love and truth." (Exodus 34:6)',
      'de': '„Adonai, Adonai, ein Gott, barmherzig und gnädig, langsam zum Zorn und reich an beständiger Liebe und Wahrheit.“ (Exodus 34,6)',
      'fr': '« L’Éternel, l’Éternel, Dieu miséricordieux et gracieux, lent à la colère et riche en miséricorde et en vérité. » (Exode 34,6)',
      'it': '«L’Eterno, l’Eterno, un Dio misericordioso e compassionevole, lento all’ira e ricco di amore costante e di verità.» (Esodo 34,6)',
      'zh': '「永恒者,永恒者,富于怜悯与恩宠的天主,迟于发怒,丰盛于坚定的爱与真实。」(出埃及记 34:6)',
    }),
    meditationNote: LocalizedText({
      'es': 'Cabeza parlante: este paso no se cuenta. Se fija la intención antes de recorrer los trece atributos que Moisés vio al volver del Sinaí.',
      'en': 'Speaking head: this step is not counted. Set the intention before walking the thirteen attributes Moses saw on his return from Sinai.',
      'de': 'Sprechender Kopf: Dieser Schritt wird nicht gezählt. Lege die Absicht fest, bevor du die dreizehn Attribute durchschreitest, die Mose bei seiner Rückkehr vom Sinai sah.',
      'fr': 'Tête parlante : cette étape ne se compte pas. Fixe l’intention avant de parcourir les treize attributs que Moïse vit à son retour du Sinaï.',
      'it': 'Testa parlante: questo passo non si conta. Fissa l’intenzione prima di percorrere i tredici attributi che Mosè vide al suo ritorno dal Sinai.',
      'zh': '会说话的头珠:这一步不计数。在走过摩西从西奈山返回时所见的十三个属性之前,先确立意图。',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
];

/// The thirteen attributes of Exodus 34:6–7, one bead each.
List<PrayerContent> _middotPrayers() => <PrayerContent>[
  ..._shamashPrayers(),
  _middot(
    '01',
    'adonai',
    'יְהוָה',
    'Adonai',
    'Adonai',
    es: 'El Nombre pronunciado, el que es y será.',
    en: 'The spoken Name, the One who is and will be.',
    de: 'Der ausgesprochene Name, der ist und sein wird.',
    fr: 'Le Nom prononcé, celui qui est et qui sera.',
    it: 'Il Nome pronunciato, colui che è e che sarà.',
    zh: '被诵念的圣名,那位自有永有者。',
    noteEs: 'Se abre la cuenta con el Nombre: antes de pedir, se nombra a Quien se llama.',
    noteEn: 'The bead opens with the Name: before asking, one names the One being called.',
    noteDe: 'Die Perle öffnet mit dem Namen: Bevor man bittet, nennt man den, der angerufen wird.',
    noteFr: 'Le compte s’ouvre par le Nom : avant de demander, on nomme Celui que l’on appelle.',
    noteIt: 'Il conteggio si apre con il Nome: prima di chiedere, si nomina Colui che viene chiamato.',
    noteZh: '念珠以圣名开启:祈求之前,先呼唤那位被呼唤者的名字。',
  ),
  _middot(
    '02',
    'adonai_sheni',
    'יְהוָה',
    'Adonai',
    'Adonai',
    es: 'La repetición: el Nombre se invoca dos veces.',
    en: 'The repetition: the Name is invoked twice.',
    de: 'Die Wiederholung: Der Name wird zweimal angerufen.',
    fr: 'La répétition : le Nom est invoqué deux fois.',
    it: 'La ripetizione: il Nome viene invocato due volte.',
    zh: '重复:圣名被呼唤两次。',
    noteEs: 'Como quien llama dos veces a una puerta cerrada: la insistencia ya es una forma de fe.',
    noteEn: 'Like knocking twice on a closed door: insistence is already a form of faith.',
    noteDe: 'Wie zweimal an eine geschlossene Tür klopfen: Das Beharren ist schon eine Form von Glauben.',
    noteFr: 'Comme frapper deux fois à une porte fermée : l’insistance est déjà une forme de foi.',
    noteIt: 'Come chi bussa due volte a una porta chiusa: l’insistenza è già una forma di fede.',
    noteZh: '如同在紧闭的门上敲两次:坚持本身已是一种信念。',
  ),
  _middot(
    '03',
    'el',
    'אֵל',
    'El',
    'El',
    es: 'Dios todopoderoso, fuerza que se deja encontrar.',
    en: 'God Almighty, strength that allows itself to be found.',
    de: 'Gott, der Allmächtige, die Kraft, die sich finden lässt.',
    fr: 'Dieu tout-puissant, force qui se laisse trouver.',
    it: 'Dio onnipotente, forza che si lascia trovare.',
    zh: '全能的天主,愿意被寻见的力量。',
    noteEs: 'El poder que se somete al encuentro: la fuerza infinita eligiendo ser alcanzable.',
    noteEn: 'Power that submits to encounter: infinite strength choosing to be reachable.',
    noteDe: 'Die Macht, die sich der Begegnung beugt: unendliche Stärke, die sich dafür entscheidet, erreichbar zu sein.',
    noteFr: 'La puissance qui se soumet à la rencontre : la force infinie choisissant d’être atteignable.',
    noteIt: 'Il potere che si sottomette all’incontro: la forza infinita che sceglie di essere raggiungibile.',
    noteZh: '甘愿俯就相遇的大能:无限的力量选择成为可亲近的。',
  ),
  _middot(
    '04',
    'rachum',
    'רַחוּם',
    'Rachum',
    'Rachum',
    es: 'Compasivo: cuyo vientre se conmueve (rechem).',
    en: 'Compassionate: whose womb is moved (rechem).',
    de: 'Barmherzig: dessen Schoß bewegt wird (Rechem).',
    fr: 'Compatissant : dont le sein s’émeut (rechem).',
    it: 'Compassionevole: il cui grembo si commuove (rechem).',
    zh: '富于怜悯:其怀抱为之动情(rechem)。',
    noteEs: 'La compasión judía no es idea sino entraña: se siente antes de entenderse.',
    noteEn: 'Jewish compassion is not an idea but a womb: it is felt before it is understood.',
    noteDe: 'Jüdische Barmherzigkeit ist keine Idee, sondern ein Schoß: Sie wird gefühlt, bevor sie verstanden wird.',
    noteFr: 'La compassion juive n’est pas une idée mais une entraille : elle se ressent avant de se comprendre.',
    noteIt: 'La compassione ebraica non è un’idea ma una viscera: si sente prima di capirsi.',
    noteZh: '犹太传统的怜悯不是观念,而是内心的悸动:先于理解被感受到。',
  ),
  _middot(
    '05',
    'vechanun',
    'וְחַנּוּן',
    'VeChanun',
    'VeChanun',
    es: 'Y misericordioso: don gratuito, sin mérito previo.',
    en: 'And gracious: a free gift, unearned.',
    de: 'Und gnädig: ein freies Geschenk, unverdient.',
    fr: 'Et gracieux : don gratuit, sans mérite préalable.',
    it: 'E misericordioso: dono gratuito, senza merito precedente.',
    zh: '满怀恩宠:白白赐予的恩典,无需先有功劳。',
    noteEs: 'La gracia no se negocia: llega antes que el cálculo de si la merecemos.',
    noteEn: 'Grace is not negotiated: it arrives before any calculation of whether we deserve it.',
    noteDe: 'Gnade wird nicht verhandelt: Sie kommt an, bevor wir berechnen, ob wir sie verdienen.',
    noteFr: 'La grâce ne se négocie pas : elle arrive avant tout calcul de savoir si nous la méritons.',
    noteIt:
        'La grazia non si negozia: arriva prima del calcolo se la meritiamo.',
    noteZh: '恩典无可商量:它在我们计算自己是否配得之前就已到来。',
  ),
  _middot(
    '06',
    'erech_apayim',
    'אֶרֶךְ אַפַּיִם',
    'Erech Apayim',
    'Erech Apayim',
    es: 'Lento para la ira: de aliento largo.',
    en: 'Slow to anger: long of breath.',
    de: 'Langsam zum Zorn: langen Atems.',
    fr: 'Lent à la colère : au souffle long.',
    it: 'Lento all’ira: dal respiro lungo.',
    zh: '宽容忍耐:气息悠长。',
    noteEs: 'Erech apayim es "largo de nariz": la ira tarda en llegar y deja tiempo para volver.',
    noteEn: 'Erech apayim is "long of nostril": anger is slow to arrive and leaves time to return.',
    noteDe: 'Erech Apayim heißt „lang von Nase“: Der Zorn kommt langsam und lässt Zeit zur Umkehr.',
    noteFr: 'Erech apayim veut dire « long de narine » : la colère tarde à venir et laisse le temps de revenir.',
    noteIt: 'Erech apayim significa «lungo di narici»: l’ira tarda ad arrivare e lascia tempo per tornare.',
    noteZh: 'Erech apayim 意为「鼻息悠长」:怒气迟迟不来,留给人回转的时间。',
  ),
  _middot(
    '07',
    'verav_chesed',
    'וְרַב־חֶסֶד',
    'VeRav Chesed',
    'VeRav Chesed',
    es: 'Y abundante en benevolencia firme.',
    en: 'And abounding in steadfast love.',
    de: 'Und reich an beständiger Güte.',
    fr: 'Et abondant en bienveillance ferme.',
    it: 'E abbondante in amore costante.',
    zh: '丰盛于坚定不移的慈爱。',
    noteEs: 'Chesed es el amor que sigue fiel cuando ya no conviene: se recita hacia quien no lo devuelve.',
    noteEn: 'Chesed is the love that stays faithful when it no longer pays: recite it toward one who does not return it.',
    noteDe: 'Chesed ist die Liebe, die treu bleibt, wenn es sich nicht mehr lohnt: Sprich sie zu dem hin, der sie nicht erwidert.',
    noteFr: 'Chesed est l’amour qui reste fidèle quand cela n’en vaut plus la peine : récite-le vers celui qui ne le rend pas.',
    noteIt: 'Chesed è l’amore che resta fedele quando non conviene più: recitalo verso chi non lo ricambia.',
    noteZh: 'Chesed 是在不再值得时仍忠贞不渝的爱:向那不回报你的人诵念它。',
  ),
  _middot(
    '08',
    'veemet',
    'וֶאֱמֶת',
    'VeEmet',
    'VeEmet',
    es: 'Y veraz: que cumple lo prometido.',
    en: 'And truth: who keeps what is promised.',
    de: 'Und Wahrheit: der hält, was versprochen ist.',
    fr: 'Et véridique : qui tient ce qui est promis.',
    it: 'E verità: che mantiene ciò che è promesso.',
    zh: '真实无伪:信守所许下的诺言。',
    noteEs: 'Emet es fidelidad a la palabra dada; la práctica diaria también es una promesa que se cumple.',
    noteEn: 'Emet is fidelity to the given word; the daily practice is also a promise kept.',
    noteDe: 'Emet ist Treue zum gegebenen Wort; die tägliche Praxis ist auch ein gehaltenes Versprechen.',
    noteFr: 'Emet est la fidélité à la parole donnée ; la pratique quotidienne est aussi une promesse tenue.',
    noteIt: 'Emet è fedeltà alla parola data; anche la pratica quotidiana è una promessa mantenuta.',
    noteZh: 'Emet 是对所说之话的忠信;每日的修行也是一份被信守的承诺。',
  ),
  _middot(
    '09',
    'notzer_chesed_laalafim',
    'נֹצֵר חֶסֶד לָאֲלָפִים',
    'Notzer Chesed LaAlafim',
    'Notzer Chesed LaAlafim',
    es: 'Que guarda la misericordia por mil generaciones.',
    en: 'Who keeps steadfast love for a thousand generations.',
    de: 'Der Güte bewahrt für tausend Generationen.',
    fr: 'Qui garde la miséricorde pour mille générations.',
    it: 'Che custodisce la misericordia per mille generazioni.',
    zh: '为千代子孙保存慈爱。',
    noteEs: 'Lo que se siembra hoy no se gasta hoy: el mérito sobrevive a quien lo sembró.',
    noteEn: 'What is sown today is not spent today: the merit outlives the one who sowed it.',
    noteDe: 'Was heute gesät wird, wird nicht heute verbraucht: Der Verdienst überlebt den, der ihn gesät hat.',
    noteFr: 'Ce qui est semé aujourd’hui ne se dépense pas aujourd’hui : le mérite survit à celui qui l’a semé.',
    noteIt: 'Ciò che si semina oggi non si spende oggi: il merito sopravvive a chi lo ha seminato.',
    noteZh: '今日播下的,不会今日耗尽:功德比播种者活得更久。',
  ),
  _middot(
    '10',
    'nosei_avon',
    'נֹשֵׂא עָוֹן',
    'Nosei Avon',
    'Nosei Avon',
    es: 'Que perdona la iniquidad deliberada.',
    en: 'Who forgives deliberate iniquity.',
    de: 'Der die vorsätzliche Schuld vergibt.',
    fr: 'Qui pardonne l’iniquité délibérée.',
    it: 'Che perdona l’iniquità deliberata.',
    zh: '宽恕故意的罪过。',
    noteEs: 'Nosei es "que carga": el peso no se borra, se toma a cuestas.',
    noteEn: 'Nosei means "who carries": the weight is not erased, it is shouldered.',
    noteDe: 'Nosei heißt „der trägt“: Das Gewicht wird nicht ausgelöscht, es wird geschultert.',
    noteFr: 'Nosei veut dire « qui porte » : le poids n’est pas effacé, il est pris sur les épaules.',
    noteIt: 'Nosei significa «colui che porta»: il peso non viene cancellato, viene preso sulle spalle.',
    noteZh: 'Nosei 意为「担当者」:重担不是被抹去,而是被扛在肩上。',
  ),
  _middot(
    '11',
    'vefesha',
    'וָפֶשַׁע',
    'VeFesha',
    'VeFesha',
    es: 'Y la rebelión consciente.',
    en: 'And the willful rebellion.',
    de: 'Und den bewussten Aufruhr.',
    fr: 'Et la rébellion consciente.',
    it: 'E la ribellione consapevole.',
    zh: '以及有意的悖逆。',
    noteEs: 'Ni la rebeldía más consciente queda fuera del alcance de este atributo.',
    noteEn: 'Not even the most conscious rebellion falls outside the reach of this attribute.',
    noteDe: 'Nicht einmal der bewussteste Aufruhr fällt außerhalb der Reichweite dieses Attributs.',
    noteFr: 'Même la rébellion la plus consciente ne tombe pas hors de la portée de cet attribut.',
    noteIt: 'Nemmeno la ribellione più consapevole resta fuori dalla portata di questo attributo.',
    noteZh: '即使是最有意识的悖逆,也不在这属性的范围之外。',
  ),
  _middot(
    '12',
    'vechatat',
    'וְחַטָּאָה',
    'VeChatat',
    'VeChatat',
    es: 'Y el pecado por error o ignorancia.',
    en: 'And the sin of error or ignorance.',
    de: 'Und die Sünde aus Irrtum oder Unwissenheit.',
    fr: 'Et le péché par erreur ou par ignorance.',
    it: 'E il peccato per errore o ignoranza.',
    zh: '以及因错误或无知而犯的罪。',
    noteEs: 'También lo hecho sin querer pesa; también eso se puede devolver.',
    noteEn:
        'What was done without meaning also weighs; that too can be returned.',
    noteDe: 'Auch was ungewollt geschah, wiegt schwer; auch das kann zurückgegeben werden.',
    noteFr: 'Ce qui a été fait sans le vouloir pèse aussi ; cela aussi peut être rendu.',
    noteIt: 'Anche ciò che è stato fatto senza volerlo pesa; anche quello può essere restituito.',
    noteZh: '无意中做的事也有分量;那也可以归还。',
  ),
  _middot(
    '13',
    'veinakeh',
    'וְנַקֵּה',
    'VeNakeh',
    'VeNakeh',
    es: 'Y absuelve; mas no absuelve del todo.',
    en: 'And absolves; yet does not absolve entirely.',
    de: 'Und er spricht frei; doch spricht er nicht gänzlich frei.',
    fr: 'Et il absout ; mais il n’absout pas entièrement.',
    it: 'E assolve; eppure non assolve del tutto.',
    zh: '赦免;却不完全赦免。',
    noteEs: 'El perdón pide parte: נֹקֵה נוֹקֵה — se absuelve al que se limpia. El último nudo cierra la cuenta.',
    noteEn: 'Forgiveness asks its share: nokeh nokeh — the one who cleanses themselves is absolved. The last knot closes the count.',
    noteDe: 'Vergebung verlangt ihren Teil: Nokeh Nokeh — freigesprochen wird, wer sich selbst reinigt. Der letzte Knoten schließt die Zählung.',
    noteFr: 'Le pardon demande sa part : nokeh nokeh — celui qui se purifie est absous. Le dernier nœud clôt le compte.',
    noteIt: 'Il perdono chiede la sua parte: נֹקֵה נוֹקֵה — viene assolto chi si purifica. L’ultimo nodo chiude il conteggio.',
    noteZh: '宽恕要求人付出自己的那一份:nokeh nokeh——自我洁净者得蒙赦免。最后一个结收束了计数。',
  ),
];

PrayerContent _middot(
  String ordinal,
  String slug,
  String hebrew,
  String transliteration,
  String name, {
  required String es,
  required String en,
  required String de,
  required String fr,
  required String it,
  required String zh,
  required String noteEs,
  required String noteEn,
  required String noteDe,
  required String noteFr,
  required String noteIt,
  required String noteZh,
}) => PrayerContent(
  id: 'middot_${ordinal}_$slug',
  title: LocalizedText({
    'es': 'Atributo $ordinal · $name',
    'en': 'Attribute $ordinal · $name',
    'de': 'Attribut $ordinal · $name',
    'fr': 'Attribut $ordinal · $name',
    'it': 'Attributo $ordinal · $name',
    'zh': '属性 $ordinal · $name',
  }),
  originalScript: hebrew,
  transliteration: transliteration,
  translation: LocalizedText({
    'es': es,
    'en': en,
    'de': de,
    'fr': fr,
    'it': it,
    'zh': zh,
  }),
  meditationNote: LocalizedText({
    'es': noteEs,
    'en': noteEn,
    'de': noteDe,
    'fr': noteFr,
    'it': noteIt,
    'zh': noteZh,
  }),
  originalScriptLanguage: ScriptSystem.hebrew,
);

/// The fifteen Psalms of Ascents (*Shir HaMa'alot*, 120–134), one bead per
/// step of the fifteen Temple steps.
List<PrayerContent> _shirHaMaalotPrayers() => const <PrayerContent>[
  PrayerContent(
    id: 'shir_hamaalot_120',
    title: LocalizedText({
      'es': 'Salmo 120 · Socorro de los Cielos',
      'en': 'Psalm 120 · Help from the Heavens',
      'de': 'Psalm 120 · Hilfe aus dem Himmel',
      'fr': 'Psaume 120 · Le Secours des Cieux',
      'it': 'Salmo 120 · Soccorso dai Cieli',
      'zh': '诗篇120 · 来自天上的助佑',
    }),
    originalScript: 'שִׁיר הַמַּעֲלוֹת אֶל־יְהוָה צָרַתִי קָרָאתִי',
    transliteration: "Shir haMa'alot, el-Adonai tsarati karati",
    translation: LocalizedText({
      'es': '«Al Eterno clamé en mi angustia, y él me respondió.» El primer peldaño parte desde el apuro real en que uno se encuentra.',
      'en': '"Out of my distress I called to the Lord, and he answered me." The first step departs from the real distress one is in.',
      'de': '„Aus meiner Bedrängnis rief ich zum Ewigen, und er antwortete mir.“ Die erste Stufe geht von der wirklichen Bedrängnis aus, in der man sich befindet.',
      'fr': '« Vers l’Éternel j’ai crié dans ma détresse, et il m’a répondu. » La première marche part de l’épreuve réelle où l’on se trouve.',
      'it': '«Dalla mia angoscia ho gridato all’Eterno, ed egli mi ha risposto.» Il primo gradino parte dall’angustia reale in cui ci si trova.',
      'zh': '「我在急难中呼求永恒者,祂回应了我。」第一级台阶从人所在的真实急难出发。',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 1: no se sube fingiendo calma; se empieza por donde uno realmente está. Respira y nombra tu angustia antes del primer nudo.',
      'en': 'Kavanah of step 1: one does not climb pretending calm; one begins where one truly is. Breathe and name your distress before the first knot.',
      'de': 'Kavanah der Stufe 1: Man steigt nicht hinauf, indem man Ruhe vortäuscht; man beginnt dort, wo man wirklich ist. Atme und benenne deine Bedrängnis vor dem ersten Knoten.',
      'fr': 'Kavana du degré 1 : on ne monte pas en feignant le calme ; on commence là où l’on est vraiment. Respire et nomme ta détresse avant le premier nœud.',
      'it': 'Kavanah del grado 1: non si sale fingendo calma; si comincia da dove si è veramente. Respira e nomina la tua angoscia prima del primo nodo.',
      'zh': '第1级的 kavanah:人不是假装平静地向上攀登;人从自己真实所在之处开始。在第一个结之前,呼吸,并说出你的急难。',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_121',
    title: LocalizedText({
      'es': 'Salmo 121 · Mis Ojos a los Montes',
      'en': 'Psalm 121 · My Eyes to the Mountains',
      'de': 'Psalm 121 · Meine Augen zu den Bergen',
      'fr': 'Psaume 121 · Mes Yeux vers les Montagnes',
      'it': 'Salmo 121 · I miei occhi verso i monti',
      'zh': '诗篇121 · 我举目望群山',
    }),
    originalScript: 'שִׁיר הַמַּעֲלוֹת אֶשָּׂא עֵינַי אֶל־הֶהָרִים',
    transliteration: "Shir haMa'alot, esa einai el-heharim",
    translation: LocalizedText({
      'es': '«Alzo mis ojos a los montes: ¿de dónde vendrá mi auxilio?» El auxilio viene del Creador que hizo los montes.',
      'en': '"I lift my eyes to the mountains: where will my help come from?" Help comes from the Maker of the mountains.',
      'de': '„Ich hebe meine Augen zu den Bergen: Woher wird meine Hilfe kommen?“ Hilfe kommt vom Schöpfer, der die Berge gemacht hat.',
      'fr': '« Je lève mes yeux vers les montagnes : d’où viendra mon secours ? » Le secours vient du Créateur qui a fait les montagnes.',
      'it': '«Alzo i miei occhi verso i monti: da dove verrà il mio aiuto?» L’aiuto viene dal Creatore che ha fatto i monti.',
      'zh': '「我举目望群山:我的助佑从哪里来?」助佑来自群山的创造者。',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 2: levanta la mirada fuera del bucle de las preocupaciones. Cada nudo es una mirada hacia arriba.',
      'en': 'Kavanah of step 2: lift the gaze out of the worry loop. Every knot is one look upward.',
      'de': 'Kavanah der Stufe 2: Hebe den Blick aus der Sorgenschleife. Jeder Knoten ist ein Blick nach oben.',
      'fr': 'Kavana du degré 2 : lève le regard hors de la boucle des soucis. Chaque nœud est un regard vers le haut.',
      'it': 'Kavanah del grado 2: solleva lo sguardo fuori dal ciclo delle preoccupazioni. Ogni nodo è uno sguardo verso l’alto.',
      'zh': '第2级的 kavanah:将目光从忧虑的循环中抬起。每一个结都是一次向上望。',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_122',
    title: LocalizedText({
      'es': 'Salmo 122 · La Alegría de Jerusalén',
      'en': 'Psalm 122 · The Joy of Jerusalem',
      'de': 'Psalm 122 · Die Freude Jerusalems',
      'fr': 'Psaume 122 · La Joie de Jérusalem',
      'it': 'Salmo 122 · La gioia di Gerusalemme',
      'zh': '诗篇122 · 耶路撒冷的喜乐',
    }),
    originalScript: 'שִׁיר הַמַּעֲלוֹת שָׂמַחְתִּי בְּאֹמְרִים לִי',
    transliteration: "Shir haMa'alot, samachti be'omrim li",
    translation: LocalizedText({
      'es': '«Me alegré cuando me dijeron: vamos a la casa del Eterno.» La subida es también camino en común.',
      'en': '"I was glad when they said to me: let us go to the house of the Lord." The ascent is also a road walked together.',
      'de': '„Ich freute mich, als sie zu mir sagten: Lasst uns zum Haus des Ewigen gehen.“ Der Aufstieg ist auch ein gemeinsam gegangener Weg.',
      'fr': '« Je me suis réjoui quand on m’a dit : allons à la maison de l’Éternel. » La montée est aussi un chemin parcouru en commun.',
      'it': '«Mi sono rallegrato quando mi hanno detto: andiamo alla casa dell’Eterno.» La salita è anche una strada percorsa insieme.',
      'zh': '「当他们对我说:我们去永恒者的殿宇吧,我就欢喜。」攀登也是一条共同走过的路。',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 3: fija hoy tu hora y tu lugar de práctica, como quien camina a una casa que lo espera.',
      'en': 'Kavanah of step 3: fix today your hour and place of practice, like one walking to a house that awaits them.',
      'de': 'Kavanah der Stufe 3: Lege heute deine Stunde und deinen Ort der Praxis fest, wie jemand, der zu einem Haus geht, das ihn erwartet.',
      'fr': 'Kavana du degré 3 : fixe aujourd’hui ton heure et ton lieu de pratique, comme celui qui marche vers une maison qui l’attend.',
      'it': 'Kavanah del grado 3: fissa oggi la tua ora e il tuo luogo di pratica, come chi cammina verso una casa che lo attende.',
      'zh': '第3级的 kavanah:今天就定下你修行的时间与地点,如同一个走向等待他的房屋的人。',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_123',
    title: LocalizedText({
      'es': 'Salmo 123 · Los Ojos Puestos en Ti',
      'en': 'Psalm 123 · Unto You I Lift My Eyes',
      'de': 'Psalm 123 · Zu dir hebe ich meine Augen',
      'fr': 'Psaume 123 · Vers Toi je lève mes Yeux',
      'it': 'Salmo 123 · A te alzo i miei occhi',
      'zh': '诗篇123 · 我向你举目',
    }),
    originalScript: 'שִׁיר הַמַּעֲלוֹת אֵלֶיךָ נָשָׂאתִי אֶת־עֵינַי',
    transliteration: "Shir haMa'alot, elecha nasa'ti et-einai",
    translation: LocalizedText({
      'es': '«Hacia ti alcé mis ojos, tú que habitas en los cielos.» Como los ojos de los siervos hacia la mano de su señor.',
      'en': '"Unto you I lifted my eyes, you who are enthroned in the heavens." As the eyes of servants toward the hand of their master.',
      'de': '„Zu dir habe ich meine Augen erhoben, der du in den Himmeln thronst.“ Wie die Augen der Diener zur Hand ihres Herrn.',
      'fr': '« Vers toi j’ai levé mes yeux, toi qui habites dans les cieux. » Comme les yeux des serviteurs vers la main de leur maître.',
      'it': '«A te ho alzato i miei occhi, tu che sei intronizzato nei cieli.» Come gli occhi dei servi verso la mano del loro padrone.',
      'zh': '「我向你举目,你居于天上。」如同仆人的眼睛注视主人的手。',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 4: la atención sostenida ya es resguardo. Quien mantiene la mirada alta no resbala.',
      'en': 'Kavanah of step 4: sustained attention is already protection. The one who keeps their gaze high does not slip.',
      'de': 'Kavanah der Stufe 4: Ausdauernde Aufmerksamkeit ist schon Schutz. Wer den Blick hochhält, gleitet nicht ab.',
      'fr': 'Kavana du degré 4 : l’attention soutenue est déjà une protection. Celui qui garde le regard haut ne glisse pas.',
      'it': 'Kavanah del grado 4: l’attenzione sostenuta è già protezione. Chi mantiene lo sguardo in alto non scivola.',
      'zh': '第4级的 kavanah:持续的专注本身已是庇护。目光保持高处的人不会滑倒。',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_124',
    title: LocalizedText({
      'es': 'Salmo 127:1 · Sin el Eterno no hay Casa',
      'en': 'Psalm 127:1 · Unless the Lord Builds the House',
      'de': 'Psalm 127,1 · Wenn der Ewige das Haus nicht baut',
      'fr': 'Psaume 127,1 · Si l’Éternel ne bâtit la Maison',
      'it': 'Salmo 127,1 · Se l’Eterno non costruisce la casa',
      'zh': '诗篇127:1 · 若非永恒者建造房屋',
    }),
    originalScript: 'אִם־יְהוָה לֹא יִבְנֶה בַּיִת שָׁוְא עָמְלוּ בֹּנָיו',
    transliteration: 'im-Adonai lo yivneh bayit, shav amalu bonav',
    translation: LocalizedText({
      'es': '«Si el Eterno no construye la casa, en vano trabajaron sus constructores.» El esfuerzo sin el Cimiento se agota solo.',
      'en': '"Unless the Lord builds the house, those who build it labor in vain." Effort without the Foundation exhausts itself.',
      'de': '„Wenn der Ewige das Haus nicht baut, mühen sich seine Erbauer vergeblich.“ Mühe ohne das Fundament erschöpft sich selbst.',
      'fr': '« Si l’Éternel ne bâtit la maison, ses bâtisseurs ont travaillé en vain. » L’effort sans le Fondement s’épuise tout seul.',
      'it': '«Se l’Eterno non costruisce la casa, invano faticano i suoi costruttori.» Lo sforzo senza il Fondamento si esaurisce da sé.',
      'zh': '「若永恒者不建造房屋,建造的人就徒然劳苦。」没有根基的努力会耗尽自己。',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 5: humildad del esfuerzo. Al cerrar cada ronda, ofrece el trabajo sin adueñarte de él.',
      'en': 'Kavanah of step 5: the humility of effort. At the close of each round, offer the work without claiming it.',
      'de': 'Kavanah der Stufe 5: die Demut der Mühe. Gib am Ende jeder Runde die Arbeit hin, ohne sie für dich zu beanspruchen.',
      'fr': 'Kavana du degré 5 : l’humilité de l’effort. À la clôture de chaque tour, offre le travail sans te l’approprier.',
      'it': 'Kavanah del grado 5: l’umiltà dello sforzo. Alla fine di ogni giro, offri il lavoro senza rivendicarlo.',
      'zh': '第5级的 kavanah:努力中的谦逊。每轮结束时,献上工作而不据为己有。',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_125',
    title: LocalizedText({
      'es': 'Salmo 125 · Como el Monte Sión',
      'en': 'Psalm 125 · Like Mount Zion',
      'de': 'Psalm 125 · Wie der Berg Zion',
      'fr': 'Psaume 125 · Comme le Mont Sion',
      'it': 'Salmo 125 · Come il monte Sion',
      'zh': '诗篇125 · 如锡安山',
    }),
    originalScript: 'הַבֹּטְחִים בַּיהוָה כְּהַר־צִיּוֹן לֹא יִמּוֹט לְעוֹלָם',
    transliteration: 'habotchim ba-Adonai kehar-Tzion, lo yimot le-olam',
    translation: LocalizedText({
      'es': '«Los que confían en el Eterno son como el monte Sión: no se mueve para siempre.» La confianza tiene forma de montaña.',
      'en': '"Those who trust in the Lord are like Mount Zion: it shall not be moved forever." Trust has the shape of a mountain.',
      'de': '„Die auf den Ewigen vertrauen, sind wie der Berg Zion: Er wird in Ewigkeit nicht wanken.“ Vertrauen hat die Gestalt eines Berges.',
      'fr': '« Ceux qui se confient en l’Éternel sont comme le mont Sion : il ne chancelle pas, pour toujours. » La confiance a la forme d’une montagne.',
      'it': '«Coloro che confidano nell’Eterno sono come il monte Sion: non vacillerà in eterno.» La fiducia ha la forma di una montagna.',
      'zh': '「信靠永恒者的人如同锡安山:永不动摇。」信靠有山的形状。',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 6: que la respiración se asiente como el monte. Sin prisa, sin tambaleo, nudo tras nudo.',
      'en': 'Kavanah of step 6: let the breath settle like the mountain. No haste, no swaying, knot after knot.',
      'de': 'Kavanah der Stufe 6: Lass den Atem sich setzen wie der Berg. Keine Eile, kein Schwanken, Knoten für Knoten.',
      'fr': 'Kavana du degré 6 : que le souffle se pose comme la montagne. Sans hâte, sans vacillement, nœud après nœud.',
      'it': 'Kavanah del grado 6: lascia che il respiro si posi come la montagna. Senza fretta, senza oscillazioni, nodo dopo nodo.',
      'zh': '第6级的 kavanah:让呼吸像山一样安定。不匆忙,不摇晃,一个结接一个结。',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_126',
    title: LocalizedText({
      'es': 'Salmo 127:2 · El Eterno Guarda la Ciudad',
      'en': 'Psalm 127:2 · Unless the Lord Guards the City',
      'de': 'Psalm 127,2 · Wenn der Ewige die Stadt nicht behütet',
      'fr': 'Psaume 127,2 · Si l’Éternel ne garde la Ville',
      'it': 'Salmo 127,2 · Se l’Eterno non custodisce la città',
      'zh': '诗篇127:2 · 永恒者守护城池',
    }),
    originalScript: 'אִם־יְהוָה לֹא יִשְׁמָר עִיר שָׁוְא שָׁקַד שׁוֹמֵר',
    transliteration: 'im-Adonai lo yishmar ir, shav shakad shomer',
    translation: LocalizedText({
      'es': '«Si el Eterno no guarda la ciudad, en vano veló el centinela.» La vigilia es real, pero no es solo nuestra.',
      'en': '"Unless the Lord guards the city, the watchman stays awake in vain." The watch is real, but it is not ours alone.',
      'de': '„Wenn der Ewige die Stadt nicht behütet, wacht der Wächter vergeblich.“ Die Wache ist wirklich, aber sie ist nicht die unsere allein.',
      'fr': '« Si l’Éternel ne garde la ville, le gardien a veillé en vain. » La veille est réelle, mais elle n’est pas seulement la nôtre.',
      'it': '«Se l’Eterno non custodisce la città, invano veglia il custode.» La veglia è reale, ma non è solo nostra.',
      'zh': '「若永恒者不守护城池,守夜的人就徒然警醒。」守望是真实的,但不只属于我们。',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 7: suelta el control a mitad de la cuenta. Hay una Vigilia que no duerme; confía y sigue contando.',
      'en': 'Kavanah of step 7: release control mid-count. There is a Watch that never sleeps; trust it and keep counting.',
      'de': 'Kavanah der Stufe 7: Lass mitten im Zählen die Kontrolle los. Es gibt eine Wache, die niemals schläft; vertraue ihr und zähle weiter.',
      'fr': 'Kavana du degré 7 : lâche le contrôle au milieu du compte. Il y a une Veille qui ne dort pas ; fais-lui confiance et continue de compter.',
      'it': 'Kavanah del grado 7: lascia andare il controllo a metà del conteggio. C’è una Veglia che non dorme mai; fidati di essa e continua a contare.',
      'zh': '第7级的 kavanah:在计数中途放开控制。有一位从不睡觉的守望者;信靠祂,继续数。',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_127',
    title: LocalizedText({
      'es': 'Salmo 24:7 · Alzad los Portales',
      'en': 'Psalm 24:7 · Raise the Gates',
      'de': 'Psalm 24,7 · Hebt die Tore',
      'fr': 'Psaume 24,7 · Élevez les Portails',
      'it': 'Salmo 24,7 · Sollevate le porte',
      'zh': '诗篇24:7 · 抬起门户',
    }),
    originalScript: 'שְׂאוּ שְׁעָרִיכֶם רָמִים הַנְשָׂאוּ פְּתָחִים',
    transliteration: "se'u she'areichem ramim, henas'u petachim",
    translation: LocalizedText({
      'es': '«Alzad vuestros portones, y sed levantados, puertas eternas: entrará el Rey de la Gloria.»',
      'en': '"Raise your gates, O ancient doors, and be lifted up, O doors: the King of Glory shall enter."',
      'de': '„Hebt eure Tore hoch, und erhebt euch, ihr ewigen Türen: Der König der Herrlichkeit soll einziehen.“',
      'fr': '« Élevez vos portails, et soyez élevés, portes éternelles : le Roi de Gloire entrera. »',
      'it': '«Sollevate le vostre porte, o antiche porte, e siate innalzate, o porte: entrerà il Re della Gloria.»',
      'zh': '「众城门,抬起你们的头,古老的门户,要被举起:荣耀之王将要进来。」',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 8: abre el pecho en cada inhalación. La amplitud es el precio de la subida.',
      'en': 'Kavanah of step 8: open the chest with every inhale. Width is the price of the ascent.',
      'de': 'Kavanah der Stufe 8: Öffne die Brust mit jedem Einatmen. Weite ist der Preis des Aufstiegs.',
      'fr': 'Kavana du degré 8 : ouvre la poitrine à chaque inspiration. L’ampleur est le prix de la montée.',
      'it': 'Kavanah del grado 8: apri il petto a ogni inspirazione. L’ampiezza è il prezzo della salita.',
      'zh': '第8级的 kavanah:每次吸气时打开胸膛。开阔是攀登的代价。',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_128',
    title: LocalizedText({
      'es': 'Salmo 128 · Dichoso el que Teme al Eterno',
      'en': 'Psalm 128 · Blessed Is Everyone Who Fears the Lord',
      'de': 'Psalm 128 · Selig jeder, der den Ewigen fürchtet',
      'fr': 'Psaume 128 · Heureux celui qui craint l’Éternel',
      'it': 'Salmo 128 · Beato chiunque teme l’Eterno',
      'zh': '诗篇128 · 敬畏永恒者的人有福了',
    }),
    originalScript: 'אַשְׁרֵי כָל־יְרֵא יְהוָה הַהֹלֵךְ בִּדְרָכָיו',
    transliteration: 'ashrei kol-yirei Adonai, ha-holech bidrachav',
    translation: LocalizedText({
      'es': '«Dichoso todo el que teme al Eterno, que camina en sus caminos.» El fruto de cada paso es la bendición del camino.',
      'en': '"Blessed is everyone who fears the Lord, who walks in his ways." The fruit of every step is the blessing of the road.',
      'de': '„Selig ist jeder, der den Ewigen fürchtet, der auf seinen Wegen geht.“ Die Frucht jeder Stufe ist der Segen des Weges.',
      'fr': '« Heureux tout homme qui craint l’Éternel, qui marche dans ses voies. » Le fruit de chaque pas est la bénédiction du chemin.',
      'it': '«Beato chiunque teme l’Eterno, che cammina nelle sue vie.» Il frutto di ogni passo è la benedizione della strada.',
      'zh': '「凡敬畏永恒者、行走在祂道路上的人,都是有福的。」每一步的果实是道路的祝福。',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 9: la dicha se camina paso a paso, no se salta. Este cordón traza ese mismo camino.',
      'en': 'Kavanah of step 9: blessedness is walked one step at a time, never leaped. This cord traces that same road.',
      'de': 'Kavanah der Stufe 9: Seligkeit wird Schritt für Schritt gegangen, niemals übersprungen. Diese Schnur zeichnet denselben Weg nach.',
      'fr': 'Kavana du degré 9 : le bonheur se marche pas à pas, il ne se saute pas. Ce cordon trace ce même chemin.',
      'it': 'Kavanah del grado 9: la beatitudine si cammina un passo alla volta, mai saltando. Questo cordone traccia quella stessa strada.',
      'zh': '第9级的 kavanah:福乐是一步一步走出来的,从不跳跃。这条绳子描绘的正是同一条路。',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_129',
    title: LocalizedText({
      'es': 'Salmo 129 · Muchos me Han Abatido',
      'en': 'Psalm 129 · Great Have Been My Afflictions',
      'de': 'Psalm 129 · Viele haben mich bedrängt',
      'fr': 'Psaume 129 · Ils m’ont beaucoup opprimé',
      'it': 'Salmo 129 · Molte sono state le mie afflizioni',
      'zh': '诗篇129 · 我屡遭压迫',
    }),
    originalScript: 'רַבִּים עָמְקוּ מִנִּי נָעוּרָי יֹאמַר נָא יִשְׂרָאֵל',
    transliteration: 'rabbim amku mini na\'urai, yomer na Yisrael',
    translation: LocalizedText({
      'es': '«Muchos, desde mi juventud, me han oprimido: mas Israel no ha sido sacudido.» La perseverancia es la escalera entera.',
      'en': '"Many times have they afflicted me from my youth, yet Israel has not been shaken." Perseverance is the whole staircase.',
      'de': '„Oft haben sie mich von meiner Jugend an bedrängt, doch Israel ist nicht erschüttert worden.“ Beharrlichkeit ist die ganze Treppe.',
      'fr': '« Ils m’ont beaucoup opprimé dès ma jeunesse, mais Israël n’a pas été ébranlé. » La persévérance est l’escalier tout entier.',
      'it': '«Molte volte mi hanno afflitto fin dalla mia giovinezza, eppure Israele non è stato scosso.» La perseveranza è l’intera scala.',
      'zh': '「自幼以来,他们多次压迫我,然而以色列没有被动摇。」坚忍是整座楼梯。',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 10: el cordón recuerda cada ronda anterior. Aunque muchos te hayan abatido, sigue contando.',
      'en': 'Kavanah of step 10: the cord remembers every earlier round. Though many have brought you down, keep counting.',
      'de': 'Kavanah der Stufe 10: Die Schnur erinnert sich an jede frühere Runde. Auch wenn viele dich zu Fall gebracht haben, zähle weiter.',
      'fr': 'Kavana du degré 10 : le cordon se souvient de chaque tour précédent. Même si beaucoup t’ont abattu, continue de compter.',
      'it': 'Kavanah del grado 10: il cordone ricorda ogni giro precedente. Anche se molti ti hanno abbattuto, continua a contare.',
      'zh': '第10级的 kavanah:绳子记得之前的每一轮。纵然许多人使你跌倒,继续数下去。',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_130',
    title: LocalizedText({
      'es': 'Salmo 130 · De lo Profundo Clamo',
      'en': 'Psalm 130 · Out of the Depths',
      'de': 'Psalm 130 · Aus der Tiefe rufe ich',
      'fr': 'Psaume 130 · Des Profondeurs je crie',
      'it': 'Salmo 130 · Dal profondo',
      'zh': '诗篇130 · 从深处呼求',
    }),
    originalScript: 'מִמַּעֲמַקִּים קְרָאתִיךָ יְהוָה',
    transliteration: "mima'amakim krati'cha Adonai",
    translation: LocalizedText({
      'es': '«De lo profundo clamo a ti, Eterno.» El salmo de la vuelta (teshuvá): el eco de la llamada del grado primero.',
      'en': '"Out of the depths I cry to you, O Lord." The psalm of return (teshuvah): the echo of the cry from step one.',
      'de': '„Aus der Tiefe rufe ich zu dir, Ewiger.“ Der Psalm der Rückkehr (Teschuwa): das Echo des Rufs von Stufe eins.',
      'fr': '« Des profondeurs je crie vers toi, Éternel. » Le psaume du retour (teshouva) : l’écho de l’appel du premier degré.',
      'it': '«Dal profondo grido a te, o Eterno.» Il salmo del ritorno (teshuvah): l’eco del grido del primo gradino.',
      'zh': '「永恒者,我从深处向你呼求。」归回的诗篇(teshuvah):第一级呼求的回声。',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 11: teshuvá, retorno. Dedica un nudo por cada arrepentimiento y devuélvelo a su lugar.',
      'en': 'Kavanah of step 11: teshuvah, return. Dedicate one knot to each regret and return it to its place.',
      'de': 'Kavanah der Stufe 11: Teschuwa, Rückkehr. Widme jeder Reue einen Knoten und bringe sie an ihren Platz zurück.',
      'fr': 'Kavana du degré 11 : teshouva, le retour. Consacre un nœud à chaque regret et remets-le à sa place.',
      'it': 'Kavanah del grado 11: teshuvah, ritorno. Dedica un nodo a ogni rimpianto e rimettilo al suo posto.',
      'zh': '第11级的 kavanah:teshuvah,归回。为每一个遗憾献上一个结,把它送回原处。',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_131',
    title: LocalizedText({
      'es': 'Salmo 131 · Un Alma Sosegada',
      'en': 'Psalm 131 · A Quiet and Settled Soul',
      'de': 'Psalm 131 · Eine stille, beruhigte Seele',
      'fr': 'Psaume 131 · Une Âme apaisée',
      'it': 'Salmo 131 · Un’anima quieta e pacata',
      'zh': '诗篇131 · 安静平和的灵魂',
    }),
    originalScript: 'יְהוָה לֹא גָבַהּ לִבִּי וְלֹא־רָמוּ עֵינַי',
    transliteration: 'Adonai lo gavah libi ve-lo ramu einai',
    translation: LocalizedText({
      'es': '«Eterno, no se enalteció mi corazón; no se exaltaron mis ojos.» Como el niño destetado junto a su madre.',
      'en': '"Lord, my heart is not lifted up, nor are my eyes raised too high." Like a weaned child with its mother.',
      'de': '„Ewiger, mein Herz ist nicht hoch erhoben, und meine Augen sind nicht zu hoch gerichtet.“ Wie ein entwöhntes Kind bei seiner Mutter.',
      'fr': '« Éternel, mon cœur ne s’est pas enorgueilli ; mes yeux ne se sont pas élevés. » Comme l’enfant sevré auprès de sa mère.',
      'it': '«Eterno, il mio cuore non si è innalzato, né i miei occhi si sono levati troppo in alto.» Come un bambino svezzato con sua madre.',
      'zh': '「永恒者,我的心没有傲慢,我的眼没有高举。」如同断奶的孩子依偎在母亲怀中。',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 12: humildad apacible. La práctica aquieta el ego en lugar de inflarlo; revisa por qué cuentas.',
      'en': 'Kavanah of step 12: gentle humility. Practice quiets the ego instead of inflating it; examine why you count.',
      'de': 'Kavanah der Stufe 12: sanfte Demut. Praxis beruhigt das Ego, statt es aufzublähen; prüfe, warum du zählst.',
      'fr': 'Kavana du degré 12 : l’humilité paisible. La pratique apaise l’ego au lieu de le gonfler ; examine pourquoi tu comptes.',
      'it': 'Kavanah del grado 12: umiltà gentile. La pratica acquieta l’ego invece di gonfiarlo; esamina perché conti.',
      'zh': '第12级的 kavanah:温和的谦逊。修行使自我平静,而不是膨胀;审视你为何计数。',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_132',
    title: LocalizedText({
      'es': 'Salmo 132 · Recuerda, Eterno, a David',
      'en': 'Psalm 132 · Remember, O Lord, David',
      'de': 'Psalm 132 · Gedenke, Ewiger, Davids',
      'fr': 'Psaume 132 · Souviens-toi, Éternel, de David',
      'it': 'Salmo 132 · Ricorda, o Eterno, Davide',
      'zh': '诗篇132 · 永恒者,请纪念达味',
    }),
    originalScript:
        'שִׁיר הַמַּעֲלוֹת זָכְרָה יְהוָה לְדָוִד אֵת כָּל־עֳנִיּוֹ',
    transliteration: "Shir haMa'alot, zachrah Adonai leDavid et-kol-onyo",
    translation: LocalizedText({
      'es': '«Recuerda, Eterno, a David y toda su aflicción.» La memoria del pacto es el combustible de la práctica.',
      'en': '"Remember, Lord, David, all the hardship he endured." Memory of the covenant is the fuel of practice.',
      'de': '„Gedenke, Ewiger, Davids, all der Mühsal, die er ertrug.“ Die Erinnerung an den Bund ist der Treibstoff der Praxis.',
      'fr': '« Souviens-toi, Éternel, de David et de toute son affliction. » La mémoire de l’alliance est le carburant de la pratique.',
      'it': '«Ricorda, Eterno, Davide, tutta la fatica che ha sopportato.» La memoria dell’alleanza è il carburante della pratica.',
      'zh': '「永恒者,请纪念达味,以及他所受的一切磨难。」对盟约的记忆是修行的燃料。',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 13: recuerda una promesa que hiciste y renuévala en este nudo. Lo recordado se sostiene.',
      'en': 'Kavanah of step 13: remember a promise you made and renew it at this knot. What is remembered is upheld.',
      'de': 'Kavanah der Stufe 13: Erinnere dich an ein Versprechen, das du gegeben hast, und erneuere es an diesem Knoten. Was erinnert wird, wird bewahrt.',
      'fr': 'Kavana du degré 13 : souviens-toi d’une promesse que tu as faite et renouvelle-la à ce nœud. Ce qui est rappelé est soutenu.',
      'it': 'Kavanah del grado 13: ricorda una promessa che hai fatto e rinnovala a questo nodo. Ciò che viene ricordato viene sostenuto.',
      'zh': '第13级的 kavanah:记起你许下的一个承诺,并在这个结上重申它。被记住的,便被持守。',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_133',
    title: LocalizedText({
      'es': 'Salmo 133 · Qué Bueno es Habitar Juntos',
      'en': 'Psalm 133 · How Good It Is for Brothers to Dwell Together',
      'de': 'Psalm 133 · Wie gut ist es, wenn Brüder zusammenwohnen',
      'fr': 'Psaume 133 · Qu’il est bon d’habiter ensemble',
      'it': 'Salmo 133 · Com’è bello che i fratelli abitino insieme',
      'zh': '诗篇133 · 兄弟同居多么美好',
    }),
    originalScript: 'הִנֵּה מַה־טּוֹב וּמַה־נָּעִים שֶׁבֶת אַחִים גַּם־יָחַד',
    transliteration: 'hineh mah-tov umah-na\'im shevet achim gam-yachad',
    translation: LocalizedText({
      'es': '«¡Cuán bueno y cuán deleitable es que los hermanos habiten juntos!» Como el óleo sobre la cabeza, como el rocío de Hermón.',
      'en': '"Behold, how good and how pleasant it is for brothers to dwell together!" Like oil on the head, like the dew of Hermon.',
      'de': '„Siehe, wie gut und wie lieblich es ist, wenn Brüder einträchtig beieinander wohnen!“ Wie Öl auf dem Kopf, wie der Tau des Hermon.',
      'fr': '« Voici, combien il est bon et agréable que des frères habitent ensemble ! » Comme l’huile sur la tête, comme la rosée de l’Hermon.',
      'it': '«Ecco, com’è bello e com’è dolce che i fratelli abitino insieme!» Come l’olio sul capo, come la rugiada dell’Ermon.',
      'zh': '「看,兄弟同居,是多么美好、多么愉快!」如同头上的油,如同黑尔蒙的甘露。',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 14: dedica esta subida a alguien con quien practicas o por quien practicas. La cumbre no se alcanza solo.',
      'en': 'Kavanah of step 14: dedicate this ascent to someone you practice with or for. The summit is not reached alone.',
      'de': 'Kavanah der Stufe 14: Widme diesen Aufstieg jemandem, mit dem oder für den du übst. Der Gipfel wird nicht allein erreicht.',
      'fr': 'Kavana du degré 14 : consacre cette montée à quelqu’un avec qui tu pratiques ou pour qui tu pratiques. Le sommet ne s’atteint pas seul.',
      'it': 'Kavanah del grado 14: dedica questa salita a qualcuno con cui pratichi o per cui pratichi. La vetta non si raggiunge da soli.',
      'zh': '第14级的 kavanah:将这次攀登献给一个与你一同修行、或你为之修行的人。顶峰不是独自抵达的。',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_134',
    title: LocalizedText({
      'es': 'Salmo 134 · Bendecid al Eterno',
      'en': 'Psalm 134 · Bless the Lord',
      'de': 'Psalm 134 · Segnet den Ewigen',
      'fr': 'Psaume 134 · Bénissez l’Éternel',
      'it': 'Salmo 134 · Benedite l’Eterno',
      'zh': '诗篇134 · 请赞颂永恒者',
    }),
    originalScript:
        'בָּרְכוּ אֶת־יְהוָה כָּל־עַבְדֵי יְהוָה הַעֹמְדִים בְּבֵית יְהוָה',
    transliteration:
        'barechu et-Adonai kol-avdei Adonai ha-omdim beveit Adonai',
    translation: LocalizedText({
      'es': '«Bendecid al Eterno, todos siervos del Eterno, que estáis de noche en la casa del Eterno.» La cumbre se convierte en bendición.',
      'en': '"Bless the Lord, all you servants of the Lord, who stand by night in the house of the Lord." The summit turns into blessing.',
      'de': '„Segnet den Ewigen, alle Diener des Ewigen, die ihr nachts im Haus des Ewigen steht.“ Der Gipfel wird zu Segen.',
      'fr': '« Bénissez l’Éternel, vous tous, serviteurs de l’Éternel, qui vous tenez la nuit dans la maison de l’Éternel. » Le sommet se change en bénédiction.',
      'it': '«Benedite l’Eterno, voi tutti servi dell’Eterno, che state di notte nella casa dell’Eterno.» La vetta si trasforma in benedizione.',
      'zh': '「请赞颂永恒者,永恒者的众仆人,你们夜间站在永恒者的殿宇中。」顶峰化作祝福。',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 15: la última escalera mira hacia abajo para bendecir. Cierra el cordón enviando lo contado al mundo.',
      'en': 'Kavanah of step 15: the last stair looks down to bless. Close the cord by sending what was counted out into the world.',
      'de': 'Kavanah der Stufe 15: Die letzte Treppe blickt hinab, um zu segnen. Schließe die Schnur, indem du das Gezählte in die Welt hinaussendest.',
      'fr': 'Kavana du degré 15 : la dernière marche regarde vers le bas pour bénir. Ferme le cordon en envoyant ce qui a été compté vers le monde.',
      'it': 'Kavanah del grado 15: l’ultimo gradino guarda in basso per benedire. Chiudi il cordone inviando ciò che è stato contato nel mondo.',
      'zh': '第15级的 kavanah:最后一级台阶向下俯望,为了祝福。收束绳子,将所数的送入世界。',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
];

/// 13 Atributos de Misericordia — *Yud-Gimel Middot HaRachamim*
/// (Éxodo 34:6–7): 1 kavaná introductoria + 13 cuentas en tzitzit.
InstrumentTemplate _middot13() {
  const attributes = <String>[
    'Adonai',
    'Adonai',
    'El',
    'Rachum',
    'VeChanun',
    'Erech Apayim',
    'VeRav Chesed',
    'VeEmet',
    'Notzer Chesed LaAlafim',
    'Nosei Avon',
    'VeFesha',
    'VeChatat',
    'VeNakeh',
  ];
  const slugs = <String>[
    'adonai',
    'adonai_sheni',
    'el',
    'rachum',
    'vechanun',
    'erech_apayim',
    'verav_chesed',
    'veemet',
    'notzer_chesed_laalafim',
    'nosei_avon',
    'vefesha',
    'vechatat',
    'veinakeh',
  ];

  final nodes = <BeadNode>[
    _node(
      index: 0,
      id: 'middot_shamash',
      type: BeadNodeType.headTerminal,
      prayer: 'jewish_shamash_knot',
      sectionTitle: const LocalizedText({
        'es': 'Shamash · Nudo Maestro',
        'en': 'Shamash · Master Knot',
        'de': 'Schamasch · Meisterknoten',
        'fr': 'Shamash · Nœud maître',
        'it': 'Shamash · Nodo Maestro',
        'zh': 'Shamash · 主结',
      }),
    ),
    _node(
      index: 1,
      id: 'middot_kavanah',
      type: BeadNodeType.meditationHeader,
      prayer: 'middot_kavanah_intro',
      sectionTitle: const LocalizedText({
        'es': 'Kavaná · 13 Atributos de Misericordia',
        'en': 'Kavanah · 13 Attributes of Mercy',
        'de': 'Kavanah · 13 Attribute der Barmherzigkeit',
        'fr': 'Kavana · 13 Attributs de la Miséricorde',
        'it': 'Kavanah · 13 Attributi di Misericordia',
        'zh': 'Kavanah · 十三慈悲属性',
      }),
    ),
  ];

  for (var i = 1; i <= 13; i++) {
    final ordinal = i.toString().padLeft(2, '0');
    nodes.add(
      _node(
        index: i + 1,
        id: 'middot_bead_$ordinal',
        type: BeadNodeType.standardBead,
        prayer: 'middot_${ordinal}_${slugs[i - 1]}',
        sectionTitle: LocalizedText({
          'es': 'Atributo $i · ${attributes[i - 1]}',
          'en': 'Attribute $i · ${attributes[i - 1]}',
          'de': 'Attribut $i · ${attributes[i - 1]}',
          'fr': 'Attribut $i · ${attributes[i - 1]}',
          'it': 'Attributo $i · ${attributes[i - 1]}',
          'zh': '属性 $i · ${attributes[i - 1]}',
        }),
        beadNumber: i,
      ),
    );
  }

  return InstrumentTemplate(
    id: 'jewish_middot_13',
    name: const LocalizedText({
      'es': '13 Atributos de Misericordia (Yud-Gimel Middot)',
      'en': '13 Attributes of Mercy (Yud-Gimel Middot)',
      'de': '13 Attribute der Barmherzigkeit (Yud-Gimel Middot)',
      'fr': '13 Attributs de la Miséricorde (Yud-Gimel Middot)',
      'it': '13 Attributi di Misericordia (Yud-Gimel Middot)',
      'zh': '十三慈悲属性(Yud-Gimel Middot)',
    }),
    tradition: TraditionType.jewish,
    material: BeadMaterial.tzitzitWool,
    topology: InstrumentTopology.circularLoop,
    description: const LocalizedText({
      'es': 'Kavaná introductoria y los trece atributos de Éxodo 34:6–7 sobre el cordón de tzitzit: lana blanca y cordón azul tekhelet anudados juntos.',
      'en': 'An introductory kavanah and the thirteen attributes of Exodus 34:6–7 on the tzitzit cord: white wool and tekhelet blue knotted together.',
      'de': 'Eine einleitende Kavanah und die dreizehn Attribute aus Exodus 34,6–7 an der Zizit-Schnur: weiße Wolle und tekheletblauer Faden, miteinander verknotet.',
      'fr': 'Une kavana introductive et les treize attributs d’Exode 34,6-7 sur le cordon de tzitzit : laine blanche et cordon bleu tekhelet noués ensemble.',
      'it': 'Una kavanah introduttiva e i tredici attributi di Esodo 34,6–7 sul cordone di tzitzit: lana bianca e blu tekhelet annodati insieme.',
      'zh': '引导性的 kavanah 与出埃及记 34:6–7 的十三个属性,系于 tzitzit 绳上:白色羊毛与 tekhelet 蓝绳编结在一起。',
    }),
    nodes: nodes,
  );
}

/// Shir HaMa'alot — los 15 Salmos de Ascensión (120–134) e *hitbodedut*:
/// los quince grados del Templo en piedra de Jerusalén.
InstrumentTemplate _shirHaMaalot15() {
  final nodes = <BeadNode>[
    _node(
      index: 0,
      id: 'shir_hamaalot_shamash',
      type: BeadNodeType.headTerminal,
      prayer: 'jewish_shamash_knot',
      sectionTitle: const LocalizedText({
        'es': 'Shir HaMa\'alot · 15 Grados',
        'en': 'Shir HaMa\'alot · 15 Steps',
        'de': 'Shir HaMa\'alot · 15 Stufen',
        'fr': 'Shir HaMa’alot · 15 Degrés',
        'it': 'Shir HaMa’alot · 15 Gradini',
        'zh': 'Shir HaMa’alot · 十五级台阶',
      }),
    ),
  ];

  for (var step = 1; step <= 15; step++) {
    final psalm = 119 + step;
    nodes.add(
      _node(
        index: step,
        id: 'shir_hamaalot_step_$step',
        type: BeadNodeType.standardBead,
        prayer: 'shir_hamaalot_$psalm',
        sectionTitle: LocalizedText({
          'es': 'Grado $step · Salmo $psalm',
          'en': 'Step $step · Psalm $psalm',
          'de': 'Stufe $step · Psalm $psalm',
          'fr': 'Degré $step · Psaume $psalm',
          'it': 'Grado $step · Salmo $psalm',
          'zh': '台阶 $step · 诗篇 $psalm',
        }),
        beadNumber: step,
        subSection: (step - 1) ~/ 5,
      ),
    );
  }

  return InstrumentTemplate(
    id: 'jewish_shir_hamaalot_15',
    name: const LocalizedText({
      'es': 'Shir HaMa\'alot · Los 15 Salmos de Ascensión',
      'en': 'Shir HaMa\'alot · The 15 Psalms of Ascents',
      'de': 'Shir HaMa\'alot · Die 15 Aufstiegspsalmen',
      'fr': 'Shir HaMa’alot · Les 15 Psaumes des Montées',
      'it': 'Shir HaMa’alot · I 15 Salmi delle Ascese',
      'zh': 'Shir HaMa’alot · 十五首上行之诗',
    }),
    tradition: TraditionType.jewish,
    material: BeadMaterial.jerusalemStone,
    topology: InstrumentTopology.circularLoop,
    description: const LocalizedText({
      'es': 'Quince peldaños del Templo, de la angustia del Salmo 120 a la bendición del 134, tallados en caliza de Jerusalén: cada cuenta lleva su kavaná.',
      'en': 'Fifteen Temple steps, from the distress of Psalm 120 to the blessing of Psalm 134, carved in Jerusalem limestone: every knot carries its kavanah.',
      'de': 'Fünfzehn Tempelstufen, von der Bedrängnis des Psalms 120 bis zum Segen des Psalms 134, in Jerusalemer Kalkstein geschnitten: Jeder Knoten trägt seine Kavanah.',
      'fr': 'Quinze marches du Temple, de la détresse du Psaume 120 à la bénédiction du 134, taillées dans le calcaire de Jérusalem : chaque nœud porte sa kavana.',
      'it': 'Quindici gradini del Tempio, dall’angoscia del Salmo 120 alla benedizione del 134, scolpiti nella pietra calcarea di Gerusalemme: ogni nodo porta la sua kavanah.',
      'zh': '十五级圣殿台阶,从诗篇120的急难到诗篇134的祝福,刻在耶路撒冷石灰岩中:每一个结都带着它的 kavanah。',
    }),
    nodes: nodes,
  );
}
