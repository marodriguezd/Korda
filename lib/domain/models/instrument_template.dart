/// An instrument: an ordered sequence of [BeadNode]s plus its presentation
/// metadata. Part of the frozen Phase 0 contract layer.
library;

import 'package:korda/domain/models/bead_node.dart';
import 'package:korda/domain/models/tradition_profile.dart';

/// A prayer instrument (japa mala, rosary, tasbih, focus rope).
///
/// Nodes are traversed by [SequenceEngine] in list order. `nodes[i].index`
/// must equal `i`; [validate] enforces this and is asserted by the storage
/// layer before every save.
class InstrumentTemplate {
  factory InstrumentTemplate.fromMap(Map<dynamic, dynamic> map) {
    final rawNodes = map['nodes'];
    final nodes = <BeadNode>[];
    if (rawNodes is List) {
      for (final entry in rawNodes) {
        if (entry is Map) nodes.add(BeadNode.fromMap(entry));
      }
    }
    return InstrumentTemplate(
      id: map['id']?.toString() ?? '',
      name: LocalizedText.fromMap(map['name'] as Map<dynamic, dynamic>?),
      tradition: TraditionType.fromId(map['tradition']),
      material: BeadMaterial.fromId(map['material']),
      topology: InstrumentTopology.fromId(map['topology']),
      reverseOnLoop: map['reverseOnLoop'] == true,
      isCustom: map['isCustom'] == true,
      description: LocalizedText.fromMap(
        map['description'] as Map<dynamic, dynamic>?,
      ),
      nodes: nodes,
    ).reindexed();
  }

  factory InstrumentTemplate.fromJson(Map<dynamic, dynamic> json) =>
      InstrumentTemplate.fromMap(json);
  const InstrumentTemplate({
    required this.id,
    required this.name,
    required this.tradition,
    required this.material,
    required this.topology,
    required this.nodes,
    this.reverseOnLoop = false,
    this.isCustom = false,
    this.description = const LocalizedText.empty(),
  });

  final String id;
  final LocalizedText name;
  final TraditionType tradition;
  final BeadMaterial material;
  final InstrumentTopology topology;

  /// When true, finishing the last node of a round flips traversal direction
  /// (the *Sumeru turnaround*) instead of crossing the head bead.
  final bool reverseOnLoop;

  final List<BeadNode> nodes;

  /// True for user-authored instruments (safe to edit/delete in the builder).
  final bool isCustom;

  final LocalizedText description;

  bool get isCircularLoop => topology == InstrumentTopology.circularLoop;
  bool get isBranchedRosary => topology == InstrumentTopology.branchedRosary;

  int get nodeCount => nodes.length;

  /// Index of the highest node. `0` for an empty instrument.
  int get lastIndex => nodes.isEmpty ? 0 : nodes.length - 1;

  /// The head / Guru / Cross / Imam node when the instrument has one.
  BeadNode? get headNode {
    for (final node in nodes) {
      if (node.nodeType == BeadNodeType.headTerminal) return node;
    }
    return null;
  }

  /// Number of nodes that actually carry a recitation (excludes
  /// `meditationHeader` announcements).
  int get countableNodeCount => nodes.where((n) => n.isCountable).length;

  /// Number of counting beads reachable per round on a circular instrument:
  /// every node except the head terminal.
  int get countingBeadsPerRound {
    if (!isCircularLoop) return countableNodeCount;
    final hasHead = headNode != null;
    return hasHead ? nodeCount - 1 : nodeCount;
  }

  /// Index of the head terminal, or `null` when the instrument has none.
  int? get headIndex {
    for (var i = 0; i < nodes.length; i++) {
      if (nodes[i].nodeType == BeadNodeType.headTerminal) return i;
    }
    return null;
  }

  /// Safe node lookup; returns `null` when [index] is out of range.
  BeadNode? nodeAt(int index) {
    if (index < 0 || index >= nodes.length) return null;
    return nodes[index];
  }

  /// Indices of all nodes matching [type].
  List<int> indicesOfType(BeadNodeType type) {
    final result = <int>[];
    for (final node in nodes) {
      if (node.nodeType == type) result.add(node.index);
    }
    return result;
  }

  /// Returns an empty list when the instrument is internally consistent,
  /// otherwise a list of human readable problems.
  List<String> validate() {
    final problems = <String>[];
    if (id.trim().isEmpty) problems.add('instrument id is empty');
    if (nodes.isEmpty) problems.add('instrument has no nodes');
    for (var i = 0; i < nodes.length; i++) {
      if (nodes[i].index != i) {
        problems.add('node at position $i has index ${nodes[i].index}');
      }
      if (nodes[i].prayerContentId.trim().isEmpty) {
        problems.add('node ${nodes[i].id} has no prayerContentId');
      }
    }
    if (isCircularLoop && reverseOnLoop && nodes.length < 3) {
      problems.add('reverseOnLoop requires at least 3 nodes');
    }
    return problems;
  }

  InstrumentTemplate copyWith({
    String? id,
    LocalizedText? name,
    TraditionType? tradition,
    BeadMaterial? material,
    InstrumentTopology? topology,
    bool? reverseOnLoop,
    List<BeadNode>? nodes,
    bool? isCustom,
    LocalizedText? description,
  }) {
    return InstrumentTemplate(
      id: id ?? this.id,
      name: name ?? this.name,
      tradition: tradition ?? this.tradition,
      material: material ?? this.material,
      topology: topology ?? this.topology,
      reverseOnLoop: reverseOnLoop ?? this.reverseOnLoop,
      nodes: nodes ?? this.nodes,
      isCustom: isCustom ?? this.isCustom,
      description: description ?? this.description,
    );
  }

  /// Rebuilds [nodes] so that every node's [index] equals its list position.
  InstrumentTemplate reindexed() {
    final rebuilt = <BeadNode>[];
    for (var i = 0; i < nodes.length; i++) {
      rebuilt.add(nodes[i].index == i ? nodes[i] : nodes[i].copyWith(index: i));
    }
    return copyWith(nodes: rebuilt);
  }

  Map<String, dynamic> toMap() => <String, dynamic>{
    'id': id,
    'name': name.toMap(),
    'tradition': tradition.id,
    'material': material.id,
    'topology': topology.id,
    'reverseOnLoop': reverseOnLoop,
    'isCustom': isCustom,
    'description': description.toMap(),
    'nodes': nodes.map((n) => n.toMap()).toList(growable: false),
  };

  Map<String, dynamic> toJson() => toMap();

  @override
  String toString() =>
      'InstrumentTemplate($id, ${tradition.id}, ${nodes.length} nodes)';
}
