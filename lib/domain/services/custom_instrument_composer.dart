/// Composes a user-designed instrument into a template plus the prayer rows
/// its nodes reference.
///
/// Pure Dart, like the sequence engine: the builder screen gathers the form
/// values and hands them in as plain parameters, and everything that decides
/// the shape of the graph — head terminal first, a divider opening each
/// section on a branched rosary, a spacer closing every section but the
/// last on a circular cord — lives here with the domain's topology rules
/// instead of inside a widget's `State`.
library;

import 'package:korda/domain/models/bead_node.dart';
import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/prayer_text.dart';
import 'package:korda/domain/models/tradition_profile.dart';

/// A composed template plus the prayer rows it references.
class ComposedInstrument {
  const ComposedInstrument({required this.template, required this.prayers});

  final InstrumentTemplate template;
  final List<PrayerContent> prayers;
}

/// Builds the instrument described by the builder form's values.
///
/// Ids embed a microsecond stamp minted here, as the builder has always
/// minted them, so two instruments composed in the same session never
/// collide.
ComposedInstrument composeCustomInstrument({
  required String nameEs,
  required String nameEn,
  required String sectionTitleEs,
  required String sectionTitleEn,
  required String originalScript,
  required String transliteration,
  required String translationEs,
  required String translationEn,
  required String meditationNoteEs,
  required String meditationNoteEn,
  required TraditionType tradition,
  required BeadMaterial material,
  required InstrumentTopology topology,
  required int sections,
  required int beadsPerSection,
  required bool reverseOnLoop,
}) {
  final stamp = DateTime.now().microsecondsSinceEpoch;
  final beadId = 'custom_${stamp}_bead';
  final headId = 'custom_${stamp}_head';
  final dividerId = 'custom_${stamp}_divider';

  final name = LocalizedText(<String, String>{'es': nameEs, 'en': nameEn});
  final sectionTitle = LocalizedText(<String, String>{
    'es': sectionTitleEs,
    'en': sectionTitleEn,
  });

  final prayers = <PrayerContent>[
    PrayerContent(
      id: beadId,
      title: name,
      originalScript: originalScript,
      transliteration: transliteration,
      translation: LocalizedText(<String, String>{
        'es': translationEs,
        'en': translationEn,
      }),
      meditationNote: LocalizedText(<String, String>{
        'es': meditationNoteEs,
        'en': meditationNoteEn,
      }),
    ),
    PrayerContent(
      id: headId,
      title: name,
      translation: LocalizedText(<String, String>{
        'es': translationEs,
        'en': translationEn,
      }),
    ),
    PrayerContent(
      id: dividerId,
      title: sectionTitle.isEmpty ? name : sectionTitle,
    ),
  ];

  final nodes = <BeadNode>[];
  // `nodes.length` is always the next index, which keeps the
  // `nodes[i].index == i` invariant the test suite asserts.
  void add({
    required String id,
    required BeadNodeType type,
    required String prayer,
    LocalizedText? title,
    int beadNumber = 0,
    int subSection = 0,
  }) {
    nodes.add(
      BeadNode(
        index: nodes.length,
        id: id,
        nodeType: type,
        prayerContentId: prayer,
        sectionTitle: title,
        beadNumberInSubSection: beadNumber,
        visualRadiusScale: type.defaultRadiusScale,
        subSectionIndex: subSection,
      ),
    );
  }

  add(id: '${stamp}_head', type: BeadNodeType.headTerminal, prayer: headId);

  for (var section = 0; section < sections; section++) {
    final title = sectionTitle.isEmpty ? null : sectionTitle;
    if (topology == InstrumentTopology.branchedRosary) {
      add(
        id: '${stamp}_divider_$section',
        type: BeadNodeType.majorDivider,
        prayer: dividerId,
        title: title,
        beadNumber: 1,
        subSection: section,
      );
    }
    for (var within = 1; within <= beadsPerSection; within++) {
      // On a circular cord, every section but the last closes on a spacer —
      // mirroring the tasbih's 33-bead phases.
      final isSpacer =
          topology == InstrumentTopology.circularLoop &&
          sections > 1 &&
          section < sections - 1 &&
          within == beadsPerSection;
      add(
        id: '${stamp}_s${section}_b$within',
        type: isSpacer ? BeadNodeType.majorDivider : BeadNodeType.standardBead,
        prayer: isSpacer ? dividerId : beadId,
        title: title,
        beadNumber: within,
        subSection: section,
      );
    }
  }

  final template = InstrumentTemplate(
    id: 'custom_$stamp',
    name: name,
    tradition: tradition,
    material: material,
    topology: topology,
    reverseOnLoop: topology == InstrumentTopology.circularLoop && reverseOnLoop,
    isCustom: true,
    nodes: nodes,
  );

  return ComposedInstrument(template: template, prayers: prayers);
}
