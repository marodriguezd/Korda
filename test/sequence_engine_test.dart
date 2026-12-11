/// Verification of the Korda graph / state-machine sequence engine and of the
/// seeded instruments it drives.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:korda/data/seeds/default_catalog_seeds.dart';
import 'package:korda/domain/models/bead_node.dart';
import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/prayer_text.dart';
import 'package:korda/domain/models/tradition_profile.dart';
import 'package:korda/domain/services/sequence_engine.dart';

/// Builds a synthetic circular instrument identical in shape to a japa mala.
InstrumentTemplate _circularInstrument({
  int beads = 108,
  bool reverseOnLoop = true,
  bool withHead = true,
}) {
  final nodes = <BeadNode>[
    if (withHead)
      const BeadNode(
        index: 0,
        id: 'head',
        nodeType: BeadNodeType.headTerminal,
        prayerContentId: 'head_text',
        visualRadiusScale: 1.6,
      ),
    for (var i = withHead ? 1 : 0; i <= beads; i++)
      BeadNode(
        index: i,
        id: 'bead_$i',
        nodeType: BeadNodeType.standardBead,
        prayerContentId: 'mantra',
        beadNumberInSubSection: i,
      ),
  ];
  return InstrumentTemplate(
    id: 'synthetic_$beads',
    name: const LocalizedText.same('Synthetic'),
    tradition: TraditionType.hinduBuddhist,
    material: BeadMaterial.rudraksha,
    topology: InstrumentTopology.circularLoop,
    reverseOnLoop: reverseOnLoop,
    nodes: nodes,
  );
}

/// Builds a synthetic linear (branched) three-node instrument.
InstrumentTemplate _linearInstrument() => const InstrumentTemplate(
  id: 'synthetic_linear',
  name: LocalizedText.same('Synthetic Linear'),
  tradition: TraditionType.christian,
  material: BeadMaterial.oliveWood,
  topology: InstrumentTopology.branchedRosary,
  nodes: <BeadNode>[
    BeadNode(
      index: 0,
      id: 'l0',
      nodeType: BeadNodeType.headTerminal,
      prayerContentId: 'a',
    ),
    BeadNode(
      index: 1,
      id: 'l1',
      nodeType: BeadNodeType.majorDivider,
      prayerContentId: 'b',
    ),
    BeadNode(
      index: 2,
      id: 'l2',
      nodeType: BeadNodeType.closingNode,
      prayerContentId: 'c',
    ),
  ],
);

void main() {
  const engine = SequenceEngine();
  final t0 = DateTime(2026, 1, 1, 6);

  group('SequenceEngine — circular loop', () {
    test('seats the practitioner on the head terminal at round 1', () {
      final mala = _circularInstrument();
      final session = engine.startSession(mala, now: t0);
      expect(session.instrumentId, 'synthetic_108');
      expect(session.currentNodeIndex, 0);
      expect(session.currentRound, 1);
      expect(session.isReversedDirection, isFalse);
      expect(session.totalBeadsInSession, 0);
      expect(session.isCompleted, isFalse);
      expect(session.startedAt, t0);
      expect(mala.countingBeadsPerRound, 108);
      expect(engine.roundLength(mala), 108);
    });

    test('108 advances reach bead 108 without crossing the Guru bead', () {
      final mala = _circularInstrument();
      var session = engine.startSession(mala, now: t0);

      for (var i = 0; i < 108; i++) {
        session = engine.advance(mala, session);
      }

      expect(session.currentNodeIndex, 108);
      expect(session.totalBeadsInSession, 108);
      expect(session.currentRound, 1);
      expect(session.isReversedDirection, isFalse);
      expect(engine.beadsElapsedInRound(mala, session), 108);
      expect(engine.roundProgress(mala, session), 1.0);
      expect(engine.beadsRemainingInRound(mala, session), 0);
    });

    test('bead 108 flips direction: Sumeru turnaround into round 2', () {
      final mala = _circularInstrument();
      var session = engine.startSession(mala, now: t0);
      for (var i = 0; i < 108; i++) {
        session = engine.advance(mala, session);
      }

      final turn = engine.advanceDetailed(mala, session, now: t0);

      expect(turn.didAdvance, isTrue);
      expect(turn.isRoundBoundary, isTrue);
      expect(turn.isTurnaround, isTrue);
      expect(turn.state.currentNodeIndex, 107);
      expect(turn.state.isReversedDirection, isTrue);
      expect(turn.state.currentRound, 2);
      expect(turn.state.totalBeadsInSession, 109);
      expect(turn.loopCompletedEvent, isNotNull);
      expect(turn.loopCompletedEvent!.completedRound, 1);
      expect(turn.loopCompletedEvent!.beadsInRound, 108);
      expect(turn.loopCompletedEvent!.willReverse, isTrue);
      expect(turn.guruTurnaroundEvent!.fromNodeIndex, 108);
      expect(turn.guruTurnaroundEvent!.toNodeIndex, 107);
      expect(turn.guruTurnaroundEvent!.round, 2);
      expect(turn.guruTurnaroundEvent!.nowReversed, isTrue);
      expect(turn.feedbackNodeType, BeadNodeType.standardBead);
    });

    test('reversed pass walks 107 → 1 and flips forward into round 3', () {
      final mala = _circularInstrument();
      var session = engine.startSession(mala, now: t0);
      for (var i = 0; i < 109; i++) {
        session = engine.advance(mala, session);
      }
      expect(session.currentNodeIndex, 107);
      expect(session.isReversedDirection, isTrue);

      for (var i = 0; i < 106; i++) {
        session = engine.advance(mala, session);
      }
      expect(session.currentNodeIndex, 1);
      expect(session.isReversedDirection, isTrue);
      expect(session.currentRound, 2);
      expect(session.totalBeadsInSession, 215);

      final flip = engine.advanceDetailed(mala, session);
      expect(flip.state.currentNodeIndex, 2);
      expect(flip.state.isReversedDirection, isFalse);
      expect(flip.state.currentRound, 3);
      expect(flip.isTurnaround, isTrue);
      expect(flip.guruTurnaroundEvent!.fromNodeIndex, 1);
      expect(flip.guruTurnaroundEvent!.toNodeIndex, 2);
      expect(flip.guruTurnaroundEvent!.nowReversed, isFalse);
    });

    test('stepBack undoes a forward step, a turnaround and a round start', () {
      final mala = _circularInstrument();
      var session = engine.startSession(mala, now: t0);
      for (var i = 0; i < 108; i++) {
        session = engine.advance(mala, session);
      }
      session = engine.advance(mala, session); // -> (107, reversed, round 2)
      expect(session.currentNodeIndex, 107);
      expect(session.currentRound, 2);

      final undo = engine.stepBackDetailed(mala, session);
      expect(undo.didRetreat, isTrue);
      expect(undo.state.currentNodeIndex, 108);
      expect(undo.state.isReversedDirection, isFalse);
      expect(undo.state.currentRound, 1);
      expect(undo.state.totalBeadsInSession, 108);
      session = undo.state;

      // Walk forward again to the round-3 opening bead (index 2) and step back.
      session = engine.advance(mala, session); // 107
      for (var i = 0; i < 106; i++) {
        session = engine.advance(mala, session);
      }
      expect(session.currentNodeIndex, 1);
      session = engine.advance(mala, session); // round 3 starts at bead 2
      expect(session.currentNodeIndex, 2);
      expect(session.currentRound, 3);
      expect(session.isReversedDirection, isFalse);

      final back = engine.stepBackDetailed(mala, session);
      expect(back.state.currentNodeIndex, 1);
      expect(back.state.isReversedDirection, isTrue);
      expect(back.state.currentRound, 2);
    });

    test('advance/stepBack are inverses on an ordinary mid-round bead', () {
      final mala = _circularInstrument();
      var session = engine.startSession(mala, now: t0);
      for (var i = 0; i < 40; i++) {
        session = engine.advance(mala, session);
      }
      final before = session;
      final after = engine.advance(mala, session);
      final undone = engine.stepBack(mala, after);
      expect(undone.currentNodeIndex, before.currentNodeIndex);
      expect(undone.totalBeadsInSession, before.totalBeadsInSession);
      expect(undone.currentRound, before.currentRound);
      expect(undone.isReversedDirection, before.isReversedDirection);
    });

    test('totalBeadsInSession never goes negative and never double counts', () {
      final mala = _circularInstrument();
      var session = engine.startSession(mala, now: t0);
      for (var i = 0; i < 5; i++) {
        session = engine.stepBack(mala, session);
      }
      expect(session.totalBeadsInSession, 0);
      expect(session.currentNodeIndex, 0);

      final noop = engine.advanceDetailed(
        _circularInstrument(beads: 0),
        engine.startSession(_circularInstrument(beads: 0), now: t0),
      );
      expect(
        noop.didAdvance,
        isTrue,
      ); // degenerate single-node instrument flips
      expect(noop.state.currentRound, 2);
    });

    test('a non-reversing loop restarts at the first counting bead', () {
      final rope = _circularInstrument(beads: 20, reverseOnLoop: false);
      var session = engine.startSession(rope, now: t0);
      for (var i = 0; i < 20; i++) {
        session = engine.advance(rope, session);
      }
      expect(session.currentNodeIndex, 20);

      final wrap = engine.advanceDetailed(rope, session);
      expect(wrap.isRoundBoundary, isTrue);
      expect(wrap.isTurnaround, isFalse);
      expect(wrap.guruTurnaroundEvent, isNull);
      expect(wrap.state.currentNodeIndex, 1);
      expect(wrap.state.currentRound, 2);
      expect(wrap.state.isReversedDirection, isFalse);
    });
  });

  group('SequenceEngine — branched (linear) instruments', () {
    test('walks the sequence once and completes on the closing node', () {
      final linear = _linearInstrument();
      var session = engine.startSession(linear, now: t0);
      expect(session.currentNodeIndex, 0);

      final first = engine.advanceDetailed(linear, session);
      expect(first.didAdvance, isTrue);
      expect(first.isInstrumentComplete, isFalse);
      session = first.state;

      final last = engine.advanceDetailed(linear, session);
      expect(last.didAdvance, isTrue);
      expect(last.isInstrumentComplete, isTrue);
      expect(last.state.isCompleted, isTrue);
      expect(last.state.currentNodeIndex, 2);
      expect(last.state.totalBeadsInSession, 2);

      final after = engine.advanceDetailed(linear, last.state);
      expect(after.events, contains(SequenceEventType.noChange));
      expect(after.didAdvance, isFalse);
      expect(after.state.currentNodeIndex, 2);

      final back = engine.stepBackDetailed(linear, after.state);
      expect(back.state.currentNodeIndex, 1);
      expect(back.state.isCompleted, isFalse);
    });
  });

  group('Seeded japa mala (108)', () {
    test('has 1 Guru node + 108 counting beads and reverses on loop', () {
      final mala = findSeedInstrument('mala_gayatri_108')!;
      expect(mala.tradition, TraditionType.hinduBuddhist);
      expect(mala.material, BeadMaterial.rudraksha);
      expect(mala.topology, InstrumentTopology.circularLoop);
      expect(mala.reverseOnLoop, isTrue);
      expect(mala.nodeCount, 109);
      expect(mala.headIndex, 0);
      expect(mala.nodes[0].prayerContentId, 'guru_invocation_om');
      for (var i = 1; i <= 108; i++) {
        expect(mala.nodes[i].prayerContentId, 'gayatri_mantra');
        expect(mala.nodes[i].beadNumberInSubSection, i);
        expect(mala.nodes[i].visualRadiusScale, 1.0);
      }
      expect(mala.nodes[0].visualRadiusScale, 1.6);
    });

    test('traverses a full round and reports an accurate bead total', () {
      final mala = findSeedInstrument('mala_gayatri_108')!;
      var session = engine.startSession(mala, now: t0);
      for (var i = 0; i < mala.countingBeadsPerRound; i++) {
        session = engine.advance(mala, session);
      }
      expect(session.totalBeadsInSession, 108);
      expect(session.currentNodeIndex, 108);

      session = engine.advance(mala, session);
      expect(session.currentRound, 2);
      expect(session.isReversedDirection, isTrue);
      expect(session.totalBeadsInSession, 109);
    });
  });

  group('Seeded Catholic Rosary', () {
    test('is a branched linear sequence with all four mystery sets', () {
      final rosary = buildRosary(mysterySet: RosaryMysterySet.sorrowful);
      expect(rosary.topology, InstrumentTopology.branchedRosary);
      expect(rosary.reverseOnLoop, isFalse);
      expect(rosary.nodeCount, 73);
      expect(rosary.nodeCount, greaterThanOrEqualTo(59));
      expect(rosary.nodes.first.nodeType, BeadNodeType.headTerminal);
      expect(rosary.nodes.first.prayerContentId, 'sign_of_cross');
      expect(rosary.nodes.last.nodeType, BeadNodeType.closingNode);
      expect(rosary.nodes.last.prayerContentId, 'salve_regina');

      for (final set in RosaryMysterySet.values) {
        final built = buildRosary(mysterySet: set);
        expect(built.nodeCount, rosary.nodeCount);
        for (var decade = 1; decade <= 5; decade++) {
          final header = built.nodes.firstWhere(
            (n) => n.id == 'rosary_decade_${decade}_mystery',
          );
          expect(header.nodeType, BeadNodeType.meditationHeader);
          expect(header.prayerContentId, 'mystery_${set.id}_$decade');
          expect(header.sectionTitle!.en, 'Mystery $decade · ${set.label.en}');
          expect(header.sectionTitle!.es, 'Misterio $decade · ${set.label.es}');
        }
      }
    });

    test('traverses the introduction and all five decades in order', () {
      final rosary = buildRosary(mysterySet: RosaryMysterySet.joyful);
      var session = engine.startSession(rosary, now: t0);
      final visited = <BeadNode>[rosary.nodes.first];
      var guard = 0;

      while (!session.isCompleted && guard < 200) {
        final step = engine.advanceDetailed(rosary, session);
        if (!step.didAdvance) break;
        session = step.state;
        visited.add(step.node!);
        guard++;
      }

      expect(session.isCompleted, isTrue);
      expect(session.currentNodeIndex, rosary.lastIndex);
      expect(session.totalBeadsInSession, rosary.nodeCount - 1);
      expect(guard, rosary.nodeCount - 1);

      // Intro: Cross, Creed, Our Father, 3 Hail Marys, Glory Be.
      expect(visited.take(7).map((n) => n.prayerContentId).toList(), <String>[
        'sign_of_cross',
        'apostles_creed',
        'pater_noster',
        'ave_maria',
        'ave_maria',
        'ave_maria',
        'gloria_patri',
      ]);

      // Mystery headers: exactly one per decade, with the joyful titles.
      final headers = visited
          .where((n) => n.nodeType == BeadNodeType.meditationHeader)
          .toList();
      expect(headers.length, 5);
      for (var i = 0; i < 5; i++) {
        expect(headers[i].prayerContentId, 'mystery_joyful_${i + 1}');
        expect(headers[i].subSectionIndex, i + 1);
      }

      // Every decade carries 1 Our Father + 10 Hail Marys + 1 Fatima.
      for (var decade = 1; decade <= 5; decade++) {
        final inDecade = visited.where((n) => n.subSectionIndex == decade);
        final deciders = inDecade
            .where((n) => n.nodeType == BeadNodeType.majorDivider)
            .toList();
        expect(deciders.length, 1);
        expect(deciders.single.prayerContentId, 'pater_noster');
        final hail = inDecade
            .where(
              (n) =>
                  n.nodeType == BeadNodeType.standardBead &&
                  n.prayerContentId == 'ave_maria',
            )
            .toList();
        expect(hail.length, 10);
        expect(
          hail.map((n) => n.beadNumberInSubSection).toList(),
          List<int>.generate(10, (i) => i + 1),
        );
        expect(
          inDecade.where((n) => n.prayerContentId == 'fatima_prayer').length,
          1,
        );
      }
    });

    test('weekday selector follows the post-2002 universal calendar', () {
      expect(mysterySetForWeekday(DateTime.monday), RosaryMysterySet.joyful);
      expect(mysterySetForWeekday(DateTime.saturday), RosaryMysterySet.joyful);
      expect(
        mysterySetForWeekday(DateTime.tuesday),
        RosaryMysterySet.sorrowful,
      );
      expect(mysterySetForWeekday(DateTime.friday), RosaryMysterySet.sorrowful);
      expect(
        mysterySetForWeekday(DateTime.wednesday),
        RosaryMysterySet.glorious,
      );
      expect(mysterySetForWeekday(DateTime.sunday), RosaryMysterySet.glorious);
      expect(
        mysterySetForWeekday(DateTime.thursday),
        RosaryMysterySet.luminous,
      );

      // 2026-10-14 is a Wednesday -> Glorious.
      final today = buildDefaultRosary(DateTime(2026, 10, 14));
      expect(today.nodes[7].prayerContentId, 'mystery_glorious_1');
    });
  });

  group('Seeded Tasbih 99', () {
    test('is 3 phases of 33 with dividers and an Imam head node', () {
      final tasbih = findSeedInstrument('tasbih_99_fatimah')!;
      expect(tasbih.tradition, TraditionType.islamic);
      expect(tasbih.material, BeadMaterial.motherOfPearl);
      expect(tasbih.topology, InstrumentTopology.circularLoop);
      expect(tasbih.reverseOnLoop, isFalse);
      expect(tasbih.nodeCount, 100);
      expect(tasbih.nodes[0].nodeType, BeadNodeType.headTerminal);
      expect(tasbih.nodes[0].prayerContentId, 'tahlil');
      expect(tasbih.nodes[33].nodeType, BeadNodeType.majorDivider);
      expect(tasbih.nodes[66].nodeType, BeadNodeType.majorDivider);

      const expected = <String>[
        'subhan_allah',
        'alhamdulillah',
        'allahu_akbar',
      ];
      for (var phase = 0; phase < 3; phase++) {
        for (var within = 1; within <= 33; within++) {
          final node = tasbih.nodes[phase * 33 + within];
          expect(node.prayerContentId, expected[phase]);
          expect(node.subSectionIndex, phase);
          expect(node.beadNumberInSubSection, within);
        }
      }
    });

    test('transitions cleanly across the three 33-bead phases', () {
      final tasbih = findSeedInstrument('tasbih_99_fatimah')!;
      var session = engine.startSession(tasbih, now: t0);

      // Phase 1 -> the 33rd bead is the first divider.
      for (var i = 0; i < 33; i++) {
        session = engine.advance(tasbih, session);
      }
      expect(session.currentNodeIndex, 33);
      expect(session.totalBeadsInSession, 33);
      expect(session.currentRound, 1);
      expect(
        tasbih.nodes[session.currentNodeIndex].prayerContentId,
        'subhan_allah',
      );
      expect(engine.beadsElapsedInRound(tasbih, session), 33);

      // Phase 2.
      for (var i = 0; i < 33; i++) {
        session = engine.advance(tasbih, session);
      }
      expect(session.currentNodeIndex, 66);
      expect(session.totalBeadsInSession, 66);
      expect(session.currentRound, 1);
      expect(
        tasbih.nodes[session.currentNodeIndex].prayerContentId,
        'alhamdulillah',
      );

      // Phase 3 closes the round at bead 99.
      for (var i = 0; i < 33; i++) {
        session = engine.advance(tasbih, session);
      }
      expect(session.currentNodeIndex, 99);
      expect(session.totalBeadsInSession, 99);
      expect(session.currentRound, 1);
      expect(
        tasbih.nodes[session.currentNodeIndex].prayerContentId,
        'allahu_akbar',
      );

      final wrap = engine.advanceDetailed(tasbih, session);
      expect(wrap.isRoundBoundary, isTrue);
      expect(wrap.isTurnaround, isFalse);
      expect(wrap.state.currentRound, 2);
      expect(wrap.state.currentNodeIndex, 1);
      expect(wrap.state.isReversedDirection, isFalse);
      expect(wrap.loopCompletedEvent!.beadsInRound, 99);
    });

    test('the 33-bead misbaha loops without a head terminal', () {
      final misbaha = findSeedInstrument('tasbih_33_loop')!;
      expect(misbaha.nodeCount, 33);
      expect(misbaha.headIndex, isNull);
      expect(misbaha.countingBeadsPerRound, 33);

      var session = engine.startSession(misbaha, now: t0);
      // The first bead is the seat, so a full 33-bead round is 32 touches.
      for (var i = 0; i < 32; i++) {
        session = engine.advance(misbaha, session);
      }
      expect(session.currentNodeIndex, 32);
      expect(session.totalBeadsInSession, 32);
      expect(engine.beadsElapsedInRound(misbaha, session), 33);
      expect(engine.roundProgress(misbaha, session), 1.0);

      final wrap = engine.advanceDetailed(misbaha, session);
      expect(wrap.state.currentNodeIndex, 0);
      expect(wrap.state.currentRound, 2);
    });
  });

  group('Seeded Chotki and Stoic focus rope', () {
    test('chotki is 1 head + 100 knots with Kyrie dividers', () {
      final chotki = findSeedInstrument('chotki_jesus_prayer_100')!;
      expect(chotki.tradition, TraditionType.christian);
      expect(chotki.material, BeadMaterial.sandalwood);
      expect(chotki.nodeCount, 101);
      expect(chotki.countingBeadsPerRound, 100);
      expect(chotki.reverseOnLoop, isFalse);
      expect(chotki.nodes[0].nodeType, BeadNodeType.headTerminal);
      // Every 25th knot is a Kyrie rest, including the 100th (the wrap point).
      const kyrieMarks = <int>[25, 50, 75, 100];
      for (var i = 1; i <= 100; i++) {
        expect(
          chotki.nodes[i].nodeType,
          kyrieMarks.contains(i)
              ? BeadNodeType.majorDivider
              : BeadNodeType.standardBead,
        );
        expect(
          chotki.nodes[i].prayerContentId,
          kyrieMarks.contains(i) ? 'kyrie_eleison' : 'jesus_prayer_greek',
        );
      }
    });

    test('the focus rope is a 20-node keystone + 4 blocks of 5', () {
      final rope = findSeedInstrument('stoic_focus_rope_20')!;
      expect(rope.tradition, TraditionType.secularStoic);
      expect(rope.material, BeadMaterial.matteBasalt);
      expect(rope.topology, InstrumentTopology.circularLoop);
      expect(rope.nodeCount, 21);
      expect(rope.nodes[0].nodeType, BeadNodeType.headTerminal);
      expect(rope.nodes[0].prayerContentId, 'stoic_keystone');
      for (var block = 0; block < 4; block++) {
        final first = rope.nodes[block * 5 + 1];
        expect(first.nodeType, BeadNodeType.majorDivider);
        expect(first.subSectionIndex, block);
        expect(first.beadNumberInSubSection, 1);
        for (var within = 1; within <= 5; within++) {
          final node = rope.nodes[block * 5 + within];
          expect(node.subSectionIndex, block);
          expect(node.beadNumberInSubSection, within);
        }
      }
    });
  });

  group('SequenceEngine — helpers and edge cases', () {
    test('describe() infers events from two states without a clock', () {
      final mala = _circularInstrument();
      final start = engine.startSession(mala, now: t0);
      final moved = engine.advance(mala, start);
      final described = engine.describe(mala, start, moved);
      expect(described.events, contains(SequenceEventType.beadAdvanced));
      expect(described.node!.index, 1);
      expect(described.didAdvance, isTrue);

      final same = engine.describe(mala, start, start);
      expect(same.events, <SequenceEventType>[SequenceEventType.noChange]);
    });

    test('jumpTo moves the cursor without incrementing the bead total', () {
      final mala = _circularInstrument();
      final start = engine.startSession(mala, now: t0);
      final jumped = engine.jumpTo(mala, start, 42, now: t0);
      expect(jumped.state.currentNodeIndex, 42);
      expect(jumped.state.totalBeadsInSession, 0);
      expect(jumped.node!.index, 42);

      final clamped = engine.jumpTo(mala, jumped.state, 9999, now: t0);
      expect(clamped.state.currentNodeIndex, mala.lastIndex);
    });

    test('an empty template is inert', () {
      const empty = InstrumentTemplate(
        id: 'empty',
        name: LocalizedText.same('Empty'),
        tradition: TraditionType.secularStoic,
        material: BeadMaterial.matteBasalt,
        topology: InstrumentTopology.circularLoop,
        nodes: <BeadNode>[],
      );
      final session = engine.startSession(empty, now: t0);
      final step = engine.advanceDetailed(empty, session, now: t0);
      expect(step.events, <SequenceEventType>[SequenceEventType.noChange]);
      expect(step.state.currentNodeIndex, 0);
      expect(engine.roundLength(empty), 0);
      expect(engine.roundProgress(empty, session), 0);
      expect(empty.validate(), contains('instrument has no nodes'));
    });

    test('tick() refreshes the wall-clock fields only', () {
      final mala = _circularInstrument();
      final session = engine.startSession(mala, now: t0);
      final ticked = engine.tick(session, t0.add(const Duration(seconds: 90)));
      expect(ticked.elapsedSeconds, 90);
      expect(ticked.lastUpdatedAt, t0.add(const Duration(seconds: 90)));
      expect(ticked.currentNodeIndex, 0);
      expect(ticked.totalBeadsInSession, 0);
    });
  });

  group('Seeded Jewish instruments', () {
    /// The canonical order of Exodus 34:6–7, one bead per attribute.
    const attributePrayers = <String>[
      'middot_01_adonai',
      'middot_02_adonai_sheni',
      'middot_03_el',
      'middot_04_rachum',
      'middot_05_vechanun',
      'middot_06_erech_apayim',
      'middot_07_verav_chesed',
      'middot_08_veemet',
      'middot_09_notzer_chesed_laalafim',
      'middot_10_nosei_avon',
      'middot_11_vefesha',
      'middot_12_vechatat',
      'middot_13_veinakeh',
    ];

    test('13 Attributes: shamash head, kavanah header, 13 attribute beads', () {
      final middot = findSeedInstrument('jewish_middot_13')!;
      expect(middot.tradition, TraditionType.jewish);
      expect(middot.material, BeadMaterial.tzitzitWool);
      expect(middot.topology, InstrumentTopology.circularLoop);
      expect(middot.reverseOnLoop, isFalse);
      expect(middot.nodeCount, 15);
      expect(middot.headIndex, 0);
      expect(middot.nodes[0].nodeType, BeadNodeType.headTerminal);
      expect(middot.nodes[0].prayerContentId, 'jewish_shamash_knot');
      expect(middot.nodes[1].nodeType, BeadNodeType.meditationHeader);
      expect(middot.nodes[1].prayerContentId, 'middot_kavanah_intro');
      // Circular-loop contract: every node but the head occupies one touch of
      // the round (the kavanah header narrates but still seats the cursor).
      // The 13 *recited* attributes are asserted below, bead by bead.
      expect(middot.countingBeadsPerRound, 14);
      expect(middot.countableNodeCount, 14);

      // One bead per attribute, in the order the attributes are spoken.
      for (var i = 0; i < 13; i++) {
        final node = middot.nodes[i + 2];
        expect(node.index, i + 2);
        expect(node.nodeType, BeadNodeType.standardBead);
        expect(node.prayerContentId, attributePrayers[i]);
        expect(node.beadNumberInSubSection, i + 1);

        final prayer = findSeedPrayerContent(node.prayerContentId)!;
        expect(prayer.originalScriptLanguage, ScriptSystem.hebrew);
        expect(prayer.hasOriginalScript, isTrue);
        expect(prayer.hasTransliteration, isTrue);
        expect(prayer.translation.es, isNotEmpty);
        expect(prayer.translation.en, isNotEmpty);
        expect(prayer.meditationNote.es, isNotEmpty);
        expect(prayer.meditationNote.en, isNotEmpty);
      }
    });

    test('13 Attributes: a full round walks the kavanah then all 13 beads', () {
      final middot = findSeedInstrument('jewish_middot_13')!;
      var session = engine.startSession(middot, now: t0);
      expect(session.currentNodeIndex, 0);

      final visited = <String>[];
      for (var i = 0; i < 14; i++) {
        final step = engine.advanceDetailed(middot, session, now: t0);
        session = step.state;
        visited.add(middot.nodes[session.currentNodeIndex].prayerContentId);
      }

      expect(visited.first, 'middot_kavanah_intro');
      expect(visited.sublist(1), attributePrayers);
      expect(session.currentNodeIndex, 14);
      expect(session.currentRound, 1);
      expect(session.totalBeadsInSession, 14);

      // Touching the last attribute closes the round and returns to the
      // kavanah header — reverseOnLoop is false, so no Sumeru-style flip.
      final closing = engine.advanceDetailed(middot, session, now: t0);
      expect(
        closing.events,
        containsAll(<SequenceEventType>[
          SequenceEventType.beadAdvanced,
          SequenceEventType.roundCompleted,
        ]),
      );
      expect(closing.events, isNot(contains(SequenceEventType.guruTurnaround)));
      expect(closing.state.currentRound, 2);
      expect(closing.state.currentNodeIndex, 1);
      expect(closing.state.isReversedDirection, isFalse);
      expect(
        closing.loopCompletedEvent,
        isA<LoopCompletedEvent>().having(
          (e) => e.beadsInRound,
          'beadsInRound',
          14,
        ),
      );
    });

    test('15 Psalms of Ascents: fifteen steps of Jerusalem stone', () {
      final shir = findSeedInstrument('jewish_shir_hamaalot_15')!;
      expect(shir.tradition, TraditionType.jewish);
      expect(shir.material, BeadMaterial.jerusalemStone);
      expect(shir.topology, InstrumentTopology.circularLoop);
      expect(shir.reverseOnLoop, isFalse);
      expect(shir.nodeCount, 16);
      expect(shir.nodes[0].nodeType, BeadNodeType.headTerminal);
      expect(shir.nodes[0].prayerContentId, 'jewish_shamash_knot');
      expect(shir.countingBeadsPerRound, 15);

      // Psalms 120 → 134, one bead per Temple step, grouped 5 + 5 + 5.
      for (var step = 1; step <= 15; step++) {
        final node = shir.nodes[step];
        final psalm = 119 + step;
        expect(node.index, step);
        expect(node.nodeType, BeadNodeType.standardBead);
        expect(node.prayerContentId, 'shir_hamaalot_$psalm');
        expect(node.beadNumberInSubSection, step);
        expect(node.subSectionIndex, (step - 1) ~/ 5);
        expect(node.sectionTitle!.es, 'Grado $step · Salmo $psalm');
        expect(node.sectionTitle!.en, 'Step $step · Psalm $psalm');

        final prayer = findSeedPrayerContent(node.prayerContentId)!;
        expect(prayer.originalScriptLanguage, ScriptSystem.hebrew);
        expect(prayer.hasOriginalScript, isTrue);
        // Every step carries its own kavanah meditation, in both languages.
        expect(prayer.meditationNote.es, startsWith('Kavaná del grado'));
        expect(prayer.meditationNote.en, startsWith('Kavanah of step'));
        expect(prayer.translation.es, isNotEmpty);
        expect(prayer.translation.en, isNotEmpty);
      }
    });

    test('15 Psalms of Ascents: ascending 120→134 then the round restarts', () {
      final shir = findSeedInstrument('jewish_shir_hamaalot_15')!;
      var session = engine.startSession(shir, now: t0);

      final visited = <String>[];
      for (var i = 0; i < 15; i++) {
        final step = engine.advanceDetailed(shir, session, now: t0);
        session = step.state;
        visited.add(shir.nodes[session.currentNodeIndex].prayerContentId);
      }
      expect(visited, [for (var p = 120; p <= 134; p++) 'shir_hamaalot_$p']);
      expect(session.totalBeadsInSession, 15);
      expect(session.currentRound, 1);

      final closing = engine.advanceDetailed(shir, session, now: t0);
      expect(
        closing.events,
        containsAll(<SequenceEventType>[
          SequenceEventType.beadAdvanced,
          SequenceEventType.roundCompleted,
        ]),
      );
      expect(closing.state.currentRound, 2);
      // The ascent begins again at the first step, Psalm 120.
      expect(closing.state.currentNodeIndex, 1);
      expect(
        shir.nodes[closing.state.currentNodeIndex].prayerContentId,
        'shir_hamaalot_120',
      );
    });
  });
}
