/// The bilingual (ES + EN) pre-installed Korda catalog.
///
/// Everything here is handwritten Dart — no codegen, no external assets, no
/// network. The catalog is the product's soul: real Devanagari, Arabic, IAST,
/// Latin and Classical Greek sources with accurate Spanish and English
/// renderings, plus a contemplative note for every entry.
///
/// Cross-checked invariants (asserted by `test/seed_catalog_test.dart`):
/// * every `InstrumentTemplate.nodes[i].index == i`
/// * every `BeadNode.prayerContentId` exists in `buildDefaultPrayerContents()`
/// * every `LocalizedText` carries a non-empty `es` **and** `en` string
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
        });
      case RosaryMysterySet.sorrowful:
        return const LocalizedText({
          'es': 'Dolorosos',
          'en': 'Sorrowful',
          'de': 'Schmerzhafte',
        });
      case RosaryMysterySet.glorious:
        return const LocalizedText({
          'es': 'Gloriosos',
          'en': 'Glorious',
          'de': 'Glorreiche',
        });
      case RosaryMysterySet.luminous:
        return const LocalizedText({
          'es': 'Luminosos',
          'en': 'Luminous',
          'de': 'Lichtreiche',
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
      }),
    ),
  ];

  const dividerTitle = LocalizedText({
    'es': 'Bhava · Medicina del Buda',
    'en': 'Bhava · Medicine Buddha',
    'de': 'Bhava · Medizinbuddha',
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
    }),
    tradition: TraditionType.hinduBuddhist,
    material: BeadMaterial.rudraksha,
    topology: InstrumentTopology.circularLoop,
    reverseOnLoop: true,
    description: const LocalizedText({
      'es': 'Compasión y sanación alternadas: 53 cuentas de Chenrezig, el Buda de la Medicina, y 53 más antes de la dedicación.',
      'en': 'Compassion and healing interleaved: 53 beads of Chenrezig, the Medicine Buddha, then 53 more before the dedication.',
      'de': 'Mitgefühl und Heilung im Wechsel: 53 Perlen des Chenrezig, des Medizinbuddha, dann 53 weitere vor der Widmung.',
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
      }),
      beadNumber: 6,
    ),
  );

  for (var decade = 1; decade <= 5; decade++) {
    final sectionTitle = LocalizedText({
      'es': 'Misterio $decade · ${setLabel.es}',
      'en': 'Mystery $decade · ${setLabel.en}',
      'de': 'Geheimnis $decade · ${setLabel.de}',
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
      }),
    ),
  );

  return InstrumentTemplate(
    id: 'rosary_catholic',
    name: const LocalizedText({
      'es': 'Santo Rosario',
      'en': 'Holy Rosary',
      'de': 'Heiliger Rosenkranz',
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
              })
            : const LocalizedText({
                'es': 'Oración de Jesús',
                'en': 'Jesus Prayer',
                'de': 'Jesusgebet',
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
    }),
    tradition: TraditionType.christian,
    material: BeadMaterial.sandalwood,
    topology: InstrumentTopology.circularLoop,
    description: const LocalizedText({
      'es': 'Cien nudos de sándalo y un Kyrie cada veinticinco: la plegaria del corazón que se respira más que se reza.',
      'en': 'One hundred sandalwood knots with a Kyrie every twenty-five: the prayer of the heart, breathed more than spoken.',
      'de': 'Einhundert Sandelholzknoten mit einem Kyrie nach jeweils fünfundzwanzig: das Gebet des Herzens, mehr geatmet als gesprochen.',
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
      }),
    ),
  ];

  const phases = <String>['subhan_allah', 'alhamdulillah', 'allahu_akbar'];
  const phaseTitles = <LocalizedText>[
    LocalizedText({
      'es': 'Fase 1 · SubhanAllah',
      'en': 'Phase 1 · SubhanAllah',
      'de': 'Phase 1 · SubhanAllah',
    }),
    LocalizedText({
      'es': 'Fase 2 · Alhamdulillah',
      'en': 'Phase 2 · Alhamdulillah',
      'de': 'Phase 2 · Alhamdulillah',
    }),
    LocalizedText({
      'es': 'Fase 3 · Allahu Akbar',
      'en': 'Phase 3 · Allahu Akbar',
      'de': 'Phase 3 · Allahu Akbar',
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
    }),
    tradition: TraditionType.islamic,
    material: BeadMaterial.motherOfPearl,
    topology: InstrumentTopology.circularLoop,
    description: const LocalizedText({
      'es': 'Tres fases de treinta y tres dhikr en nácar, separadas por las cuentas divisorias, y el tahlil final en el imán.',
      'en': 'Three phases of thirty-three dhikr in mother of pearl, parted by the divider beads, closing with the tahlil on the imam bead.',
      'de': 'Drei Phasen von je dreiunddreißig Dhikr in Perlmutt, getrennt durch die Trennperlen, zum Schluss der Tahlil auf der Imam-Perle.',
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
    }),
    tradition: TraditionType.islamic,
    material: BeadMaterial.motherOfPearl,
    topology: InstrumentTopology.circularLoop,
    description: const LocalizedText({
      'es': 'El misbaha corto de treinta y tres cuentas que vuelve a empezar sin detenerse.',
      'en': 'The short thirty-three bead misbaha that simply begins again.',
      'de': 'Die kurze Misbaha mit dreiunddreißig Perlen, die einfach wieder von vorn beginnt.',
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
    }),
    LocalizedText({
      'es': 'Reflexión · Amor Fati',
      'en': 'Reflection · Amor Fati',
      'de': 'Reflexion · Amor Fati',
    }),
    LocalizedText({
      'es': 'Reflexión · Dicotomía del Control',
      'en': 'Reflection · Dichotomy of Control',
      'de': 'Reflexion · Dichotomie der Kontrolle',
    }),
    LocalizedText({
      'es': 'Reflexión · Premeditatio Malorum',
      'en': 'Reflection · Premeditatio Malorum',
      'de': 'Reflexion · Premeditatio Malorum',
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
      'es': 'Cuerda Estoica (20 Nodos)',
      'en': 'Stoic Focus Rope (20 Nodes)',
      'de': 'Stoische Schnur (20 Knoten)',
    }),
    tradition: TraditionType.secularStoic,
    material: BeadMaterial.matteBasalt,
    topology: InstrumentTopology.circularLoop,
    description: const LocalizedText({
      'es': 'Cuatro bloques de cinco reflexiones en basalto mate: Memento Mori, Amor Fati, Dicotomía del Control y Premeditatio Malorum.',
      'en': 'Four blocks of five reflections in matte basalt: Memento Mori, Amor Fati, the Dichotomy of Control and Premeditatio Malorum.',
      'de': 'Vier Blöcke von je fünf Reflexionen in mattem Basalt: Memento Mori, Amor Fati, die Dichotomie der Kontrolle und Premeditatio Malorum.',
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
    }),
    meditationNote: LocalizedText({
      'es': 'La cuenta del Gurú no se cuenta. Al asentarte en ella reconoces la cadena de maestros que te precede y recuerdas que no practicas solo: practicas dentro de una corriente viva.',
      'en': 'The Guru bead is not counted. Resting on it, you acknowledge the chain of teachers before you and remember that you do not practice alone: you practice inside a living current.',
      'de': 'Die Guru-Perle wird nicht gezählt. Während du auf ihr ruhst, erkennst du die Kette der Lehrerinnen und Lehrer vor dir an und erinnerst dich, dass du nicht allein übst: Du übst in einem lebendigen Strom.',
    }),
    originalScriptLanguage: ScriptSystem.devanagari,
  ),
  PrayerContent(
    id: 'gayatri_mantra',
    title: LocalizedText({
      'es': 'Mantra Gayatrí',
      'en': 'Gayatri Mantra',
      'de': 'Gayatri-Mantra',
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
      'es': 'Om. Meditamos en el esplendor del Sol divino, digno de ser elegido, a través de los tres mundos: tierra, atmósfera y cielo. Que esa luz despierte y guíe nuestros pensamientos.',
      'en': 'Om. We meditate upon the radiant splendour of the divine Sun, worthy of adoration, through the three worlds: earth, atmosphere and heaven. May that light awaken and guide our understanding.',
      'de': 'Om. Wir meditieren über den strahlenden Glanz der göttlichen Sonne, der Anbetung würdig, durch die drei Welten: Erde, Atmosphäre und Himmel. Möge dieses Licht unser Verstehen erwecken und leiten.',
    }),
    meditationNote: LocalizedText({
      'es': 'Gayatrí es la madre de los Vedas: el bhava no está en la boca sino en el pecho. Repite sin prisa y deja que la respiración marque el compás; al llegar a la cuenta 108 la sarta gira y desandas el camino sin cruzar nunca al Gurú.',
      'en': 'The Gayatri is the mother of the Vedas: its bhava lives in the chest, not on the lips. Repeat unhurriedly and let the breath set the pace; at bead 108 the cord turns and you retrace your path without ever crossing the Guru bead.',
      'de': 'Die Gayatri ist die Mutter der Veden: Ihr Bhava lebt in der Brust, nicht auf den Lippen. Wiederhole ohne Eile und lass den Atem den Takt setzen; bei Perle 108 wendet sich die Schnur, und du gehst deinen Weg zurück, ohne je die Guru-Perle zu überschreiten.',
    }),
    originalScriptLanguage: ScriptSystem.devanagari,
  ),
  PrayerContent(
    id: 'om_mani_padme_hum',
    title: LocalizedText({
      'es': 'Om Mani Padme Hum',
      'en': 'Om Mani Padme Hum',
      'de': 'Om Mani Padme Hum',
    }),
    originalScript: 'ॐ मणि पद्मे हूँ',
    transliteration: 'Oṃ maṇi padme hūṃ',
    translation: LocalizedText({
      'es': 'El mantra de la joya en el loto: la compasión iluminada que brota en medio del barro del mundo.',
      'en': 'The mantra of the jewel in the lotus: awakened compassion blossoming in the middle of the mud of the world.',
      'de': 'Das Mantra vom Juwel im Lotus: erwachtes Mitgefühl, das mitten im Schlamm der Welt erblüht.',
    }),
    meditationNote: LocalizedText({
      'es': 'Chenrezig, el Bodhisattva de la Compasión, escucha el sufrimiento del mundo. Cada sílaba limpia una capa: el orgullo, la envidia, la pasión, la ignorancia, la avaricia y el odio se disuelven en la sexta, que abre el corazón.',
      'en': 'Chenrezig, the Bodhisattva of Compassion, hears the suffering of the world. Each syllable clears a layer: pride, jealousy, passion, ignorance, greed and hatred dissolve into the sixth, which opens the heart.',
      'de': 'Chenrezig, der Bodhisattva des Mitgefühls, hört das Leiden der Welt. Jede Silbe löst eine Schicht: Stolz, Eifersucht, Leidenschaft, Unwissenheit, Gier und Hass lösen sich in der sechsten auf, die das Herz öffnet.',
    }),
    originalScriptLanguage: ScriptSystem.devanagari,
  ),
  PrayerContent(
    id: 'medicine_buddha_mantra',
    title: LocalizedText({
      'es': 'Mantra del Buda de la Medicina',
      'en': 'Medicine Buddha Mantra',
      'de': 'Mantra des Medizinbuddha',
    }),
    originalScript:
        'तद्यथा ॐ भैषज्ये भैषज्ये महा भैषज्ये भैषज्ये राज समुद्गते स्वाहा',
    transliteration: 'Tadyathā Oṃ bhaiṣajye bhaiṣajye mahā bhaiṣajye bhaiṣajye rāja samudgate svāhā',
    translation: LocalizedText({
      'es': 'Así sea: Om, sanador, sanador, gran sanador; el rey de la medicina ha llegado, ¡así sea!',
      'en': 'Thus it is: Om, healer, healer, great healer; the king of medicine has arisen, so be it!',
      'de': 'So ist es: Om, Heiler, Heiler, großer Heiler; der König der Medizin ist erschienen, so sei es!',
    }),
    meditationNote: LocalizedText({
      'es': 'Bhaiṣajyaguru es el azul lapislázuli de la sanación. Reza por tu propio cuerpo y por el de otros, sin elegir favoritos: el Buda de la Medicina no distingue entre merecedores.',
      'en': 'Bhaisajyaguru is the lapis-lazuli blue of healing. Pray for your own body and for the bodies of others without choosing favourites: the Medicine Buddha makes no distinction between the deserving.',
      'de': 'Bhaishajyaguru ist das Lapislazuli-Blau der Heilung. Bete für deinen eigenen Körper und für die Körper anderer, ohne Lieblinge zu wählen: Der Medizinbuddha unterscheidet nicht zwischen denen, die es verdienen.',
    }),
    originalScriptLanguage: ScriptSystem.devanagari,
  ),
  PrayerContent(
    id: 'dedication_prayer',
    title: LocalizedText({
      'es': 'Dedicación del mérito',
      'en': 'Dedication of Merit',
      'de': 'Widmung des Verdienstes',
    }),
    originalScript: 'དགེ་བ་འདི་ཡིས་འགྲོ་བ་ཐམས་ཅད་ལ་ཕན་པར་ཤོག',
    transliteration: 'Dge wa di yi dro wa tam che la phen par shog',
    translation: LocalizedText({
      'es': 'Por el mérito de esta práctica, que todos los seres reciban beneficio.',
      'en': 'By the merit of this practice, may every being receive benefit.',
      'de': 'Möge das Verdienst dieser Praxis jedem Wesen zugutekommen.',
    }),
    meditationNote: LocalizedText({
      'es': 'Ninguna sesión termina en ti. La dedicación entrega el mérito y evita que la práctica se vuelva una posesión más del yo.',
      'en': 'No session ends with you. The dedication hands the merit onward and keeps the practice from becoming one more possession of the self.',
      'de': 'Keine Sitzung endet bei dir. Die Widmung gibt das Verdienst weiter und bewahrt die Praxis davor, ein weiterer Besitz des Ichs zu werden.',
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
    }),
    originalScript: 'In nomine Patris, et Filii, et Spiritus Sancti. Amen.',
    transliteration: 'In nómine Pátris, et Fílii, et Spíritus Sáncti. Ámen.',
    translation: LocalizedText({
      'es': 'En el nombre del Padre, y del Hijo, y del Espíritu Santo. Amén.',
      'en': 'In the name of the Father, and of the Son, and of the Holy Spirit. Amen.',
      'de':
          'Im Namen des Vaters und des Sohnes und des Heiligen Geistes. Amen.',
    }),
    meditationNote: LocalizedText({
      'es': 'El umbral del Rosario. La mano traza la cruz sobre el cuerpo antes de que la boca diga nada: el gesto abre el espacio de la oración.',
      'en': 'The threshold of the Rosary. The hand traces the cross over the body before the mouth says a word: the gesture opens the space of prayer.',
      'de': 'Die Schwelle des Rosenkranzes. Die Hand zeichnet das Kreuz über den Körper, bevor der Mund ein Wort sagt: Die Geste öffnet den Raum des Gebets.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  const PrayerContent(
    id: 'apostles_creed',
    title: LocalizedText({
      'es': 'Credo de los Apóstoles',
      'en': 'Apostles Creed',
      'de': 'Apostolisches Glaubensbekenntnis',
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
    }),
    meditationNote: LocalizedText({
      'es': 'Antes de contar nada, el Rosario declara lo que se cree. El credo es el mapa; las decenas que siguen son el camino recorrido a pie.',
      'en': 'Before counting anything, the Rosary states what is believed. The creed is the map; the decades that follow are the road walked on foot.',
      'de': 'Bevor der Rosenkranz irgendetwas zählt, sagt er, was geglaubt wird. Das Glaubensbekenntnis ist die Landkarte; die folgenden Gesätze sind der zu Fuß gegangene Weg.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  const PrayerContent(
    id: 'pater_noster',
    title: LocalizedText({
      'es': 'Padre Nuestro',
      'en': 'Our Father',
      'de': 'Vaterunser',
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
    }),
    meditationNote: LocalizedText({
      'es': 'La cuenta grande que abre cada decena. Su tamaño en la cuerda recuerda que toda la decena cuelga de esta oración: primero el Padre, después los diez saludos.',
      'en': 'The large bead that opens every decade. Its size on the cord remembers that the whole decade hangs from this prayer: first the Father, then the ten greetings.',
      'de': 'Die große Perle, die jedes Gesätz eröffnet. Ihre Größe an der Schnur erinnert daran, dass das ganze Gesätz an diesem Gebet hängt: zuerst der Vater, dann die zehn Grüße.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  const PrayerContent(
    id: 'ave_maria',
    title: LocalizedText({
      'es': 'Ave María',
      'en': 'Hail Mary',
      'de': 'Ave Maria',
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
    }),
    meditationNote: LocalizedText({
      'es': 'La jaculatoria que se repite diez veces por decena. Al repetirla tanto, la mente se cansa de pensar y el corazón empieza a escuchar: ese cansancio es la puerta del Misterio.',
      'en': 'The prayer repeated ten times in every decade. Repeated so often, the mind tires of thinking and the heart begins to listen: that fatigue is the door of the Mystery.',
      'de': 'Das Gebet, das in jedem Gesätz zehnmal wiederholt wird. So oft wiederholt, wird der Geist des Denkens müde, und das Herz beginnt zu hören: Diese Müdigkeit ist die Tür des Geheimnisses.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  const PrayerContent(
    id: 'gloria_patri',
    title: LocalizedText({
      'es': 'Gloria al Padre',
      'en': 'Glory Be',
      'de': 'Ehre sei dem Vater',
    }),
    originalScript:
        'Gloria Patri, et Filio, et Spiritui Sancto. '
        'Sicut erat in principio, et nunc, et semper, '
        'et in saecula saeculorum. Amen.',
    translation: LocalizedText({
      'es': 'Gloria al Padre, y al Hijo, y al Espíritu Santo. Como era en el principio, ahora y siempre, por los siglos de los siglos. Amén.',
      'en': 'Glory be to the Father, and to the Son, and to the Holy Spirit. As it was in the beginning, is now, and ever shall be, world without end. Amen.',
      'de': 'Ehre sei dem Vater und dem Sohn und dem Heiligen Geist, wie im Anfang, so auch jetzt und alle Zeit und in Ewigkeit. Amen.',
    }),
    meditationNote: LocalizedText({
      'es': 'La doxología cierra el círculo: lo que empezó en el Padre vuelve al Padre. Es el punto donde la decena se entrega y la siguiente puede comenzar.',
      'en': 'The doxology closes the circle: what began in the Father returns to the Father. It is where the decade is handed over so the next one may begin.',
      'de': 'Die Doxologie schließt den Kreis: Was im Vater begann, kehrt zum Vater zurück. Dort wird das Gesätz übergeben, damit das nächste beginnen kann.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  const PrayerContent(
    id: 'fatima_prayer',
    title: LocalizedText({
      'es': 'Oración de Fátima',
      'en': 'Fatima Prayer',
      'de': 'Fatima-Gebet',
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
    }),
    meditationNote: LocalizedText({
      'es': 'Añadida en Fátima en 1917, la jaculatoria ensancha el Rosario de la propia vida a la de todos. No se reza solo por uno mismo.',
      'en': 'Added at Fatima in 1917, this invocation widens the Rosary from one life to every life. One does not pray only for oneself.',
      'de': '1917 in Fatima hinzugefügt, weitet diese Anrufung den Rosenkranz vom eigenen Leben auf jedes Leben. Man betet nicht nur für sich selbst.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  const PrayerContent(
    id: 'salve_regina',
    title: LocalizedText({
      'es': 'Salve Regina',
      'en': 'Hail Holy Queen',
      'de': 'Salve Regina',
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
    }),
    meditationNote: LocalizedText({
      'es': 'La oración de cierre devuelve al orante de la contemplación al mundo, pero de pie y con la mano de la Madre en el hombro.',
      'en': 'The closing prayer returns the pray-er from contemplation to the world, but on their feet and with the Mother hand on their shoulder.',
      'de': 'Das Schlussgebet bringt den Betenden aus der Betrachtung in die Welt zurück, aber auf seinen Füßen und mit der Hand der Mutter auf seiner Schulter.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  const PrayerContent(
    id: 'kyrie_eleison',
    title: LocalizedText({
      'es': 'Kyrie Eleison',
      'en': 'Kyrie Eleison',
      'de': 'Kyrie Eleison',
    }),
    originalScript: 'Κύριε ἐλέησον, Χριστὲ ἐλέησον, Κύριε ἐλέησον',
    transliteration: 'Kýrie eléison, Christé eléison, Kýrie eléison',
    translation: LocalizedText({
      'es': 'Señor, ten piedad; Cristo, ten piedad; Señor, ten piedad.',
      'en': 'Lord, have mercy; Christ, have mercy; Lord, have mercy.',
      'de': 'Herr, erbarme dich; Christus, erbarme dich; Herr, erbarme dich.',
    }),
    meditationNote: LocalizedText({
      'es': 'La fórmula más antigua de la liturgia cristiana y el descanso del chotki: aquí no se pide nada concreto, solo se reconoce la propia indigencia.',
      'en': 'The oldest formula of the Christian liturgy and the resting point of the chotki: nothing specific is asked here, only ones own neediness acknowledged.',
      'de': 'Die älteste Formel der christlichen Liturgie und der Ruhepunkt des Chotki: Hier wird nichts Bestimmtes erbeten, nur die eigene Bedürftigkeit anerkannt.',
    }),
    originalScriptLanguage: ScriptSystem.greek,
  ),
  const PrayerContent(
    id: 'jesus_prayer_greek',
    title: LocalizedText({
      'es': 'Oración de Jesús',
      'en': 'Jesus Prayer',
      'de': 'Jesusgebet',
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
    }),
    meditationNote: LocalizedText({
      'es': 'En el monte Athos la oración migra de la boca a la mente y de la mente al corazón, donde se vuelve continua y prescinde de las palabras. Los nudos del chotki solo acompañan ese descenso.',
      'en': 'On Mount Athos the prayer migrates from the lips to the mind and from the mind into the heart, where it becomes continuous and does without words. The knots of the chotki merely accompany that descent.',
      'de': 'Auf dem Berg Athos wandert das Gebet von den Lippen in den Geist und vom Geist ins Herz, wo es unaufhörlich wird und ohne Worte auskommt. Die Knoten des Chotki begleiten lediglich diesen Abstieg.',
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
    }),
    originalScript: 'Annuntiatio',
    translation: LocalizedText({
      'es': 'El ángel Gabriel anuncia a María que dará a luz al Hijo del Altísimo, y ella responde: hágase en mí según tu palabra.',
      'en': 'The angel Gabriel announces to Mary that she will bear the Son of the Most High, and she answers: let it be done unto me according to thy word.',
      'de': 'Der Engel Gabriel verkündet Maria, dass sie den Sohn des Höchsten gebären wird, und sie antwortet: Mir geschehe nach deinem Wort.',
    }),
    meditationNote: LocalizedText({
      'es': 'Contempla la escucha antes del sí. Toda vocación empieza por dejar entrar una palabra que no habíamos pedido.',
      'en': 'Contemplate the listening before the yes. Every vocation begins by letting in a word we never asked for.',
      'de': 'Betrachte das Hören vor dem Ja. Jede Berufung beginnt damit, ein Wort hereinzulassen, um das wir nie gebeten haben.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_joyful_2',
    title: LocalizedText({
      'es': 'La Visitación',
      'en': 'The Visitation',
      'de': 'Die Heimsuchung',
    }),
    originalScript: 'Visitatio',
    translation: LocalizedText({
      'es': 'María visita a su prima Isabel y, al saludarse, el niño salta en el vientre de Isabel y ambas prorrumpen en bendiciones.',
      'en': 'Mary visits her cousin Elizabeth, and at their greeting the child leaps in Elizabeths womb and both women break into blessing.',
      'de': 'Maria besucht ihre Verwandte Elisabet, und bei ihrer Begrüßung hüpft das Kind im Leib der Elisabet, und beide Frauen brechen in Segen aus.',
    }),
    meditationNote: LocalizedText({
      'es': 'La alegría que no se guarda se vuelve servicio. María camina por la montaña para llevar lo que ha recibido.',
      'en': 'Joy that is not hoarded turns into service. Mary walks into the hill country to carry what she has received.',
      'de': 'Freude, die nicht gehortet wird, wird zu Dienst. Maria geht in das Bergland, um zu tragen, was sie empfangen hat.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_joyful_3',
    title: LocalizedText({
      'es': 'La Natividad',
      'en': 'The Nativity',
      'de': 'Die Geburt',
    }),
    originalScript: 'Nativitas',
    translation: LocalizedText({
      'es': 'Jesús nace en Belén y es recostado en un pesebre, porque no había lugar para ellos en la posada.',
      'en': 'Jesus is born in Bethlehem and laid in a manger, because there was no room for them in the inn.',
      'de': 'Jesus wird in Betlehem geboren und in eine Krippe gelegt, weil in der Herberge kein Platz für sie war.',
    }),
    meditationNote: LocalizedText({
      'es': 'Dios elige la estrechez como cuna. Contempla la pobreza como lugar donde algo infinito cabe.',
      'en': 'God chooses narrowness as a cradle. Contemplate poverty as the place where something infinite fits.',
      'de': 'Gott wählt die Enge als Wiege. Betrachte die Armut als den Ort, an dem etwas Unendliches Platz findet.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_joyful_4',
    title: LocalizedText({
      'es': 'La Presentación',
      'en': 'The Presentation',
      'de': 'Die Darstellung im Tempel',
    }),
    originalScript: 'Praesentatio in Templo',
    translation: LocalizedText({
      'es': 'María y José presentan al Niño en el Templo, donde Simeón lo reconoce como luz de las naciones.',
      'en': 'Mary and Joseph present the Child in the Temple, where Simeon recognises him as a light for the nations.',
      'de': 'Maria und Josef bringen das Kind in den Tempel, wo Simeon es als Licht für die Völker erkennt.',
    }),
    meditationNote: LocalizedText({
      'es': 'Ofrecer es dejar de poseer. Simeón esperó toda una vida para ver lo que ahora sostiene en brazos.',
      'en': 'To offer is to stop possessing. Simeon waited a lifetime to see what he now holds in his arms.',
      'de': 'Darbringen heißt aufhören zu besitzen. Simeon wartete ein Leben lang darauf, zu sehen, was er nun in seinen Armen hält.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_joyful_5',
    title: LocalizedText({
      'es': 'El Hallazgo en el Templo',
      'en': 'The Finding in the Temple',
      'de': 'Die Auffindung im Tempel',
    }),
    originalScript: 'Inventio in Templo',
    translation: LocalizedText({
      'es': 'Tras tres días de búsqueda, María y José encuentran a Jesús en el Templo, sentado entre los doctores.',
      'en': 'After three days of searching, Mary and Joseph find Jesus in the Temple, sitting among the teachers.',
      'de': 'Nach drei Tagen der Suche finden Maria und Josef Jesus im Tempel, wie er unter den Lehrern sitzt.',
    }),
    meditationNote: LocalizedText({
      'es': 'La ansiedad de la búsqueda es parte del camino. La pérdida también educa a quien ama.',
      'en': 'The anxiety of the search is part of the road. Losing also educates the one who loves.',
      'de': 'Die Angst der Suche gehört zum Weg. Auch das Verlieren erzieht den, der liebt.',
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
    }),
    originalScript: 'Agonia in Horto',
    translation: LocalizedText({
      'es': 'Jesús ora en Getsemaní presa de angustia, y su sudor se vuelve como gotas de sangre que caen a la tierra.',
      'en': 'Jesus prays in Gethsemane in anguish, and his sweat becomes like drops of blood falling to the ground.',
      'de': 'Jesus betet in Getsemani in Angst, und sein Schweiß wird wie Blutstropfen, die zur Erde fallen.',
    }),
    meditationNote: LocalizedText({
      'es': 'Contempla la voluntad que se rinde sin dejar de temblar. El miedo no es lo contrario de la entrega.',
      'en': 'Contemplate a will that surrenders without ceasing to tremble. Fear is not the opposite of surrender.',
      'de': 'Betrachte einen Willen, der sich hingibt, ohne aufzuhören zu zittern. Angst ist nicht das Gegenteil von Hingabe.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_sorrowful_2',
    title: LocalizedText({
      'es': 'La Flagelación',
      'en': 'The Scourging at the Pillar',
      'de': 'Die Geißelung',
    }),
    originalScript: 'Flagellatio',
    translation: LocalizedText({
      'es': 'Jesús es atado a la columna y azotado por orden de Pilato.',
      'en': 'Jesus is bound to the pillar and scourged at the order of Pilate.',
      'de': 'Jesus wird an die Säule gebunden und auf Befehl des Pilatus gegeißelt.',
    }),
    meditationNote: LocalizedText({
      'es': 'El cuerpo importa. Aquí la devoción contempla el dolor físico sin adornos, tal como ocurre.',
      'en': 'The body matters. Here devotion contemplates physical pain without adornment, exactly as it happens.',
      'de': 'Der Körper zählt. Hier betrachtet die Andacht körperlichen Schmerz ohne Schmuck, genau so, wie er geschieht.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_sorrowful_3',
    title: LocalizedText({
      'es': 'La Coronación de Espinas',
      'en': 'The Crowning with Thorns',
      'de': 'Die Dornenkrönung',
    }),
    originalScript: 'Coronatio Spinis',
    translation: LocalizedText({
      'es': 'Los soldados tejen una corona de espinas, la colocan sobre su cabeza y se burlan llamándolo rey.',
      'en': 'The soldiers weave a crown of thorns, place it on his head and mock him, calling him king.',
      'de': 'Die Soldaten flechten eine Dornenkrone, setzen sie ihm auf den Kopf und verspotten ihn, indem sie ihn König nennen.',
    }),
    meditationNote: LocalizedText({
      'es': 'La burla convierte el poder en caricatura. Contempla al rey que no se defiende.',
      'en': 'Mockery turns power into caricature. Contemplate the king who offers no defence.',
      'de': 'Spott macht Macht zur Karikatur. Betrachte den König, der sich nicht verteidigt.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_sorrowful_4',
    title: LocalizedText({
      'es': 'El Camino del Calvario',
      'en': 'The Carrying of the Cross',
      'de': 'Die Kreuztragung',
    }),
    originalScript: 'Via Crucis',
    translation: LocalizedText({
      'es': 'Jesús carga con la cruz hacia el Gólgota y cae, se levanta y sigue, acompañado por Simón de Cirene.',
      'en': 'Jesus carries the cross toward Golgotha and falls, rises and goes on, accompanied by Simon of Cyrene.',
      'de': 'Jesus trägt das Kreuz nach Golgota und fällt, steht auf und geht weiter, begleitet von Simon von Kyrene.',
    }),
    meditationNote: LocalizedText({
      'es': 'El peso compartido es más ligero y sigue siendo el mismo peso. Acepta la ayuda ajena.',
      'en': 'A shared weight is lighter and remains the same weight. Accept the help of others.',
      'de': 'Ein geteiltes Gewicht ist leichter und bleibt dasselbe Gewicht. Nimm die Hilfe anderer an.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_sorrowful_5',
    title: LocalizedText({
      'es': 'La Crucifixión',
      'en': 'The Crucifixion',
      'de': 'Die Kreuzigung',
    }),
    originalScript: 'Crucifixio',
    translation: LocalizedText({
      'es': 'Jesús es crucificado en el Gólgota, junto a dos ladrones, y entrega el espíritu encomendando todo al Padre.',
      'en': 'Jesus is crucified at Golgotha between two thieves, and gives up his spirit, entrusting everything to the Father.',
      'de': 'Jesus wird auf Golgota zwischen zwei Räubern gekreuzigt und gibt seinen Geist auf, indem er alles dem Vater anvertraut.',
    }),
    meditationNote: LocalizedText({
      'es': 'El centro del Rosario es un fracaso visible. Contempla ahí, y no en el triunfo, la medida del amor.',
      'en': 'The centre of the Rosary is a visible failure. Contemplate the measure of love there, and not in triumph.',
      'de': 'Die Mitte des Rosenkranzes ist ein sichtbares Scheitern. Betrachte das Maß der Liebe dort, und nicht im Triumph.',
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
    }),
    originalScript: 'Resurrectio',
    translation: LocalizedText({
      'es': 'Al tercer día Jesús resucita de entre los muertos, y la piedra del sepulcro ha sido corrida.',
      'en': 'On the third day Jesus rises from the dead, and the stone of the tomb has been rolled away.',
      'de': 'Am dritten Tag steht Jesus von den Toten auf, und der Stein des Grabes ist weggerollt.',
    }),
    meditationNote: LocalizedText({
      'es': 'La muerte no tiene la última palabra. Contempla la novedad que irrumpe donde todo estaba cerrado.',
      'en': 'Death does not have the last word. Contemplate the newness that breaks in where everything was sealed.',
      'de': 'Der Tod hat nicht das letzte Wort. Betrachte das Neue, das dort einbricht, wo alles versiegelt war.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_glorious_2',
    title: LocalizedText({
      'es': 'La Ascensión',
      'en': 'The Ascension',
      'de': 'Die Himmelfahrt',
    }),
    originalScript: 'Ascensio',
    translation: LocalizedText({
      'es': 'Cuarenta días después, Jesús asciende al cielo ante sus discípulos y les envía a anunciar el Evangelio.',
      'en': 'Forty days later Jesus ascends into heaven before his disciples and sends them out to proclaim the Gospel.',
      'de': 'Vierzig Tage später fährt Jesus vor seinen Jüngern in den Himmel auf und sendet sie aus, das Evangelium zu verkünden.',
    }),
    meditationNote: LocalizedText({
      'es': 'Irse también es un modo de quedarse, si se deja una misión. Contempla la despedida que empodera.',
      'en': 'Leaving is also a way of staying, when a mission is left behind. Contemplate the farewell that empowers.',
      'de': 'Weggehen ist auch eine Weise zu bleiben, wenn eine Sendung zurückbleibt. Betrachte den Abschied, der ermächtigt.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_glorious_3',
    title: LocalizedText({
      'es': 'La Venida del Espíritu Santo',
      'en': 'The Descent of the Holy Spirit',
      'de': 'Die Herabkunft des Heiligen Geistes',
    }),
    originalScript: 'Descensus Spiritus Sancti',
    translation: LocalizedText({
      'es': 'Reunidos en Pentecostés, los discípulos reciben el Espíritu Santo en forma de lenguas de fuego.',
      'en': 'Gathered at Pentecost, the disciples receive the Holy Spirit in the form of tongues of fire.',
      'de': 'Zu Pfingsten versammelt, empfangen die Jünger den Heiligen Geist in Gestalt von Feuerzungen.',
    }),
    meditationNote: LocalizedText({
      'es': 'El miedo se vuelve palabra. Contempla a quien habla sin audiencia y con fuego.',
      'en': 'Fear becomes speech. Contemplate the one who speaks without an audience and with fire.',
      'de': 'Angst wird zu Sprache. Betrachte den, der ohne Publikum und mit Feuer spricht.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_glorious_4',
    title: LocalizedText({
      'es': 'La Asunción',
      'en': 'The Assumption',
      'de': 'Die Aufnahme Mariens in den Himmel',
    }),
    originalScript: 'Assumptio Beatae Mariae Virginis',
    translation: LocalizedText({
      'es': 'Terminado el curso de su vida terrena, María es elevada en cuerpo y alma a la gloria del cielo.',
      'en': 'Her earthly life completed, Mary is taken up body and soul into the glory of heaven.',
      'de': 'Nach Vollendung ihres Erdenlebens wird Maria mit Leib und Seele in die Herrlichkeit des Himmels aufgenommen.',
    }),
    meditationNote: LocalizedText({
      'es': 'El cuerpo que sostuvo al mundo es sostenido. La materia no es desechable.',
      'en': 'The body that held the world is held. Matter is not disposable.',
      'de': 'Der Leib, der die Welt hielt, wird gehalten. Materie ist nicht wegwerfbar.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_glorious_5',
    title: LocalizedText({
      'es': 'La Coronación de María',
      'en': 'The Coronation of Mary',
      'de': 'Die Krönung Mariens',
    }),
    originalScript: 'Coronatio Mariae',
    translation: LocalizedText({
      'es':
          'María es coronada Reina del cielo y de la tierra, junto a su Hijo.',
      'en': 'Mary is crowned Queen of heaven and earth, beside her Son.',
      'de': 'Maria wird neben ihrem Sohn zur Königin des Himmels und der Erde gekrönt.',
    }),
    meditationNote: LocalizedText({
      'es': 'El Rosario termina en una mujer de pie y coronada: la humildad, al final, es la única que reina.',
      'en': 'The Rosary ends with a woman standing and crowned: humility, in the end, is the only thing that reigns.',
      'de': 'Der Rosenkranz endet mit einer Frau, die steht und gekrönt ist: Demut ist am Ende das Einzige, was herrscht.',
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
    }),
    originalScript: 'Baptismus in Iordane',
    translation: LocalizedText({
      'es': 'Jesús es bautizado por Juan en el Jordán y el cielo se abre: este es mi Hijo amado.',
      'en': 'Jesus is baptised by John in the Jordan and the heavens open: this is my beloved Son.',
      'de': 'Jesus wird von Johannes im Jordan getauft, und der Himmel öffnet sich: Dies ist mein geliebter Sohn.',
    }),
    meditationNote: LocalizedText({
      'es': 'El agua reconoce antes que la voz. Contempla el comienzo público de una vida escondida.',
      'en': 'The water recognises before the voice does. Contemplate the public beginning of a hidden life.',
      'de': 'Das Wasser erkennt, bevor die Stimme es tut. Betrachte den öffentlichen Anfang eines verborgenen Lebens.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_luminous_2',
    title: LocalizedText({
      'es': 'Las Bodas de Caná',
      'en': 'The Wedding at Cana',
      'de': 'Die Hochzeit zu Kana',
    }),
    originalScript: 'Nuptiae in Cana Galilaeae',
    translation: LocalizedText({
      'es': 'En las bodas de Caná falta el vino, y a petición de su madre Jesús convierte el agua en vino.',
      'en': 'At the wedding of Cana the wine runs out, and at his mothers request Jesus turns water into wine.',
      'de': 'Bei der Hochzeit zu Kana geht der Wein aus, und auf die Bitte seiner Mutter hin verwandelt Jesus Wasser in Wein.',
    }),
    meditationNote: LocalizedText({
      'es': 'Lo ordinario se vuelve abundante. Contempla la alegría como milagro doméstico.',
      'en': 'The ordinary becomes abundant. Contemplate joy as a domestic miracle.',
      'de': 'Das Gewöhnliche wird überreich. Betrachte Freude als häusliches Wunder.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_luminous_3',
    title: LocalizedText({
      'es': 'El Anuncio del Reino',
      'en': 'The Proclamation of the Kingdom',
      'de': 'Die Verkündigung des Reiches Gottes',
    }),
    originalScript: 'Regnum Dei Annuntiatum',
    translation: LocalizedText({
      'es': 'Jesús recorre Galilea anunciando el Reino de Dios y llamando a la conversión.',
      'en': 'Jesus goes through Galilee proclaiming the Kingdom of God and calling for conversion.',
      'de': 'Jesus zieht durch Galiläa, verkündet das Reich Gottes und ruft zur Umkehr.',
    }),
    meditationNote: LocalizedText({
      'es': 'El Reino no se impone: se anuncia y se acerca. Contempla una predicación sin escoltas.',
      'en': 'The Kingdom is not imposed: it is announced and drawn near. Contemplate a preaching without escorts.',
      'de': 'Das Reich wird nicht aufgezwungen: Es wird verkündet und nahegebracht. Betrachte eine Verkündigung ohne Begleitung.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_luminous_4',
    title: LocalizedText({
      'es': 'La Transfiguración',
      'en': 'The Transfiguration',
      'de': 'Die Verklärung',
    }),
    originalScript: 'Transfiguratio',
    translation: LocalizedText({
      'es': 'En el monte Tabor el rostro de Jesús resplandece como el sol y sus vestidos se vuelven blancos como la luz.',
      'en': 'On Mount Tabor the face of Jesus shines like the sun and his garments become white as light.',
      'de': 'Auf dem Berg Tabor leuchtet das Antlitz Jesu wie die Sonne, und seine Kleider werden weiß wie das Licht.',
    }),
    meditationNote: LocalizedText({
      'es': 'La luz muestra brevemente lo que se sostiene siempre. Contempla el instante que sostiene la subida.',
      'en': 'The light briefly shows what always holds. Contemplate the instant that sustains the climb.',
      'de': 'Das Licht zeigt kurz, was immer trägt. Betrachte den Augenblick, der den Aufstieg stützt.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'mystery_luminous_5',
    title: LocalizedText({
      'es': 'La Institución de la Eucaristía',
      'en': 'The Institution of the Eucharist',
      'de': 'Die Einsetzung der Eucharistie',
    }),
    originalScript: 'Eucharistia Instituta',
    translation: LocalizedText({
      'es': 'En la Última Cena Jesús se entrega bajo las especies del pan y del vino y lava los pies de sus discípulos.',
      'en': 'At the Last Supper Jesus gives himself under the forms of bread and wine and washes the feet of his disciples.',
      'de': 'Beim Letzten Abendmahl gibt sich Jesus unter den Gestalten von Brot und Wein hin und wäscht seinen Jüngern die Füße.',
    }),
    meditationNote: LocalizedText({
      'es': 'La víspera de la traición, el Maestro se arrodilla. Contempla el servicio que se adelanta al dolor.',
      'en': 'On the eve of betrayal, the Master kneels. Contemplate the service that comes before the suffering.',
      'de': 'Am Vorabend des Verrats kniet der Meister nieder. Betrachte den Dienst, der dem Leiden vorausgeht.',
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
    }),
    originalScript: 'بِسْمِ ٱللَّٰهِ ٱلرَّحْمَٰنِ ٱلرَّحِيمِ',
    transliteration: 'Bismillāhi r-raḥmāni r-raḥīm',
    translation: LocalizedText({
      'es': 'En el nombre de Dios, el Misericordioso, el Compasivo.',
      'en': 'In the name of God, the Most Merciful, the Most Compassionate.',
      'de': 'Im Namen Gottes, des Allerbarmers, des Barmherzigen.',
    }),
    meditationNote: LocalizedText({
      'es': 'Todo acto comienza nombrando la fuente. Antes de contar la primera cuenta, la intención ya está dicha.',
      'en': 'Every act begins by naming the source. Before the first bead is counted, the intention is already spoken.',
      'de': 'Jede Handlung beginnt damit, die Quelle zu benennen. Bevor die erste Perle gezählt wird, ist die Absicht schon ausgesprochen.',
    }),
    originalScriptLanguage: ScriptSystem.arabic,
  ),
  PrayerContent(
    id: 'subhan_allah',
    title: LocalizedText({
      'es': 'SubhanAllah',
      'en': 'SubhanAllah',
      'de': 'SubhanAllah',
    }),
    originalScript: 'سُبْحَانَ ٱللَّٰهِ',
    transliteration: 'Subḥān Allāh',
    translation: LocalizedText({
      'es': 'Gloria a Dios: libre de toda imperfección.',
      'en': 'Glory be to God: free of every imperfection.',
      'de': 'Preis sei Gott: frei von jeder Unvollkommenheit.',
    }),
    meditationNote: LocalizedText({
      'es': 'La primera fase libera la lengua de la queja. Treinta y tres veces se recuerda que la realidad no nos debe nada.',
      'en': 'The first phase frees the tongue from complaint. Thirty-three times one remembers that reality owes us nothing.',
      'de': 'Die erste Phase befreit die Zunge von der Klage. Dreiunddreißigmal erinnert man sich, dass die Wirklichkeit uns nichts schuldet.',
    }),
    originalScriptLanguage: ScriptSystem.arabic,
  ),
  PrayerContent(
    id: 'alhamdulillah',
    title: LocalizedText({
      'es': 'Alhamdulillah',
      'en': 'Alhamdulillah',
      'de': 'Alhamdulillah',
    }),
    originalScript: 'ٱلْحَمْدُ لِلَّٰهِ',
    transliteration: 'Al-ḥamdu li-llāh',
    translation: LocalizedText({
      'es': 'Toda alabanza y toda gratitud pertenecen a Dios.',
      'en': 'All praise and all gratitude belong to God.',
      'de': 'Alles Lob und aller Dank gebühren Gott.',
    }),
    meditationNote: LocalizedText({
      'es': 'La segunda fase es la del agradecimiento, que no depende de que las cosas vayan bien. La cuenta divisoria marca el cambio de rumbo interior.',
      'en': 'The second phase is gratitude, which does not depend on things going well. The divider bead marks the change of inner direction.',
      'de': 'Die zweite Phase ist Dankbarkeit, die nicht davon abhängt, dass die Dinge gut laufen. Die Trennperle markiert den Wechsel der inneren Richtung.',
    }),
    originalScriptLanguage: ScriptSystem.arabic,
  ),
  PrayerContent(
    id: 'allahu_akbar',
    title: LocalizedText({
      'es': 'Allahu Akbar',
      'en': 'Allahu Akbar',
      'de': 'Allahu Akbar',
    }),
    originalScript: 'ٱللَّٰهُ أَكْبَرُ',
    transliteration: 'Allāhu Akbar',
    translation: LocalizedText({
      'es': 'Dios es más grande: más grande que cualquier cosa que pueda imaginarse.',
      'en': 'God is greater: greater than anything that can be imagined.',
      'de': 'Gott ist größer: größer als alles, was man sich vorstellen kann.',
    }),
    meditationNote: LocalizedText({
      'es': 'La tercera fase desactiva la medida propia. Lo que contamos se vuelve pequeño frente a lo que se nombra.',
      'en': 'The third phase switches off our own measure. What we count shrinks before what is named.',
      'de': 'Die dritte Phase schaltet unser eigenes Maß aus. Was wir zählen, schrumpft vor dem, was benannt wird.',
    }),
    originalScriptLanguage: ScriptSystem.arabic,
  ),
  PrayerContent(
    id: 'tahlil',
    title: LocalizedText({
      'es': 'Tahlil · La ilaha illallah',
      'en': 'Tahlil · La ilaha illallah',
      'de': 'Tahlil · La ilaha illallah',
    }),
    originalScript: 'لَا إِلَٰهَ إِلَّا ٱللَّٰهُ',
    transliteration: 'Lā ilāha illā Allāh',
    translation: LocalizedText({
      'es': 'No hay más dios que Dios.',
      'en': 'There is no god but God.',
      'de': 'Es gibt keinen Gott außer Gott.',
    }),
    meditationNote: LocalizedText({
      'es': 'El tahlil cierra las tres fases sobre la cuenta del imán, la que no se cuenta. El misbaha vuelve al principio sin haber terminado nunca del todo.',
      'en': 'The tahlil closes the three phases on the imam bead, the one that is not counted. The misbaha returns to the beginning without ever quite finishing.',
      'de': 'Der Tahlil schließt die drei Phasen auf der Imam-Perle, derjenigen, die nicht gezählt wird. Die Misbaha kehrt an den Anfang zurück, ohne je ganz zu enden.',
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
    }),
    originalScript: 'Τῶν ὄντων τὰ μέν ἐστιν ἐφ’ ἡμῖν, τὰ δὲ οὐκ ἐφ’ ἡμῖν.',
    transliteration: 'Tōn ontōn ta men estin eph’ hēmin, ta de ouk eph’ hēmin.',
    translation: LocalizedText({
      'es': 'De las cosas que existen, unas dependen de nosotros y otras no. (Epicteto, Enquiridión 1.1)',
      'en': 'Of things that exist, some depend on us and some do not. (Epictetus, Enchiridion 1.1)',
      'de': 'Von den Dingen, die es gibt, hängen einige von uns ab und andere nicht. (Epiktet, Handbüchlein 1,1)',
    }),
    meditationNote: LocalizedText({
      'es': 'La piedra angular no se cuenta: en ella solo se asienta la intención de la práctica. Antes de empezar, se acepta la regla del juego.',
      'en': 'The keystone is not counted: it is where the intention of the practice rests. Before beginning, one accepts the rule of the game.',
      'de': 'Der Schlussstein wird nicht gezählt: Auf ihm ruht die Absicht der Praxis. Bevor du beginnst, nimm die Spielregel an.',
    }),
    originalScriptLanguage: ScriptSystem.greek,
  ),
  PrayerContent(
    id: 'stoic_memento_mori',
    title: LocalizedText({
      'es': 'Memento Mori',
      'en': 'Memento Mori',
      'de': 'Memento Mori',
    }),
    originalScript: 'Cotidie morimur, cotidie enim demitur aliqua pars vitae.',
    translation: LocalizedText({
      'es': 'Morimos cada día: cada día se nos quita una parte de la vida. (Séneca, Epístolas 24.20)',
      'en': 'We die every day: every day some part of life is taken from us. (Seneca, Letters 24.20)',
      'de': 'Wir sterben jeden Tag: Jeden Tag wird uns ein Teil des Lebens genommen. (Seneca, Briefe 24,20)',
    }),
    meditationNote: LocalizedText({
      'es': 'No es una amenaza sino un filtro: si hoy fuera el último día, ¿qué de lo que me preocupa seguiría importando? Repite la cuenta y examina la respuesta.',
      'en': 'This is not a threat but a filter: if today were the last day, which of my worries would still matter? Repeat the bead and examine the answer.',
      'de': 'Dies ist keine Drohung, sondern ein Filter: Wenn heute der letzte Tag wäre, welche meiner Sorgen würden noch zählen? Wiederhole die Perle und prüfe die Antwort.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'stoic_amor_fati',
    title: LocalizedText({
      'es': 'Amor Fati',
      'en': 'Amor Fati',
      'de': 'Amor Fati',
    }),
    originalScript: 'Ducunt volentem fata, nolentem trahunt.',
    translation: LocalizedText({
      'es': 'El destino guía al que consiente y arrastra al que se resiste. (Cleantes, citado por Séneca, Epístolas 107.11)',
      'en': 'Fate leads the willing and drags the unwilling. (Cleanthes, quoted by Seneca, Letters 107.11)',
      'de': 'Das Schicksal führt den Willigen und zieht den Unwilligen mit sich. (Kleanthes, zitiert von Seneca, Briefe 107,11)',
    }),
    meditationNote: LocalizedText({
      'es': 'No se trata de resignarse sino de querer lo que ya está ocurriendo. La resistencia es el sufrimiento añadido al hecho.',
      'en': 'This is not resignation but wanting what is already happening. Resistance is the suffering added on top of the fact.',
      'de': 'Hier geht es nicht um Resignation, sondern darum, zu wollen, was bereits geschieht. Widerstand ist das Leiden, das zur Tatsache hinzukommt.',
    }),
    originalScriptLanguage: ScriptSystem.latin,
  ),
  PrayerContent(
    id: 'stoic_dichotomy',
    title: LocalizedText({
      'es': 'Dicotomía del Control',
      'en': 'Dichotomy of Control',
      'de': 'Dichotomie der Kontrolle',
    }),
    originalScript: 'Ταράσσει τοὺς ἀνθρώπους οὐ τὰ πράγματα, ἀλλὰ τὰ περὶ τῶν πραγμάτων δόγματα.',
    transliteration: 'Tarassei tous anthrōpous ou ta pragmata, alla ta peri tōn pragmatōn dogmata.',
    translation: LocalizedText({
      'es': 'No son las cosas las que perturban a los hombres, sino las opiniones que tienen de ellas. (Epicteto, Enquiridión 5)',
      'en': 'Men are disturbed not by things, but by the views they take of them. (Epictetus, Enchiridion 5)',
      'de': 'Nicht die Dinge beunruhigen die Menschen, sondern die Ansichten, die sie von ihnen haben. (Epiktet, Handbüchlein 5)',
    }),
    meditationNote: LocalizedText({
      'es': 'Separa en dos columnas: lo que está en tu mano y lo que no. Todo el esfuerzo va a la primera; la segunda solo se observa.',
      'en': 'Split it into two columns: what is in your power and what is not. All effort goes to the first; the second is only observed.',
      'de': 'Teile es in zwei Spalten: was in deiner Macht steht und was nicht. Alle Mühe gilt der ersten; die zweite wird nur beobachtet.',
    }),
    originalScriptLanguage: ScriptSystem.greek,
  ),
  PrayerContent(
    id: 'stoic_premeditatio',
    title: LocalizedText({
      'es': 'Premeditatio Malorum',
      'en': 'Premeditatio Malorum',
      'de': 'Premeditatio Malorum',
    }),
    originalScript: 'Οἷα ἂν πολλάκις φαντασθῇς, τοιαύτη σοι ἔσται ἡ διάνοια· βάπτεται γὰρ ὑπὸ τῶν φαντασιῶν ἡ ψυχή.',
    transliteration: 'Hoia an pollakis phantasthēs, toiautē soi estai hē dianoia; baptetai gar hypo tōn phantasiōn hē psychē.',
    translation: LocalizedText({
      'es': 'Cualesquiera sean las cosas que imagines con frecuencia, tal será tu mente: el alma se tiñe del color de sus pensamientos. (Marco Aurelio, Meditaciones 5.16)',
      'en': 'Whatever you imagine often, so your mind will become: the soul is dyed with the colour of its thoughts. (Marcus Aurelius, Meditations 5.16)',
      'de': 'Was du dir oft vorstellst, so wird dein Geist werden: Die Seele wird von der Farbe ihrer Gedanken gefärbt. (Mark Aurel, Selbstbetrachtungen 5,16)',
    }),
    meditationNote: LocalizedText({
      'es': 'Ensaya por adelantado la pérdida y la dificultad para llegar a ellas sin sorpresa. La misma facultad de imaginar que crea el miedo puede crear la calma.',
      'en': 'Rehearse loss and difficulty in advance so you meet them without surprise. The same power of imagination that creates fear can create calm.',
      'de': 'Übe Verlust und Schwierigkeit im Voraus ein, damit du ihnen ohne Überraschung begegnest. Dieselbe Vorstellungskraft, die Angst erzeugt, kann Ruhe erzeugen.',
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
    }),
    originalScript: 'שַׁמָּשׁ',
    transliteration: 'Shamash',
    translation: LocalizedText({
      'es': 'El nudo maestro que abre y cierra el cordón: no se cuenta, marca el umbral entre una ronda y la siguiente.',
      'en': 'The master knot that opens and closes the cord: it is not counted, it marks the threshold between one round and the next.',
      'de': 'Der Meisterknoten, der die Schnur öffnet und schließt: Er wird nicht gezählt, er markiert die Schwelle zwischen einer Runde und der nächsten.',
    }),
    meditationNote: LocalizedText({
      'es': 'Al tocar el shamash se recoge lo recitado y se vuelve a empezar: como quien cierra la puerta antes de entrar de nuevo.',
      'en': 'Touching the shamash gathers in what was recited and begins again: like closing the door before entering once more.',
      'de': 'Den Schamasch zu berühren sammelt ein, was rezitiert wurde, und beginnt von neuem: wie eine Tür zu schließen, bevor man wieder eintritt.',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'middot_kavanah_intro',
    title: LocalizedText({
      'es': 'Kavaná · Los 13 Atributos de Misericordia',
      'en': 'Kavanah · The 13 Attributes of Mercy',
      'de': 'Kavanah · Die 13 Attribute der Barmherzigkeit',
    }),
    originalScript: 'יְהוָה יְהוָה אֵל רַחוּם וְחַנּוּן',
    transliteration: 'Adonai, Adonai, El rachum ve-chanun',
    translation: LocalizedText({
      'es': '«Adonai, Adonai, Dios compasivo y misericordioso, tardo para la ira y abundante en misericordia y verdad.» (Éxodo 34:6)',
      'en': '"The Lord, the Lord, a God merciful and gracious, slow to anger and abounding in steadfast love and truth." (Exodus 34:6)',
      'de': '„Adonai, Adonai, ein Gott, barmherzig und gnädig, langsam zum Zorn und reich an beständiger Liebe und Wahrheit.“ (Exodus 34,6)',
    }),
    meditationNote: LocalizedText({
      'es': 'Cabeza parlante: este paso no se cuenta. Se fija la intención antes de recorrer los trece atributos que Moisés vio al volver del Sinaí.',
      'en': 'Speaking head: this step is not counted. Set the intention before walking the thirteen attributes Moses saw on his return from Sinai.',
      'de': 'Sprechender Kopf: Dieser Schritt wird nicht gezählt. Lege die Absicht fest, bevor du die dreizehn Attribute durchschreitest, die Mose bei seiner Rückkehr vom Sinai sah.',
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
    noteEs: 'Se abre la cuenta con el Nombre: antes de pedir, se nombra a Quien se llama.',
    noteEn: 'The bead opens with the Name: before asking, one names the One being called.',
    noteDe: 'Die Perle öffnet mit dem Namen: Bevor man bittet, nennt man den, der angerufen wird.',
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
    noteEs: 'Como quien llama dos veces a una puerta cerrada: la insistencia ya es una forma de fe.',
    noteEn: 'Like knocking twice on a closed door: insistence is already a form of faith.',
    noteDe: 'Wie zweimal an eine geschlossene Tür klopfen: Das Beharren ist schon eine Form von Glauben.',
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
    noteEs: 'El poder que se somete al encuentro: la fuerza infinita eligiendo ser alcanzable.',
    noteEn: 'Power that submits to encounter: infinite strength choosing to be reachable.',
    noteDe: 'Die Macht, die sich der Begegnung beugt: unendliche Stärke, die sich dafür entscheidet, erreichbar zu sein.',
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
    noteEs: 'La compasión judía no es idea sino entraña: se siente antes de entenderse.',
    noteEn: 'Jewish compassion is not an idea but a womb: it is felt before it is understood.',
    noteDe: 'Jüdische Barmherzigkeit ist keine Idee, sondern ein Schoß: Sie wird gefühlt, bevor sie verstanden wird.',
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
    noteEs: 'La gracia no se negocia: llega antes que el cálculo de si la merecemos.',
    noteEn: 'Grace is not negotiated: it arrives before any calculation of whether we deserve it.',
    noteDe: 'Gnade wird nicht verhandelt: Sie kommt an, bevor wir berechnen, ob wir sie verdienen.',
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
    noteEs: 'Erech apayim es "largo de nariz": la ira tarda en llegar y deja tiempo para volver.',
    noteEn: 'Erech apayim is "long of nostril": anger is slow to arrive and leaves time to return.',
    noteDe: 'Erech Apayim heißt „lang von Nase“: Der Zorn kommt langsam und lässt Zeit zur Umkehr.',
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
    noteEs: 'Chesed es el amor que sigue fiel cuando ya no conviene: se recita hacia quien no lo devuelve.',
    noteEn: 'Chesed is the love that stays faithful when it no longer pays: recite it toward one who does not return it.',
    noteDe: 'Chesed ist die Liebe, die treu bleibt, wenn es sich nicht mehr lohnt: Sprich sie zu dem hin, der sie nicht erwidert.',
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
    noteEs: 'Emet es fidelidad a la palabra dada; la práctica diaria también es una promesa que se cumple.',
    noteEn: 'Emet is fidelity to the given word; the daily practice is also a promise kept.',
    noteDe: 'Emet ist Treue zum gegebenen Wort; die tägliche Praxis ist auch ein gehaltenes Versprechen.',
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
    noteEs: 'Lo que se siembra hoy no se gasta hoy: el mérito sobrevive a quien lo sembró.',
    noteEn: 'What is sown today is not spent today: the merit outlives the one who sowed it.',
    noteDe: 'Was heute gesät wird, wird nicht heute verbraucht: Der Verdienst überlebt den, der ihn gesät hat.',
  ),
  _middot(
    '10',
    'nosei_avon',
    'נֹשֵׂא עָוֹן',
    'Nosei Avon',
    'Nosei Avon',
    es: 'Que perdona la iniquidad deliberada.',
    en: 'Who forgives iniquity.',
    de: 'Der die vorsätzliche Schuld vergibt.',
    noteEs: 'Nosei es "que carga": el peso no se borra, se toma a cuestas.',
    noteEn: 'Nosei means "who carries": the weight is not erased, it is shouldered.',
    noteDe: 'Nosei heißt „der trägt“: Das Gewicht wird nicht ausgelöscht, es wird geschultert.',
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
    noteEs: 'Ni la rebeldía más consciente queda fuera del alcance de este atributo.',
    noteEn: 'Not even the most conscious rebellion falls outside the reach of this attribute.',
    noteDe: 'Nicht einmal der bewussteste Aufruhr fällt außerhalb der Reichweite dieses Attributs.',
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
    noteEs: 'También lo hecho sin querer pesa; también eso se puede devolver.',
    noteEn:
        'What was done without meaning also weighs; that too can be returned.',
    noteDe: 'Auch was ungewollt geschah, wiegt schwer; auch das kann zurückgegeben werden.',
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
    noteEs: 'El perdón pide parte: נֹקֵה נוֹקֵה — se absuelve al que se limpia. El último nudo cierra la cuenta.',
    noteEn: 'Forgiveness asks its share: nokeh nokeh — the one who cleanses themselves is absolved. The last knot closes the count.',
    noteDe: 'Vergebung verlangt ihren Teil: Nokeh Nokeh — freigesprochen wird, wer sich selbst reinigt. Der letzte Knoten schließt die Zählung.',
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
  required String noteEs,
  required String noteEn,
  required String noteDe,
}) => PrayerContent(
  id: 'middot_${ordinal}_$slug',
  title: LocalizedText({
    'es': 'Atributo $ordinal · $name',
    'en': 'Attribute $ordinal · $name',
    'de': 'Attribut $ordinal · $name',
  }),
  originalScript: hebrew,
  transliteration: transliteration,
  translation: LocalizedText({'es': es, 'en': en, 'de': de}),
  meditationNote: LocalizedText({'es': noteEs, 'en': noteEn, 'de': noteDe}),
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
    }),
    originalScript: 'שִׁיר הַמַּעֲלוֹת אֶל־יְהוָה צָרַתִי קָרָאתִי',
    transliteration: "Shir haMa'alot, el-Adonai tsarati karati",
    translation: LocalizedText({
      'es': '«Al Eterno clamé en mi angustia, y él me respondió.» El primer peldaño parte desde el apuro real en que uno se encuentra.',
      'en': '"Out of my distress I called to the Lord, and he answered me." The first step departs from the real distress one is in.',
      'de': '„Aus meiner Bedrängnis rief ich zum Ewigen, und er antwortete mir.“ Die erste Stufe geht von der wirklichen Bedrängnis aus, in der man sich befindet.',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 1: no se sube fingiendo calma; se empieza por donde uno realmente está. Respira y nombra tu angustia antes del primer nudo.',
      'en': 'Kavanah of step 1: one does not climb pretending calm; one begins where one truly is. Breathe and name your distress before the first knot.',
      'de': 'Kavanah der Stufe 1: Man steigt nicht hinauf, indem man Ruhe vortäuscht; man beginnt dort, wo man wirklich ist. Atme und benenne deine Bedrängnis vor dem ersten Knoten.',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_121',
    title: LocalizedText({
      'es': 'Salmo 121 · Mis Ojos a los Montes',
      'en': 'Psalm 121 · My Eyes to the Mountains',
      'de': 'Psalm 121 · Meine Augen zu den Bergen',
    }),
    originalScript: 'שִׁיר הַמַּעֲלוֹת אֶשָּׂא עֵינַי אֶל־הֶהָרִים',
    transliteration: "Shir haMa'alot, esa einai el-heharim",
    translation: LocalizedText({
      'es': '«Alzo mis ojos a los montes: ¿de dónde vendrá mi auxilio?» El auxilio viene del Creador que hizo los montes.',
      'en': '"I lift my eyes to the mountains: where will my help come from?" Help comes from the Maker of the mountains.',
      'de': '„Ich hebe meine Augen zu den Bergen: Woher wird meine Hilfe kommen?“ Hilfe kommt vom Schöpfer, der die Berge gemacht hat.',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 2: levanta la mirada fuera del bucle de las preocupaciones. Cada nudo es una mirada hacia arriba.',
      'en': 'Kavanah of step 2: lift the gaze out of the worry loop. Every knot is one look upward.',
      'de': 'Kavanah der Stufe 2: Hebe den Blick aus der Sorgenschleife. Jeder Knoten ist ein Blick nach oben.',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_122',
    title: LocalizedText({
      'es': 'Salmo 122 · La Alegría de Jerusalén',
      'en': 'Psalm 122 · The Joy of Jerusalem',
      'de': 'Psalm 122 · Die Freude Jerusalems',
    }),
    originalScript: 'שִׁיר הַמַּעֲלוֹת שָׂמַחְתִּי בְּאֹמְרִים לִי',
    transliteration: "Shir haMa'alot, samachti be'omrim li",
    translation: LocalizedText({
      'es': '«Me alegré cuando me dijeron: vamos a la casa del Eterno.» La subida es también camino en común.',
      'en': '"I was glad when they said to me: let us go to the house of the Lord." The ascent is also a road walked together.',
      'de': '„Ich freute mich, als sie zu mir sagten: Lasst uns zum Haus des Ewigen gehen.“ Der Aufstieg ist auch ein gemeinsam gegangener Weg.',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 3: fija hoy tu hora y tu lugar de práctica, como quien camina a una casa que lo espera.',
      'en': 'Kavanah of step 3: fix today your hour and place of practice, like one walking to a house that awaits them.',
      'de': 'Kavanah der Stufe 3: Lege heute deine Stunde und deinen Ort der Praxis fest, wie jemand, der zu einem Haus geht, das ihn erwartet.',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_123',
    title: LocalizedText({
      'es': 'Salmo 123 · Los Ojos Puestos en Ti',
      'en': 'Psalm 123 · Unto You I Lift My Eyes',
      'de': 'Psalm 123 · Zu dir hebe ich meine Augen',
    }),
    originalScript: 'שִׁיר הַמַּעֲלוֹת אֵלֶיךָ נָשָׂאתִי אֶת־עֵינַי',
    transliteration: "Shir haMa'alot, elecha nasa'ti et-einai",
    translation: LocalizedText({
      'es': '«Hacia ti alcé mis ojos, tú que habitas en los cielos.» Como los ojos de los siervos hacia la mano de su señor.',
      'en': '"Unto you I lifted my eyes, you who are enthroned in the heavens." As the eyes of servants toward the hand of their master.',
      'de': '„Zu dir habe ich meine Augen erhoben, der du in den Himmeln thronst.“ Wie die Augen der Diener zur Hand ihres Herrn.',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 4: la atención sostenida ya es resguardo. Quien mantiene la mirada alta no resbala.',
      'en': 'Kavanah of step 4: sustained attention is already protection. The one who keeps their gaze high does not slip.',
      'de': 'Kavanah der Stufe 4: Ausdauernde Aufmerksamkeit ist schon Schutz. Wer den Blick hochhält, gleitet nicht ab.',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_124',
    title: LocalizedText({
      'es': 'Salmo 124 · Sin el Eterno no hay Casa',
      'en': 'Psalm 124 · Unless the Lord Builds the House',
      'de': 'Psalm 124 · Wenn der Ewige das Haus nicht baut',
    }),
    originalScript: 'אִם־יְהוָה לֹא יִבְנֶה בַּיִת שָׁוְא עָמְלוּ בֹּנָיו',
    transliteration: 'im-Adonai lo yivneh bayit, shav amalu bonav',
    translation: LocalizedText({
      'es': '«Si el Eterno no construye la casa, en vano trabajaron sus constructores.» El esfuerzo sin el Cimiento se agota solo.',
      'en': '"Unless the Lord builds the house, those who build it labor in vain." Effort without the Foundation exhausts itself.',
      'de': '„Wenn der Ewige das Haus nicht baut, mühen sich seine Erbauer vergeblich.“ Mühe ohne das Fundament erschöpft sich selbst.',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 5: humildad del esfuerzo. Al cerrar cada ronda, ofrece el trabajo sin adueñarte de él.',
      'en': 'Kavanah of step 5: the humility of effort. At the close of each round, offer the work without claiming it.',
      'de': 'Kavanah der Stufe 5: die Demut der Mühe. Gib am Ende jeder Runde die Arbeit hin, ohne sie für dich zu beanspruchen.',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_125',
    title: LocalizedText({
      'es': 'Salmo 125 · Como el Monte Sión',
      'en': 'Psalm 125 · Like Mount Zion',
      'de': 'Psalm 125 · Wie der Berg Zion',
    }),
    originalScript: 'הַבֹּטְחִים בַּיהוָה כְּהַר־צִיּוֹן לֹא יִמּוֹט לְעוֹלָם',
    transliteration: 'habotchim ba-Adonai kehar-Tzion, lo yimot le-olam',
    translation: LocalizedText({
      'es': '«Los que confían en el Eterno son como el monte Sión: no se mueve para siempre.» La confianza tiene forma de montaña.',
      'en': '"Those who trust in the Lord are like Mount Zion: it shall not be moved forever." Trust has the shape of a mountain.',
      'de': '„Die auf den Ewigen vertrauen, sind wie der Berg Zion: Er wird in Ewigkeit nicht wanken.“ Vertrauen hat die Gestalt eines Berges.',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 6: que la respiración se asiente como el monte. Sin prisa, sin tambaleo, nudo tras nudo.',
      'en': 'Kavanah of step 6: let the breath settle like the mountain. No haste, no swaying, knot after knot.',
      'de': 'Kavanah der Stufe 6: Lass den Atem sich setzen wie der Berg. Keine Eile, kein Schwanken, Knoten für Knoten.',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_126',
    title: LocalizedText({
      'es': 'Salmo 126 · El Eterno Guarda la Ciudad',
      'en': 'Psalm 126 · Unless the Lord Guards the City',
      'de': 'Psalm 126 · Wenn der Ewige die Stadt nicht behütet',
    }),
    originalScript: 'אִם־יְהוָה לֹא יִשְׁמָר עִיר שָׁוְא שָׁקַד שׁוֹמֵר',
    transliteration: 'im-Adonai lo yishmar ir, shav shakad shomer',
    translation: LocalizedText({
      'es': '«Si el Eterno no guarda la ciudad, en vano veló el centinela.» La vigilia es real, pero no es solo nuestra.',
      'en': '"Unless the Lord guards the city, the watchman stays awake in vain." The watch is real, but it is not ours alone.',
      'de': '„Wenn der Ewige die Stadt nicht behütet, wacht der Wächter vergeblich.“ Die Wache ist wirklich, aber sie ist nicht die unsere allein.',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 7: suelta el control a mitad de la cuenta. Hay una Vigilia que no duerme; confía y sigue contando.',
      'en': 'Kavanah of step 7: release control mid-count. There is a Watch that never sleeps; trust it and keep counting.',
      'de': 'Kavanah der Stufe 7: Lass mitten im Zählen die Kontrolle los. Es gibt eine Wache, die niemals schläft; vertraue ihr und zähle weiter.',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_127',
    title: LocalizedText({
      'es': 'Salmo 127 · Alzad los Portales',
      'en': 'Psalm 127 · Raise the Gates',
      'de': 'Psalm 127 · Hebt die Tore',
    }),
    originalScript: 'שְׂאוּ שְׁעָרִיכֶם רָמִים הַנְשָׂאוּ פְּתָחִים',
    transliteration: "se'u she'areichem ramim, henas'u petachim",
    translation: LocalizedText({
      'es': '«Alzad vuestros portones, y sed levantados, puertas eternas: entrará el Rey de la Gloria.»',
      'en': '"Raise your gates, O ancient doors, and be lifted up, O doors: the King of Glory shall enter."',
      'de': '„Hebt eure Tore hoch, und erhebt euch, ihr ewigen Türen: Der König der Herrlichkeit soll einziehen.“',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 8: abre el pecho en cada inhalación. La amplitud es el precio de la subida.',
      'en': 'Kavanah of step 8: open the chest with every inhale. Width is the price of the ascent.',
      'de': 'Kavanah der Stufe 8: Öffne die Brust mit jedem Einatmen. Weite ist der Preis des Aufstiegs.',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_128',
    title: LocalizedText({
      'es': 'Salmo 128 · Dichoso el que Teme al Eterno',
      'en': 'Psalm 128 · Blessed Is Everyone Who Fears the Lord',
      'de': 'Psalm 128 · Selig jeder, der den Ewigen fürchtet',
    }),
    originalScript: 'אַשְׁרֵי כָל־יְרֵא יְהוָה הַהֹלֵךְ בִּדְרָכָיו',
    transliteration: 'ashrei kol-yirei Adonai, ha-holech bidrachav',
    translation: LocalizedText({
      'es': '«Dichoso todo el que teme al Eterno, que camina en sus caminos.» El fruto de cada paso es la bendición del camino.',
      'en': '"Blessed is everyone who fears the Lord, who walks in his ways." The fruit of every step is the blessing of the road.',
      'de': '„Selig ist jeder, der den Ewigen fürchtet, der auf seinen Wegen geht.“ Die Frucht jeder Stufe ist der Segen des Weges.',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 9: la dicha se camina paso a paso, no se salta. Este cordón traza ese mismo camino.',
      'en': 'Kavanah of step 9: blessedness is walked one step at a time, never leaped. This cord traces that same road.',
      'de': 'Kavanah der Stufe 9: Seligkeit wird Schritt für Schritt gegangen, niemals übersprungen. Diese Schnur zeichnet denselben Weg nach.',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_129',
    title: LocalizedText({
      'es': 'Salmo 129 · Muchos me Han Abatido',
      'en': 'Psalm 129 · Great Have Been My Afflictions',
      'de': 'Psalm 129 · Viele haben mich bedrängt',
    }),
    originalScript: 'רַבִּים עָמְקוּ מִנִּי נָעוּרָי יֹאמַר נָא יִשְׂרָאֵל',
    transliteration: 'rabbim amku mini na\'urai, yomer na Yisrael',
    translation: LocalizedText({
      'es': '«Muchos, desde mi juventud, me han oprimido: mas Israel no cesa de esperar.» La perseverancia es la escalera entera.',
      'en': '"Many times have they afflicted me from my youth, yet Israel has not been shaken." Perseverance is the whole staircase.',
      'de': '„Oft haben sie mich von meiner Jugend an bedrängt, doch Israel ist nicht erschüttert worden.“ Beharrlichkeit ist die ganze Treppe.',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 10: el cordón recuerda cada ronda anterior. Aunque muchos te hayan abatido, sigue contando.',
      'en': 'Kavanah of step 10: the cord remembers every earlier round. Though many have brought you down, keep counting.',
      'de': 'Kavanah der Stufe 10: Die Schnur erinnert sich an jede frühere Runde. Auch wenn viele dich zu Fall gebracht haben, zähle weiter.',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_130',
    title: LocalizedText({
      'es': 'Salmo 130 · De lo Profundo Clamo',
      'en': 'Psalm 130 · Out of the Depths',
      'de': 'Psalm 130 · Aus der Tiefe rufe ich',
    }),
    originalScript: 'מִמַּעֲמַקִּים קְרָאתִיךָ יְהוָה',
    transliteration: "mima'amakim krati'cha Adonai",
    translation: LocalizedText({
      'es': '«De lo profundo clamo a ti, Eterno.» El salmo de la vuelta (teshuvá): el eco de la llamada del grado primero.',
      'en': '"Out of the depths I cry to you, O Lord." The psalm of return (teshuvah): the echo of the cry from step one.',
      'de': '„Aus der Tiefe rufe ich zu dir, Ewiger.“ Der Psalm der Rückkehr (Teschuwa): das Echo des Rufs von Stufe eins.',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 11: teshuvá, retorno. Dedica un nudo por cada arrepentimiento y devuélvelo a su lugar.',
      'en': 'Kavanah of step 11: teshuvah, return. Dedicate one knot to each regret and return it to its place.',
      'de': 'Kavanah der Stufe 11: Teschuwa, Rückkehr. Widme jeder Reue einen Knoten und bringe sie an ihren Platz zurück.',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_131',
    title: LocalizedText({
      'es': 'Salmo 131 · Un Alma Sosegada',
      'en': 'Psalm 131 · A Quiet and Settled Soul',
      'de': 'Psalm 131 · Eine stille, beruhigte Seele',
    }),
    originalScript: 'יְהוָה לֹא גָבַהּ לִבִּי וְלֹא־רָמוּ עֵינַי',
    transliteration: 'Adonai lo gavah libi ve-lo ramu einai',
    translation: LocalizedText({
      'es': '«Eterno, no se enalteció mi corazón; no se exaltaron mis ojos.» Como el niño destetado junto a su madre.',
      'en': '"Lord, my heart is not lifted up, nor are my eyes raised too high." Like a weaned child with its mother.',
      'de': '„Ewiger, mein Herz ist nicht hoch erhoben, und meine Augen sind nicht zu hoch gerichtet.“ Wie ein entwöhntes Kind bei seiner Mutter.',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 12: humildad apacible. La práctica aquieta el ego en lugar de inflarlo; revisa por qué cuentas.',
      'en': 'Kavanah of step 12: gentle humility. Practice quiets the ego instead of inflating it; examine why you count.',
      'de': 'Kavanah der Stufe 12: sanfte Demut. Praxis beruhigt das Ego, statt es aufzublähen; prüfe, warum du zählst.',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_132',
    title: LocalizedText({
      'es': 'Salmo 132 · Recuerda, Eterno, a David',
      'en': 'Psalm 132 · Remember, O Lord, David',
      'de': 'Psalm 132 · Gedenke, Ewiger, Davids',
    }),
    originalScript:
        'שִׁיר הַמַּעֲלוֹת זָכְרָה יְהוָה לְדָוִד אֵת כָּל־עֳנִיּוֹ',
    transliteration: "Shir haMa'alot, zachrah Adonai leDavid et-kol-onyo",
    translation: LocalizedText({
      'es': '«Recuerda, Eterno, a David y toda su aflicción.» La memoria del pacto es el combustible de la práctica.',
      'en': '"Remember, Lord, David, all the hardship he endured." Memory of the covenant is the fuel of practice.',
      'de': '„Gedenke, Ewiger, Davids, all der Mühsal, die er ertrug.“ Die Erinnerung an den Bund ist der Treibstoff der Praxis.',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 13: recuerda una promesa que hiciste y renuévala en este nudo. Lo recordado se sostiene.',
      'en': 'Kavanah of step 13: remember a promise you made and renew it at this knot. What is remembered is upheld.',
      'de': 'Kavanah der Stufe 13: Erinnere dich an ein Versprechen, das du gegeben hast, und erneuere es an diesem Knoten. Was erinnert wird, wird bewahrt.',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_133',
    title: LocalizedText({
      'es': 'Salmo 133 · Qué Bueno es Habitar Juntos',
      'en': 'Psalm 133 · How Good It Is for Brothers to Dwell Together',
      'de': 'Psalm 133 · Wie gut ist es, wenn Brüder zusammenwohnen',
    }),
    originalScript: 'הִנֵּה מַה־טּוֹב וּמַה־נָּעִים שֶׁבֶת אַחִים גַּם־יָחַד',
    transliteration: 'hineh mah-tov umah-na\'im shevet achim gam-yachad',
    translation: LocalizedText({
      'es': '«¡Cuán bueno y cuán deleitable es que los hermanos habiten juntos!» Como el óleo sobre la cabeza, como el rocío de Hermón.',
      'en': '"Behold, how good and how pleasant it is for brothers to dwell together!" Like oil on the head, like the dew of Hermon.',
      'de': '„Siehe, wie gut und wie lieblich es ist, wenn Brüder einträchtig beieinander wohnen!“ Wie Öl auf dem Kopf, wie der Tau des Hermon.',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 14: dedica esta subida a alguien con quien practicas o por quien practicas. La cumbre no se alcanza solo.',
      'en': 'Kavanah of step 14: dedicate this ascent to someone you practice with or for. The summit is not reached alone.',
      'de': 'Kavanah der Stufe 14: Widme diesen Aufstieg jemandem, mit dem oder für den du übst. Der Gipfel wird nicht allein erreicht.',
    }),
    originalScriptLanguage: ScriptSystem.hebrew,
  ),
  PrayerContent(
    id: 'shir_hamaalot_134',
    title: LocalizedText({
      'es': 'Salmo 134 · Bendecid al Eterno',
      'en': 'Psalm 134 · Bless the Lord',
      'de': 'Psalm 134 · Segnet den Ewigen',
    }),
    originalScript:
        'בָּרְכוּ אֶת־יְהוָה כָּל־עַבְדֵי יְהוָה הַעֹמְדִים בְּבֵית יְהוָה',
    transliteration:
        'barechu et-Adonai kol-avdei Adonai ha-omdim beveit Adonai',
    translation: LocalizedText({
      'es': '«Bendecid al Eterno, todos siervos del Eterno, que estáis de noche en la casa del Eterno.» La cumbre se convierte en bendición.',
      'en': '"Bless the Lord, all you servants of the Lord, who stand by night in the house of the Lord." The summit turns into blessing.',
      'de': '„Segnet den Ewigen, alle Diener des Ewigen, die ihr nachts im Haus des Ewigen steht.“ Der Gipfel wird zu Segen.',
    }),
    meditationNote: LocalizedText({
      'es': 'Kavaná del grado 15: la última escalera mira hacia abajo para bendecir. Cierra el cordón enviando lo contado al mundo.',
      'en': 'Kavanah of step 15: the last stair looks down to bless. Close the cord by sending what was counted out into the world.',
      'de': 'Kavanah der Stufe 15: Die letzte Treppe blickt hinab, um zu segnen. Schließe die Schnur, indem du das Gezählte in die Welt hinaussendest.',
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
    }),
    tradition: TraditionType.jewish,
    material: BeadMaterial.tzitzitWool,
    topology: InstrumentTopology.circularLoop,
    description: const LocalizedText({
      'es': 'Kavaná introductoria y los trece atributos de Éxodo 34:6–7 sobre el cordón de tzitzit: lana blanca y cordón azul tekhelet anudados juntos.',
      'en': 'An introductory kavanah and the thirteen attributes of Exodus 34:6–7 on the tzitzit cord: white wool and tekhelet blue knotted together.',
      'de': 'Eine einleitende Kavanah und die dreizehn Attribute aus Exodus 34,6–7 an der Zizit-Schnur: weiße Wolle und tekheletblauer Faden, miteinander verknotet.',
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
    }),
    tradition: TraditionType.jewish,
    material: BeadMaterial.jerusalemStone,
    topology: InstrumentTopology.circularLoop,
    description: const LocalizedText({
      'es': 'Quince peldaños del Templo, de la angustia del Salmo 120 a la bendición del 134, tallados en caliza de Jerusalén: cada cuenta lleva su kavaná.',
      'en': 'Fifteen Temple steps, from the distress of Psalm 120 to the blessing of Psalm 134, carved in Jerusalem limestone: every knot carries its kavanah.',
      'de': 'Fünfzehn Tempelstufen, von der Bedrängnis des Psalms 120 bis zum Segen des Psalms 134, in Jerusalemer Kalkstein geschnitten: Jeder Knoten trägt seine Kavanah.',
    }),
    nodes: nodes,
  );
}
