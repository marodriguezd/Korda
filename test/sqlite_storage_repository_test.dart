/// Exercises the production persistence path: [SqliteStorageRepository] on
/// `sqflite_common_ffi`, backed by a real database file in a temp directory.
///
/// The other suites use an in-memory double, which cannot catch a broken
/// `CREATE TABLE`, a bad upsert or a wrong `ORDER BY`, so this suite is what
/// actually proves Resume-on-restart and the JSON export work against SQLite.
library;

import 'dart:io';

import 'package:flutter_test/flutter_test.dart';
import 'package:korda/data/backup/json_portability_service.dart';
import 'package:korda/data/database/sqlite_storage_repository.dart';
import 'package:korda/data/seeds/default_catalog_seeds.dart';
import 'package:korda/domain/models/bead_node.dart';
import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/practice_goal.dart';
import 'package:korda/domain/models/prayer_text.dart';
import 'package:korda/domain/models/session_state.dart';
import 'package:korda/domain/models/tradition_profile.dart';
import 'package:korda/domain/services/sequence_engine.dart';
import 'package:korda/domain/services/storage_repository.dart';
import 'package:path/path.dart' as p;

void main() {
  const engine = SequenceEngine();
  final t0 = DateTime(2026, 4, 2, 9, 30);

  late Directory tempDir;
  late SqliteStorageRepository repository;

  setUp(() async {
    tempDir = Directory.systemTemp.createTempSync('korda_sqlite_test');
    repository = SqliteStorageRepository(
      databasePath: p.join(tempDir.path, 'korda.db'),
    );
    await repository.initialize();
  });

  tearDown(() async {
    await repository.dispose();
    if (tempDir.existsSync()) {
      tempDir.deleteSync(recursive: true);
    }
  });

  group('schema + seeding', () {
    test('installs the full seed catalog on a cold database', () async {
      final instruments = await repository.loadInstruments();
      expect(instruments, hasLength(kSeedInstrumentIds.length));
      expect(instruments.map((t) => t.id).toSet(), kSeedInstrumentIds.toSet());

      final prayers = await repository.loadPrayerCatalog();
      expect(prayers, isNotEmpty);
      expect(prayers.keys, contains('gayatri_mantra'));
      expect(
        prayers['gayatri_mantra']!.originalScriptLanguage,
        ScriptSystem.devanagari,
      );
    });

    test('re-initialising never duplicates or overwrites seeds', () async {
      final before = await repository.loadInstruments();
      await repository.initialize();
      final after = await repository.loadInstruments();
      expect(after, hasLength(before.length));
      expect(after.map((t) => t.id).toList(), before.map((t) => t.id).toList());
    });

    test('a fresh session store is empty', () async {
      expect(await repository.loadActiveSession(), isNull);
      expect(await repository.loadGoals(), isEmpty);
      expect(await repository.loadCompletionLogs(), isEmpty);
      expect(await repository.loadSettings(), isEmpty);
    });
  });

  group('instruments', () {
    test(
      'reads back the full node list, in order and in tradition order',
      () async {
        final instruments = await repository.loadInstruments();
        final mala = instruments.firstWhere((t) => t.id == 'mala_gayatri_108');

        expect(mala.topology, InstrumentTopology.circularLoop);
        expect(mala.reverseOnLoop, isTrue);
        expect(mala.material, BeadMaterial.rudraksha);
        expect(mala.nodeCount, 109);
        // Ordering survives the round trip through two tables.
        for (var i = 0; i < mala.nodeCount; i++) {
          expect(mala.nodes[i].index, i);
        }
        expect(mala.nodes[0].nodeType, BeadNodeType.headTerminal);
        expect(mala.nodes[108].beadNumberInSubSection, 108);
        expect(mala.nodes[0].visualRadiusScale, 1.6);
        expect(mala.validate(), isEmpty);

        // Instruments are grouped by tradition, traditions in their declared
        // order, names alphabetical inside each group.
        final groups = <TraditionType>[];
        for (final template in instruments) {
          if (groups.isEmpty || groups.last != template.tradition) {
            groups.add(template.tradition);
          }
        }
        expect(groups, TraditionType.values);
        for (final tradition in TraditionType.values) {
          final names = instruments
              .where((t) => t.tradition == tradition)
              .map((t) => t.name.en)
              .toList();
          final sorted = List<String>.of(names)..sort();
          expect(names, sorted, reason: '${tradition.id} names must be sorted');
        }
      },
    );

    test('upserts a custom instrument and its nodes', () async {
      final base = findSeedInstrument('stoic_focus_rope_20')!;
      final custom = base.copyWith(
        id: 'custom_rope_abc',
        isCustom: true,
        name: const LocalizedText({'es': 'Mi cuerda', 'en': 'My rope'}),
      );
      await repository.saveInstrument(custom);

      final loaded = await repository.loadInstrument('custom_rope_abc');
      expect(loaded, isNotNull);
      expect(loaded!.isCustom, isTrue);
      expect(loaded.name.en, 'My rope');
      expect(loaded.nodeCount, base.nodeCount);

      // A second save replaces rather than appends.
      final renamed = loaded.copyWith(
        name: const LocalizedText({'es': 'Mi cuerda 2', 'en': 'My rope 2'}),
      );
      await repository.saveInstrument(renamed);
      final again = await repository.loadInstrument('custom_rope_abc');
      expect(again!.name.en, 'My rope 2');
      expect(again.nodeCount, base.nodeCount);
    });

    test(
      'refuses to delete a seeded instrument but drops a custom one',
      () async {
        await repository.deleteInstrument('mala_gayatri_108');
        expect(await repository.loadInstrument('mala_gayatri_108'), isNotNull);

        final custom = findSeedInstrument('tasbih_33_loop')!
            .copyWith(id: 'custom_tasbih_x', isCustom: true);
        await repository.saveInstrument(custom);
        expect(await repository.loadInstrument('custom_tasbih_x'), isNotNull);

        await repository.deleteInstrument('custom_tasbih_x');
        expect(await repository.loadInstrument('custom_tasbih_x'), isNull);
      },
    );

    test('rejects a structurally invalid template', () async {
      final broken = findSeedInstrument('tasbih_33_loop')!.copyWith(
        id: 'custom_broken',
        isCustom: true,
        // Node indices no longer match their positions.
        nodes: findSeedInstrument('tasbih_33_loop')!.nodes
            .map((n) => n.copyWith(index: 999))
            .toList(),
      );
      expect(
        () => repository.saveInstrument(broken),
        throwsA(isA<StorageFormatException>()),
      );
    });
  });

  group('session persistence', () {
    test('stores and restores the exact cursor (Resume)', () async {
      final mala = findSeedInstrument('mala_gayatri_108')!;
      var session = engine.startSession(mala, goalId: 'goal_x', now: t0);
      for (var i = 0; i < 42; i++) {
        session = engine.advance(mala, session);
      }

      final before = DateTime.now();
      await repository.saveSessionState(session);

      final restored = await repository.loadActiveSession();
      expect(restored, isNotNull);
      expect(restored!.instrumentId, 'mala_gayatri_108');
      expect(restored.currentNodeIndex, 42);
      expect(restored.totalBeadsInSession, 42);
      expect(restored.currentRound, 1);
      expect(restored.isReversedDirection, isFalse);
      expect(restored.activeGoalId, 'goal_x');
      expect(restored.startedAt, t0);
      expect(
        restored.lastUpdatedAt.isBefore(
          before.subtract(const Duration(seconds: 1)),
        ),
        isFalse,
      );
      // Resume is exact: 66 beads still ahead in the round.
      expect(engine.beadsRemainingInRound(mala, restored), 66);

      await repository.clearSessionState();
      expect(await repository.loadActiveSession(), isNull);
    });

    test(
      'overwrites the single session row rather than accumulating',
      () async {
        final mala = findSeedInstrument('mala_gayatri_108')!;
        var session = engine.startSession(mala, now: t0);
        await repository.saveSessionState(session);

        for (var i = 0; i < 5; i++) {
          session = engine.advance(mala, session);
          await repository.saveSessionState(session);
        }
        final restored = await repository.loadActiveSession();
        expect(restored!.currentNodeIndex, 5);
        expect(restored.totalBeadsInSession, 5);
      },
    );

    test(
      'persists a reversed-direction mala session across the turnaround',
      () async {
        final mala = findSeedInstrument('mala_gayatri_108')!;
        var session = engine.startSession(mala, now: t0);
        for (var i = 0; i < 109; i++) {
          session = engine.advance(mala, session);
        }
        await repository.saveSessionState(session);

        final restored = (await repository.loadActiveSession())!;
        expect(restored.currentNodeIndex, 107);
        expect(restored.isReversedDirection, isTrue);
        expect(restored.currentRound, 2);
        expect(restored.totalBeadsInSession, 109);
      },
    );
  });

  group('goals, history and settings', () {
    test('round-trips a goal including its nullable completion date', () async {
      final goal = PracticeGoal(
        id: 'goal_novena',
        title: const LocalizedText({
          'es': 'Novena de 9 días',
          'en': 'Nine-day novena',
        }),
        tradition: TraditionType.christian,
        instrumentId: 'rosary_catholic',
        targetTotalBeads: 0,
        accumulatedBeads: 72,
        targetDays: 9,
        completedDays: 3,
        lastCompletedDate: DateTime(2026, 4),
        createdAt: t0,
        note: const LocalizedText({'es': 'Por la paz.', 'en': 'For peace.'}),
      );
      await repository.saveGoal(goal);

      final loaded = (await repository.loadGoals()).single;
      expect(loaded.id, goal.id);
      expect(loaded.title.es, goal.title.es);
      expect(loaded.title.en, goal.title.en);
      expect(loaded.tradition, TraditionType.christian);
      expect(loaded.targetDays, 9);
      expect(loaded.completedDays, 3);
      expect(loaded.lastCompletedDate, DateTime(2026, 4));
      expect(loaded.note.en, 'For peace.');
      expect(loaded.progress, closeTo(3 / 9, 0.0001));
      expect(loaded.isComplete, isFalse);

      // A goal with no completion date must round-trip as null, not as now().
      await repository.saveGoal(
        goal.copyWith(id: 'goal_fresh', lastCompletedDate: null),
      );
      final fresh = (await repository.loadGoals()).firstWhere(
        (g) => g.id == 'goal_fresh',
      );
      expect(fresh.lastCompletedDate, isNull);

      await repository.deleteGoal('goal_novena');
      expect(await repository.loadGoals(), hasLength(1));
    });

    test('round-trips German text through the i18n columns', () async {
      final goal = PracticeGoal(
        id: 'goal_de',
        title: const LocalizedText({
          'es': 'Novena de 9 días',
          'en': 'Nine-day novena',
          'de': 'Neuntägige Novene',
        }),
        tradition: TraditionType.christian,
        instrumentId: 'rosary_catholic',
        targetTotalBeads: 0,
        targetDays: 9,
        createdAt: t0,
        note: const LocalizedText({
          'es': 'Por la paz.',
          'en': 'For peace.',
          'de': 'Für den Frieden.',
        }),
      );
      await repository.saveGoal(goal);
      final loaded = (await repository.loadGoals()).single;
      expect(loaded.title.de, 'Neuntägige Novene');
      expect(loaded.title.resolve('de'), 'Neuntägige Novene');
      expect(loaded.note.de, 'Für den Frieden.');
    });

    test(
      'appends history newest-first and honours the limit contract',
      () async {
        for (var i = 0; i < 5; i++) {
          await repository.appendCompletionLog(
            CompletionLog(
              id: 'log_$i',
              instrumentId: 'mala_gayatri_108',
              beadsCounted: 108 * (i + 1),
              roundsCompleted: i + 1,
              startedAt: t0,
              endedAt: t0.add(Duration(minutes: i)),
            ),
          );
        }

        final all = await repository.loadCompletionLogs(limit: 0);
        expect(all, hasLength(5));
        expect(all.first.beadsCounted, 540); // the latest, not the earliest
        expect(all.last.beadsCounted, 108);
        expect(all.first.durationSeconds, 240);

        final top = await repository.loadCompletionLogs(limit: 2);
        expect(top, hasLength(2));
        expect(top.map((l) => l.id).toList(), <String>['log_4', 'log_3']);

        // The contract's default is 100.
        expect((await repository.loadCompletionLogs()).length, 5);
      },
    );

    test('round-trips settings as a flat key/value map', () async {
      expect(await repository.loadSettings(), isEmpty);

      await repository.saveSettings(<String, String>{
        'language': 'es',
        'tradition': 'islamic',
      });
      expect(await repository.loadSettings(), <String, String>{
        'language': 'es',
        'tradition': 'islamic',
      });

      // saveSettings merges.
      await repository.saveSettings(<String, String>{'language': 'en'});
      final merged = await repository.loadSettings();
      expect(merged['language'], 'en');
      expect(merged['tradition'], 'islamic');
    });
  });

  group('JSON export against the real database', () {
    test(
      'export → import restores instruments, goals, history and session',
      () async {
        final mala = findSeedInstrument('mala_gayatri_108')!;
        var session = engine.startSession(mala, goalId: 'goal_e', now: t0);
        for (var i = 0; i < 7; i++) {
          session = engine.advance(mala, session);
        }
        await repository.saveSessionState(session);
        await repository.saveGoal(
          PracticeGoal(
            id: 'goal_e',
            title: const LocalizedText({'es': 'Meta', 'en': 'Goal'}),
            tradition: TraditionType.hinduBuddhist,
            instrumentId: mala.id,
            targetTotalBeads: 108000,
            accumulatedBeads: 7,
            createdAt: t0,
          ),
        );
        await repository.appendCompletionLog(
          CompletionLog(
            id: 'log_e',
            instrumentId: mala.id,
            beadsCounted: 7,
            roundsCompleted: 0,
            startedAt: t0,
            endedAt: t0.add(const Duration(minutes: 2)),
          ),
        );
        await repository.saveSettings(<String, String>{'language': 'es'});

        final json = await JsonPortabilityService(repository: repository)
            .exportToJson();
        expect(json, contains('"schemaVersion"'));

        // Restore into a completely separate database file.
        final otherDir = Directory.systemTemp.createTempSync(
          'korda_sqlite_dst',
        );
        addTearDown(() {
          if (otherDir.existsSync()) otherDir.deleteSync(recursive: true);
        });
        final target = SqliteStorageRepository(
          databasePath: p.join(otherDir.path, 'korda.db'),
        );
        await target.initialize();
        addTearDown(target.dispose);

        final report = await JsonPortabilityService(repository: target)
            .importFromJson(json);

        expect(report.instruments, greaterThan(0));
        expect(report.goals, 1);
        expect(report.historyEntries, 1);
        expect(report.sessionRestored, isTrue);

        final restoredMala = await target.loadInstrument('mala_gayatri_108');
        expect(restoredMala, isNotNull);
        expect(restoredMala!.nodeCount, 109);
        expect((await target.loadGoals()).single.accumulatedBeads, 7);
        expect(
          (await target.loadCompletionLogs(limit: 0)).single.beadsCounted,
          7,
        );
        expect((await target.loadActiveSession())!.currentNodeIndex, 7);
        expect((await target.loadSettings())['language'], 'es');
      },
    );
  });

  group('performance', () {
    // The spec budgets <5 ms for the per-transition session upsert, because the
    // cursor is written on *every* bead touch. This asserts the documented
    // budget directly (rather than a made-up speedup claim), and re-reads the
    // cursor afterwards to prove the fast path is still correct.
    test('session upsert stays inside the <5 ms per-transition budget', () async {
      final mala = findSeedInstrument('mala_gayatri_108')!;
      var session = engine.startSession(mala, now: t0);

      const transitions = 500;
      final watch = Stopwatch()..start();
      for (var i = 0; i < transitions; i++) {
        session = engine.advance(mala, session);
        await repository.saveSessionState(session);
      }
      watch.stop();

      final perUpsertMicros = watch.elapsedMicroseconds / transitions;
      expect(
        perUpsertMicros,
        lessThan(5000),
        reason:
            'average session upsert was '
            '${(perUpsertMicros / 1000).toStringAsFixed(3)} ms, budget is 5 ms',
      );

      final restored = await repository.loadActiveSession();
      expect(restored, isNotNull);
      expect(restored!.totalBeadsInSession, transitions);
      expect(restored.currentNodeIndex, session.currentNodeIndex);
      expect(restored.currentRound, session.currentRound);
      expect(restored.isReversedDirection, session.isReversedDirection);
    });
  });

  group('lifecycle', () {
    test('throws a clear StateError when used before initialize()', () async {
      final freshDir = Directory.systemTemp.createTempSync(
        'korda_sqlite_uninit',
      );
      addTearDown(() {
        if (freshDir.existsSync()) freshDir.deleteSync(recursive: true);
      });
      final uninitialised = SqliteStorageRepository(
        databasePath: p.join(freshDir.path, 'korda.db'),
      );

      expect(() => uninitialised.loadInstruments(), throwsA(isA<StateError>()));
      expect(
        () => uninitialised.loadActiveSession(),
        throwsA(isA<StateError>()),
      );
    });

    test('dispose is safe to call twice', () async {
      await repository.dispose();
      await repository.dispose();
    });
  });

  group('startup data cluster (audit 2026-12-14)', () {
    Future<SqliteStorageRepository> boot(
      String path, {
      List<InstrumentTemplate>? seedInstruments,
      List<PrayerContent>? seedContents,
    }) async {
      final repo = SqliteStorageRepository(
        databasePath: path,
        seedInstruments: seedInstruments,
        seedPrayerContents: seedContents,
      );
      await repo.initialize();
      addTearDown(repo.dispose);
      return repo;
    }

    test('a failed initialize is not cached: the next call retries', () async {
      final dir = Directory.systemTemp.createTempSync('korda_retry_test');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      // A regular file where the database's parent directory must be:
      // opening the database fails deterministically.
      final blocker = File(p.join(dir.path, 'blocker'))..createSync();
      final path = p.join(blocker.path, 'korda.db');
      final repo = SqliteStorageRepository(databasePath: path);
      addTearDown(repo.dispose);

      await expectLater(repo.initialize(), throwsA(anything));

      blocker.deleteSync();
      Directory(blocker.path).createSync();
      await repo.initialize();
      final instruments = await repo.loadInstruments();
      expect(instruments, hasLength(kSeedInstrumentIds.length));
    });

    test('user edits to a seed text survive a reboot', () async {
      final dir = Directory.systemTemp.createTempSync('korda_edit_test');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final path = p.join(dir.path, 'korda.db');
      final seed = buildDefaultPrayerContents().firstWhere(
        (c) => c.id == 'gayatri_mantra',
      );
      final edited = PrayerContent(
        id: seed.id,
        title: seed.title.withValue('es', 'Título propio de Miguel'),
        originalScript: seed.originalScript,
        transliteration: seed.transliteration,
        translation: seed.translation,
        meditationNote: seed.meditationNote,
        originalScriptLanguage: seed.originalScriptLanguage,
      );

      final first = await boot(path);
      await first.savePrayerContents(<PrayerContent>[edited]);
      await first.dispose();

      final second = await boot(path);
      final stored = (await second.loadPrayerCatalog())['gayatri_mantra']!;
      expect(stored.title.es, 'Título propio de Miguel');
    });

    test('a newly shipped language fills in without touching edits', () async {
      final dir = Directory.systemTemp.createTempSync('korda_fill_test');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final path = p.join(dir.path, 'korda.db');
      const v1 = PrayerContent(
        id: 'fill_probe',
        title: LocalizedText(<String, String>{'es': 'Uno', 'en': 'One'}),
      );
      const v2 = PrayerContent(
        id: 'fill_probe',
        title: LocalizedText(<String, String>{
          'es': 'Uno',
          'en': 'One',
          'de': 'Eins',
        }),
      );

      final first = await boot(path, seedContents: const <PrayerContent>[v1]);
      await first.savePrayerContents(<PrayerContent>[
        PrayerContent(
          id: 'fill_probe',
          title: v1.title.withValue('es', 'Uno editado'),
        ),
      ]);
      await first.dispose();

      final second = await boot(path, seedContents: const <PrayerContent>[v2]);
      final stored = (await second.loadPrayerCatalog())['fill_probe']!;
      expect(stored.title.de, 'Eins');
      expect(stored.title.es, 'Uno editado');
    });

    test('a stale Rosary is re-pointed at the current mystery set', () async {
      final dir = Directory.systemTemp.createTempSync('korda_rosary_test');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final path = p.join(dir.path, 'korda.db');
      final today = mysterySetForWeekday(DateTime.now().weekday);
      final stale = RosaryMysterySet.values.firstWhere((s) => s != today);
      final staleSeeds = <InstrumentTemplate>[
        for (final t in buildDefaultInstrumentTemplates())
          if (t.id == kRosaryInstrumentId)
            buildRosary(mysterySet: stale)
          else
            t,
      ];

      final first = await boot(path, seedInstruments: staleSeeds);
      final installed = await first.loadInstrument(kRosaryInstrumentId);
      expect(
        installed!.nodes
            .where((n) => n.nodeType == BeadNodeType.meditationHeader)
            .map((n) => n.prayerContentId),
        contains('mystery_${stale.id}_1'),
      );
      await first.dispose();

      final second = await boot(path);
      final refreshed = await second.loadInstrument(kRosaryInstrumentId);
      final todays = buildDefaultRosary();
      expect(
        refreshed!.nodes
            .where((n) => n.nodeType == BeadNodeType.meditationHeader)
            .map((n) => n.prayerContentId),
        orderedEquals(
          todays.nodes
              .where((n) => n.nodeType == BeadNodeType.meditationHeader)
              .map((n) => n.prayerContentId),
        ),
      );
    });

    test('a user-customized mystery node is left alone', () async {
      final dir = Directory.systemTemp.createTempSync('korda_rosary2_test');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });
      final path = p.join(dir.path, 'korda.db');
      final today = mysterySetForWeekday(DateTime.now().weekday);
      final stale = RosaryMysterySet.values.firstWhere((s) => s != today);
      final staleSeeds = <InstrumentTemplate>[
        for (final t in buildDefaultInstrumentTemplates())
          if (t.id == kRosaryInstrumentId)
            buildRosary(mysterySet: stale)
          else
            t,
      ];

      final first = await boot(path, seedInstruments: staleSeeds);
      final rosary = await first.loadInstrument(kRosaryInstrumentId);
      final customized = InstrumentTemplate(
        id: rosary!.id,
        name: rosary.name,
        tradition: rosary.tradition,
        material: rosary.material,
        topology: rosary.topology,
        description: rosary.description,
        nodes: <BeadNode>[
          for (final node in rosary.nodes)
            if (node.nodeType == BeadNodeType.meditationHeader &&
                node.subSectionIndex == 1)
              BeadNode(
                index: node.index,
                id: node.id,
                nodeType: node.nodeType,
                prayerContentId: 'ave_maria',
                sectionTitle: node.sectionTitle,
                beadNumberInSubSection: node.beadNumberInSubSection,
                visualRadiusScale: node.visualRadiusScale,
                subSectionIndex: node.subSectionIndex,
              )
            else
              node,
        ],
      );
      await first.saveInstrument(customized);
      await first.dispose();

      final second = await boot(path);
      final stored = await second.loadInstrument(kRosaryInstrumentId);
      final mysteries = stored!.nodes
          .where((n) => n.nodeType == BeadNodeType.meditationHeader)
          .toList();
      // The customized decade keeps the user's prayer…
      expect(
        mysteries.firstWhere((n) => n.subSectionIndex == 1).prayerContentId,
        'ave_maria',
      );
      // …while the untouched canonical decades move to today's set.
      expect(
        mysteries.firstWhere((n) => n.subSectionIndex == 2).prayerContentId,
        'mystery_${today.id}_2',
      );
    });
  });
}
