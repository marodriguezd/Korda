/// A single position on an instrument's cord.
///
/// Part of the frozen Phase 0 contract layer. `SequenceEngine` traverses these
/// nodes by [index]; `BeadNode.index` must always equal its list position.
library;

import 'package:korda/domain/models/tradition_profile.dart';

/// Semantic role of a node. Drives visual radius, haptics and audio.
enum BeadNodeType {
  /// Cross / Guru / Imam bead or Stoic keystone. Terminal of the cord.
  headTerminal,

  /// Our Father bead, 33rd/66th tasbih separator, section boundary.
  majorDivider,

  /// Hail Mary, mantra or dhikr repetition — the bulk of every instrument.
  standardBead,

  /// Non-counted Rosary mystery announcement / Stoic reflection header.
  meditationHeader,

  /// Final node of a linear instrument (Salve Regina, Tawaf closing…).
  closingNode;

  static const BeadNodeType fallback = BeadNodeType.standardBead;

  static BeadNodeType fromId(Object? id) {
    if (id is BeadNodeType) return id;
    final raw = id?.toString();
    if (raw == null || raw.isEmpty) return fallback;
    for (final value in values) {
      if (value.name == raw) return value;
    }
    return fallback;
  }

  String get id => name;

  /// Default visual radius multiplier when a node does not override it.
  double get defaultRadiusScale {
    switch (this) {
      case BeadNodeType.headTerminal:
        return 1.6;
      case BeadNodeType.majorDivider:
        return 1.35;
      case BeadNodeType.meditationHeader:
        return 1.15;
      case BeadNodeType.closingNode:
        return 1.2;
      case BeadNodeType.standardBead:
        return 1.0;
    }
  }

  /// True when the node represents a recited unit (i.e. is not a pure header
  /// announcement). `meditationHeader` nodes narrate, they are not counted.
  bool get isCountable => this != BeadNodeType.meditationHeader;
}

/// One bead / position in an [InstrumentTemplate] sequence.
class BeadNode {
  factory BeadNode.fromMap(Map<dynamic, dynamic> map) {
    final type = BeadNodeType.fromId(map['nodeType']);
    return BeadNode(
      index: (map['index'] as num?)?.toInt() ?? 0,
      id: map['id']?.toString() ?? '',
      nodeType: type,
      prayerContentId: map['prayerContentId']?.toString() ?? '',
      sectionTitle: map['sectionTitle'] == null
          ? null
          : LocalizedText.fromMap(map['sectionTitle'] as Map<dynamic, dynamic>),
      beadNumberInSubSection:
          (map['beadNumberInSubSection'] as num?)?.toInt() ?? 1,
      visualRadiusScale:
          (map['visualRadiusScale'] as num?)?.toDouble() ??
          type.defaultRadiusScale,
      subSectionIndex: (map['subSectionIndex'] as num?)?.toInt() ?? 0,
    );
  }

  factory BeadNode.fromJson(Map<dynamic, dynamic> json) =>
      BeadNode.fromMap(json);
  const BeadNode({
    required this.index,
    required this.id,
    required this.nodeType,
    required this.prayerContentId,
    this.sectionTitle,
    this.beadNumberInSubSection = 1,
    double? visualRadiusScale,
    this.subSectionIndex = 0,
  }) : visualRadiusScale = visualRadiusScale ?? 1.0;

  /// Zero-based position in the instrument's `nodes` list.
  final int index;

  /// Stable node id, e.g. `mala_108_bead_042`, `rosary_decade_3_hail_07`.
  final String id;

  final BeadNodeType nodeType;

  /// Id of the [PrayerContent] recited at this node.
  final String prayerContentId;

  /// Header rendered above the text, e.g. *Bhava*, *Misterio 3 · Dolorosos*,
  /// *Fase 2 · Alhamdulillah*. Renamed per tradition by the vocabulary engine.
  final LocalizedText? sectionTitle;

  /// Position inside the current sub-section: 1..108 (mala), 1..10 (decade),
  /// 1..33 (tasbih phase). Always 1-based; 0 means "not part of a sub-section".
  final int beadNumberInSubSection;

  /// 1.0 for standard beads, 1.35 for major dividers, 1.6 for head terminals.
  final double visualRadiusScale;

  /// Which section/decade/phase this node belongs to (0-based).
  final int subSectionIndex;

  bool get isHead => nodeType == BeadNodeType.headTerminal;
  bool get isDivider => nodeType == BeadNodeType.majorDivider;
  bool get isCountable => nodeType.isCountable;

  BeadNode copyWith({
    int? index,
    String? id,
    BeadNodeType? nodeType,
    String? prayerContentId,
    LocalizedText? sectionTitle,
    int? beadNumberInSubSection,
    double? visualRadiusScale,
    int? subSectionIndex,
  }) {
    return BeadNode(
      index: index ?? this.index,
      id: id ?? this.id,
      nodeType: nodeType ?? this.nodeType,
      prayerContentId: prayerContentId ?? this.prayerContentId,
      sectionTitle: sectionTitle ?? this.sectionTitle,
      beadNumberInSubSection:
          beadNumberInSubSection ?? this.beadNumberInSubSection,
      visualRadiusScale: visualRadiusScale ?? this.visualRadiusScale,
      subSectionIndex: subSectionIndex ?? this.subSectionIndex,
    );
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
    'index': index,
    'id': id,
    'nodeType': nodeType.id,
    'prayerContentId': prayerContentId,
    'sectionTitle': sectionTitle?.toMap(),
    'beadNumberInSubSection': beadNumberInSubSection,
    'visualRadiusScale': visualRadiusScale,
    'subSectionIndex': subSectionIndex,
  };

  Map<String, dynamic> toJson() => toMap();

  @override
  String toString() => 'BeadNode($index, ${nodeType.id}, $prayerContentId)';
}
