/// Round-trip tests for the versioned JSON portability service.
///
/// Uses an in-memory [StorageRepository] so the codec, the bundle schema and
/// the import/export pipeline are all exercised without touching SQLite.
library;

import 'package:flutter_test/flutter_test.dart';
import 'package:korda/data/backup/json_portability_service.dart';
import 'package:korda/data/in_memory_storage_repository.dart';
import 'package:korda/data/seeds/default_catalog_seeds.dart';

import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/practice_goal.dart';
import 'package:korda/domain/models/session_state.dart';
import 'package:korda/domain/models/tradition_profile.dart';
import 'package:korda/domain/services/sequence_engine.dart';
import 'package:korda/domain/services/storage_repository.dart';

import 'support/seed_lookup.dart';

void main() {
  const engine = SequenceEngine();
  final t0 = DateTime(2026, 2, 3, 7, 15);

  PracticeGoal buildGoal() => PracticeGoal(
    id: 'goal_sadhana_108k',
    title: const LocalizedText({
      'es': 'Sadhana: 108.000 Gayatrí',
      'en': 'Sadhana: 108,000 Gayatri',
    }),
    tradition: TraditionType.hinduBuddhist,
    instrumentId: 'mala_gayatri_108',
    targetTotalBeads: 108000,
    accumulatedBeads: 216,
    targetDays: 40,
    completedDays: 2,
    lastCompletedDate: DateTime(2026, 2, 2),
    createdAt: t0,
    note: const LocalizedText({'es': 'Cuarenta días.', 'en': 'Forty days.'}),
  );

  group('KordaBackupBundle codec', () {
    test('round-trips through JSON without loss', () {
      final mala = seedInstrumentById('mala_gayatri_108')!;
      final bundle = KordaBackupBundle(
        schemaVersion: JsonPortabilityService.schemaVersion,
        exportedAt: t0,
        instruments: <InstrumentTemplate>[mala],
        prayerContents: buildDefaultPrayerContents(),
        goals: <PracticeGoal>[buildGoal()],
        history: <CompletionLog>[
          CompletionLog(
            id: 'log_1',
            instrumentId: mala.id,
            goalId: 'goal_sadhana_108k',
            beadsCounted: 108,
            roundsCompleted: 1,
            startedAt: t0,
            endedAt: t0.add(const Duration(minutes: 21)),
          ),
        ],
        session: engine.startSession(
          mala,
          goalId: 'goal_sadhana_108k',
          now: t0,
        ),
        settings: const <String, String>{
          'language': 'es',
          'tradition': 'islamic',
        },
      );

      final service = JsonPortabilityService(repository: _UnusedRepository());
      final json = service.bundleToJson(bundle);
      expect(json, contains('"schemaVersion"'));
      expect(json, contains('mala_gayatri_108'));

      final restored = service.bundleFromJson(json);
      expect(restored.schemaVersion, bundle.schemaVersion);
      expect(restored.exportedAt, bundle.exportedAt);
      expect(restored.instruments, hasLength(1));
      expect(restored.prayerContents, hasLength(bundle.prayerContents.length));
      expect(restored.goals, hasLength(1));
      expect(restored.history, hasLength(1));
      expect(restored.session, isNotNull);
      expect(restored.session!.instrumentId, mala.id);
      expect(restored.session!.activeGoalId, 'goal_sadhana_108k');
      expect(restored.settings['language'], 'es');

      // Second round-trip is byte-identical (stable key order, no drift).
      expect(service.bundleToJson(restored), json);
    });

    test('rejects malformed documents with StorageFormatException', () {
      final service = JsonPortabilityService(repository: _UnusedRepository());
      expect(
        () => service.bundleFromJson(''),
        throwsA(isA<StorageFormatException>()),
      );
      expect(
        () => service.bundleFromJson('not json at all'),
        throwsA(isA<StorageFormatException>()),
      );
      expect(
        () => service.bundleFromJson('[1, 2, 3]'),
        throwsA(isA<StorageFormatException>()),
      );
      expect(
        () => service.bundleFromJson('{"app":"korda"}'),
        throwsA(isA<StorageFormatException>()),
      );
      expect(
        () => service.bundleFromJson(
          '{"schemaVersion": ${JsonPortabilityService.schemaVersion + 1}}',
        ),
        throwsA(isA<StorageFormatException>()),
      );
    });
  });

  group('JsonPortabilityService export/import', () {
    test(
      'exports the live repository and restores it into a fresh one',
      () async {
        final source = InMemoryStorageRepository();
        await source.initialize();
        await source.savePrayerContents(buildDefaultPrayerContents());
        await source.saveInstrument(seedInstrumentById('tasbih_99_fatimah')!);
        await source.saveGoal(buildGoal());
        await source.saveSessionState(
          engine.startSession(seedInstrumentById('mala_gayatri_108')!, now: t0),
        );
        await source.saveSettings(<String, String>{'language': 'en'});
        await source.appendCompletionLog(
          CompletionLog(
            id: 'log_a',
            instrumentId: 'tasbih_99_fatimah',
            beadsCounted: 99,
            roundsCompleted: 1,
            startedAt: t0,
            endedAt: t0.add(const Duration(minutes: 9)),
          ),
        );

        final service = JsonPortabilityService(repository: source);
        final bundle = await service.buildBundle();
        expect(bundle.instruments, hasLength(1));
        expect(bundle.goals, hasLength(1));
        expect(bundle.history, hasLength(1));
        expect(bundle.session, isNotNull);
        expect(bundle.settings['language'], 'en');

        final json = await service.exportToJson();
        expect(json, contains('"instruments"'));

        final target = InMemoryStorageRepository();
        await target.initialize();
        final report = await JsonPortabilityService(repository: target)
            .importFromJson(json);

        expect(report.instruments, 1);
        expect(report.goals, 1);
        expect(report.historyEntries, 1);
        expect(report.sessionRestored, isTrue);
        expect(report.warnings, isEmpty);

        final restored = await _instrumentById(target, 'tasbih_99_fatimah');
        expect(restored, isNotNull);
        expect(restored!.nodeCount, 100);
        expect(restored.topology, InstrumentTopology.circularLoop);
        expect(restored.nodes[33].prayerContentId, 'subhan_allah');
        expect(await target.loadPrayerCatalog(), isNotEmpty);
        expect((await target.loadGoals()).single.accumulatedBeads, 216);
        expect((await target.loadCompletionLogs()).single.beadsCounted, 99);
        expect((await target.loadSettings())['language'], 'en');
        expect(
          (await target.loadActiveSession())!.instrumentId,
          'mala_gayatri_108',
        );
      },
    );

    test('an exported session resumes at the exact bead index', () async {
      final mala = seedInstrumentById('mala_gayatri_108')!;
      var session = engine.startSession(mala, now: t0);
      for (var i = 0; i < 42; i++) {
        session = engine.advance(mala, session);
      }

      final source = InMemoryStorageRepository();
      await source.initialize();
      await source.saveSessionState(session);

      final json = await JsonPortabilityService(repository: source)
          .exportToJson();
      final target = InMemoryStorageRepository();
      await target.initialize();
      await JsonPortabilityService(repository: target).importFromJson(json);

      final resumed = (await target.loadActiveSession())!;
      expect(resumed.currentNodeIndex, 42);
      expect(resumed.totalBeadsInSession, 42);
      expect(resumed.currentRound, 1);
      expect(resumed.isReversedDirection, isFalse);
      expect(engine.beadsRemainingInRound(mala, resumed), 66);
    });

    test(
      'replaceExisting clears stale custom data and warns about it',
      () async {
        // The document being restored: one seeded instrument and one goal.
        final backupRepo = InMemoryStorageRepository();
        await backupRepo.initialize();
        await backupRepo.saveInstrument(
          seedInstrumentById('mala_gayatri_108')!,
        );
        await backupRepo.saveGoal(buildGoal());
        final json = await JsonPortabilityService(repository: backupRepo)
            .exportToJson();

        // The device being restored onto already holds unrelated custom data.
        final device = InMemoryStorageRepository();
        await device.initialize();
        await device.saveInstrument(
          seedInstrumentById('stoic_focus_rope_20')!
              .copyWith(id: 'custom_rope', isCustom: true),
        );
        await device.saveGoal(
          PracticeGoal(
            id: 'goal_stale',
            title: const LocalizedText.same('Stale'),
            tradition: TraditionType.secularStoic,
            instrumentId: 'custom_rope',
            targetTotalBeads: 100,
            createdAt: t0,
          ),
        );

        final report = await JsonPortabilityService(repository: device)
            .importFromJson(json, replaceExisting: true);

        expect(report.warnings, isNotEmpty);
        expect(
          report.warnings.join(' '),
          allOf(contains('custom_rope'), contains('goal_stale')),
        );
        expect(await _instrumentById(device, 'custom_rope'), isNull);
        expect(
          (await device.loadGoals()).map((g) => g.id),
          isNot(contains('goal_stale')),
        );
        // The restored document survives, and the goal it carries is intact.
        expect(await _instrumentById(device, 'mala_gayatri_108'), isNotNull);
        expect((await device.loadGoals()).single.id, 'goal_sadhana_108k');
        expect(report.sessionRestored, isFalse);
      },
    );

    test(
      'replaceExisting keeps custom data that the document also carries',
      () async {
        final repo = InMemoryStorageRepository();
        await repo.initialize();
        await repo.saveInstrument(
          seedInstrumentById('stoic_focus_rope_20')!
              .copyWith(id: 'custom_rope', isCustom: true),
        );

        final service = JsonPortabilityService(repository: repo);
        final json = await service.exportToJson();
        final report = await service.importFromJson(
          json,
          replaceExisting: true,
        );

        // A round-trip must never delete the user's own instrument.
        expect(report.warnings, isEmpty);
        expect(await _instrumentById(repo, 'custom_rope'), isNotNull);
      },
    );
  });
}

/// Test-side single-instrument lookup over [StorageRepository.loadInstruments].
Future<InstrumentTemplate?> _instrumentById(
  StorageRepository repository,
  String id,
) async {
  for (final template in await repository.loadInstruments()) {
    if (template.id == id) return template;
  }
  return null;
}

/// Placeholder used by the pure-codec tests, which never call the repository.
class _UnusedRepository extends InMemoryStorageRepository {
  @override
  Future<List<InstrumentTemplate>> loadInstruments() async =>
      throw UnsupportedError('not used');
}
