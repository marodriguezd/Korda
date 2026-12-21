/// End-to-end widget tests for the presentation layer.
///
/// These pump the *real* screens against the in-memory repository, so they
/// prove the whole graph wires up: providers → engine → persistence → UI, and
/// that a bead touch actually advances and is saved.
///
/// Note: the session screen owns a repeating pulse animation and a 1 s clock
/// timer, so these tests use explicit `pump(duration)` steps instead of
/// `pumpAndSettle`, and always unmount before finishing so no timer leaks.
library;

import 'dart:io';

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:korda/app.dart';
import 'package:korda/data/database/sqlite_storage_repository.dart';
import 'package:korda/data/in_memory_storage_repository.dart';
import 'package:korda/data/seeds/default_catalog_seeds.dart';
import 'package:korda/domain/models/practice_goal.dart';
import 'package:korda/domain/models/tradition_profile.dart';
import 'package:korda/presentation/providers/app_providers.dart';
import 'package:korda/presentation/screens/catalog_and_builder_screen.dart';
import 'package:korda/presentation/screens/goals_and_settings_screen.dart';
import 'package:korda/presentation/screens/session_screen.dart';
import 'package:korda/theme/chameleon_theme.dart';
import 'package:korda/theme/localization_strings.dart';
import 'package:path/path.dart' as p;

/// A minimal host that still provides the Material localization delegates the
/// real app installs, so a Spanish `locale` never asserts.
Widget _host(ProviderContainer container, Widget home) =>
    UncontrolledProviderScope(
      container: container,
      child: MaterialApp(
        theme: container.read(themeProvider),
        locale: container.read(localeProvider),
        localizationsDelegates: GlobalMaterialLocalizations.delegates,
        supportedLocales: const <Locale>[
          Locale('es', 'ES'),
          Locale('en', 'US'),
        ],
        home: home,
      ),
    );

/// Records goal traffic so the credit path can be observed directly.
class CountingStorageRepository extends InMemoryStorageRepository {
  int loadGoalCalls = 0;
  int saveGoalCalls = 0;

  @override
  Future<List<PracticeGoal>> loadGoals() async {
    loadGoalCalls++;
    return super.loadGoals();
  }

  @override
  Future<void> saveGoal(PracticeGoal goal) async {
    saveGoalCalls++;
    return super.saveGoal(goal);
  }
}

/// Unmounts everything and lets the framework tear the tree down cleanly.
Future<void> _unmount(WidgetTester tester) async {
  await tester.pumpWidget(const SizedBox.shrink());
  await tester.pump(const Duration(milliseconds: 50));
}

void main() {
  late InMemoryStorageRepository repository;

  setUp(() async {
    repository = InMemoryStorageRepository();
    await repository.initialize();
    await repository.seedCatalog();
  });

  List<Override> overrides() => <Override>[
    storageRepositoryProvider.overrideWithValue(repository),
  ];

  group('voice cadence wiring', () {
    test('a sensitivity change retunes the same live detector', () async {
      final container = ProviderContainer(overrides: overrides());
      addTearDown(container.dispose);

      final detector = container.read(voiceCadenceDetectorProvider);
      final thresholdBefore = detector.config.dbThreshold;

      await container.read(settingsProvider.notifier).setVadSensitivity(0.95);

      expect(container.read(voiceCadenceDetectorProvider), same(detector));
      expect(detector.config.dbThreshold, isNot(thresholdBefore));
    });
  });

  group('HomeShell', () {
    testWidgets('boots, browses the catalog and switches tradition', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(overrides: overrides());
      addTearDown(container.dispose);

      await tester.pumpWidget(
        UncontrolledProviderScope(
          container: container,
          child: const KordaApp(),
        ),
      );
      await tester.pump(const Duration(milliseconds: 60));

      // The app title appears in the shell bar.
      expect(find.text('Korda'), findsWidgets);
      // All three destinations exist in the IndexedStack; the non-selected ones
      // are offstage.
      expect(find.byType(IndexedStack), findsOneWidget);
      expect(
        find.byType(CatalogAndBuilderScreen, skipOffstage: false),
        findsOneWidget,
      );

      // Walk to the catalog destination.
      await tester.tap(find.byIcon(Icons.grid_view_outlined));
      await tester.pump(const Duration(milliseconds: 400));

      // Spanish is the default language, and the default tradition is Hindu /
      // Buddhist, so the two malas are listed.
      expect(find.text('Japa Mala 108 · Gayatri Mantra'), findsOneWidget);
      expect(
        find.text('Japa Mala 108 · Om Mani Padme Hum y Medicina'),
        findsOneWidget,
      );
      // The Rosary panel is Christian-only.
      expect(find.text('Santo Rosario'), findsNothing);

      // Switch the whole app to the Christian tradition.
      final christian = AppStrings(
        container.read(settingsProvider).languageCode,
      ).vocabularyFor(TraditionType.christian).traditionName;
      expect(christian, isNotEmpty);
      await tester.tap(find.text(christian).first);
      await tester.pump(const Duration(milliseconds: 400));

      expect(
        container.read(settingsProvider).tradition,
        TraditionType.christian,
      );
      expect(find.text('Santo Rosario'), findsOneWidget);
      // The theme morphed with it.
      expect(
        container.read(chameleonProfileProvider).tradition,
        TraditionType.christian,
      );

      await _unmount(tester);
    });

    testWidgets('all three destinations build', (tester) async {
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      await tester.pumpWidget(
        ProviderScope(overrides: overrides(), child: const KordaApp()),
      );
      await tester.pump(const Duration(milliseconds: 60));

      expect(find.byType(IndexedStack), findsOneWidget);
      expect(find.byType(SessionScreen, skipOffstage: false), findsOneWidget);
      expect(
        find.byType(GoalsAndSettingsScreen, skipOffstage: false),
        findsOneWidget,
      );
      expect(
        find.byType(CatalogAndBuilderScreen, skipOffstage: false),
        findsOneWidget,
      );

      await _unmount(tester);
    });
  });

  group('production wiring', () {
    // Replicates `main()`'s boot order against a real database file: FFI factory
    // registration → schema + seeding → the very same ProviderScope the app
    // builds → the provider graph reading from SQLite.
    //
    // A plain `test`, not `testWidgets`: sqflite_common_ffi talks to a real
    // database over an isolate, and `FakeAsync` would never let those futures
    // complete. Widget rendering is covered by the groups above.
    test('boots the provider graph on the real sqflite repository', () async {
      final dir = Directory.systemTemp.createTempSync('korda_boot_test');
      addTearDown(() {
        if (dir.existsSync()) dir.deleteSync(recursive: true);
      });

      SqliteStorageRepository.registerFfiFactory();
      final sqlite = SqliteStorageRepository(
        databasePath: p.join(dir.path, 'korda.db'),
      );
      await sqlite.initialize();

      final container = ProviderContainer(
        overrides: <Override>[
          storageRepositoryProvider.overrideWithValue(sqlite),
        ],
      );

      // The catalog is seeded by initialize() and served through the graph.
      final instruments = await container.read(catalogProvider.future);
      expect(instruments, hasLength(kSeedInstrumentIds.length));
      final prayers = await container.read(prayerCatalogProvider.future);
      expect(prayers['gayatri_mantra'], isNotNull);
      expect(prayers, hasLength(buildDefaultPrayerContents().length));

      // Theme, locale and vocabulary all resolve off the same settings state.
      expect(
        container.read(themeProvider).extension<ChameleonProfile>(),
        isNotNull,
      );
      expect(container.read(localeProvider).languageCode, 'es');
      expect(container.read(vocabularyProvider).instrumentName, isNotEmpty);
      expect(container.read(stringsProvider).appTitle, 'Korda');

      // Starting and finishing a session writes through to SQLite.
      final mala = instruments.firstWhere((t) => t.id == 'mala_gayatri_108');
      final notifier = container.read(sessionProvider.notifier);
      await notifier.start(template: mala);
      expect((await sqlite.loadActiveSession())!.instrumentId, mala.id);

      await notifier.end();
      expect(await sqlite.loadActiveSession(), isNull);
      container.dispose();
      await sqlite.dispose();

      // A fresh database must be creatable again at the same path.
      final reopened = SqliteStorageRepository(
        databasePath: p.join(dir.path, 'korda.db'),
      );
      await reopened.initialize();
      expect(
        await reopened.loadInstruments(),
        hasLength(kSeedInstrumentIds.length),
      );
      await reopened.dispose();
    });
  });

  group('SessionScreen', () {
    testWidgets('advancing a bead updates the cursor and persists it', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(overrides: overrides());
      addTearDown(container.dispose);

      final mala = findSeedInstrument('mala_gayatri_108')!;
      await container.read(sessionProvider.notifier).start(template: mala);
      expect(container.read(sessionProvider)!.state.currentNodeIndex, 0);

      await tester.pumpWidget(_host(container, const SessionScreen()));
      await tester.pump(const Duration(milliseconds: 60));

      final strings = AppStrings(container.read(settingsProvider).languageCode);

      // The bead counter starts on the Guru seat: bead 0 of 108.
      expect(find.text(strings.beadOfLabel(0, 108)), findsOneWidget);

      // Tap Advance three times.
      for (var i = 0; i < 3; i++) {
        await tester.tap(find.widgetWithText(FilledButton, strings.advance));
        await tester.pump(const Duration(milliseconds: 320));
      }

      final snapshot = container.read(sessionProvider)!;
      expect(snapshot.state.currentNodeIndex, 3);
      expect(snapshot.state.totalBeadsInSession, 3);
      expect(find.text(strings.beadOfLabel(3, 108)), findsOneWidget);

      // Every transition was written through the repository: Resume is exact.
      final persisted = await repository.loadActiveSession();
      expect(persisted, isNotNull);
      expect(persisted!.currentNodeIndex, 3);
      expect(persisted.totalBeadsInSession, 3);

      await _unmount(tester);
    });

    testWidgets('step back undoes an advance and updates the stored cursor', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(1400, 1000);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(overrides: overrides());
      addTearDown(container.dispose);

      final mala = findSeedInstrument('mala_gayatri_108')!;
      final notifier = container.read(sessionProvider.notifier);
      await notifier.start(template: mala);
      await notifier.advance();
      await notifier.advance();
      expect(container.read(sessionProvider)!.state.currentNodeIndex, 2);

      await tester.pumpWidget(_host(container, const SessionScreen()));
      await tester.pump(const Duration(milliseconds: 60));

      final strings = AppStrings(container.read(settingsProvider).languageCode);
      await tester.tap(find.byTooltip(strings.stepBack));
      await tester.pump(const Duration(milliseconds: 320));

      expect(container.read(sessionProvider)!.state.currentNodeIndex, 1);
      expect((await repository.loadActiveSession())!.currentNodeIndex, 1);

      await _unmount(tester);
    });
  });

  group('GoalsAndSettingsScreen', () {
    testWidgets(
      'renders the settings section and honours the language switch',
      (tester) async {
        tester.view.physicalSize = const Size(1200, 1400);
        tester.view.devicePixelRatio = 1.0;
        addTearDown(tester.view.reset);

        final container = ProviderContainer(overrides: overrides());
        addTearDown(container.dispose);

        await tester.pumpWidget(
          _host(container, const Scaffold(body: GoalsAndSettingsScreen())),
        );
        await tester.pump(const Duration(milliseconds: 60));

        // Spanish is the default authoring language.
        expect(find.text(const AppStrings('es').settingsTitle), findsOneWidget);
        expect(find.text(const AppStrings('es').language), findsOneWidget);

        await container.read(settingsProvider.notifier).setLanguage('en');
        await tester.pump(const Duration(milliseconds: 60));

        expect(find.text(const AppStrings('en').settingsTitle), findsOneWidget);
        // The choice is persisted so it survives a restart.
        expect(repository.settings['language'], 'en');

        await _unmount(tester);
      },
    );

    testWidgets('language choices stay on one line at phone width', (
      tester,
    ) async {
      tester.view.physicalSize = const Size(390, 844);
      tester.view.devicePixelRatio = 1.0;
      addTearDown(tester.view.reset);

      final container = ProviderContainer(overrides: overrides());
      addTearDown(container.dispose);

      await tester.pumpWidget(
        _host(container, const Scaffold(body: GoalsAndSettingsScreen())),
      );
      await tester.pump(const Duration(milliseconds: 60));
      await tester.scrollUntilVisible(
        find.text(AppStrings.languageLabel('de')),
        300,
      );
      await tester.pump(const Duration(milliseconds: 60));

      // Regression pin for the v1.0.1 device-session observation: the
      // selector used to be a SegmentedButton squeezed into a ListTile
      // trailing slot, which wrapped the 'Idioma' title letter by
      // letter and broke labels mid-word ('Españ-ol', 'Deuts-ch').
      // Every language name must render as a single line, and the
      // section title must keep a real text width.
      for (final code in AppStrings.supportedLanguages) {
        final label = AppStrings.languageLabel(code);
        final size = tester.getSize(find.text(label));
        expect(
          size.height,
          lessThan(30),
          reason: '$label wrapped onto more than one line',
        );
      }
      final titleSize = tester.getSize(
        find.text(const AppStrings('es').language),
      );
      expect(titleSize.width, greaterThan(60));

      // And the chips still switch the language.
      await tester.tap(find.text(AppStrings.languageLabel('de')));
      await tester.pump(const Duration(milliseconds: 60));
      expect(container.read(settingsProvider).languageCode, 'de');

      await _unmount(tester);
    });

    // A plain `test`, not `testWidgets`: goal crediting is fire-and-forget off
    // the bead transition, and FakeAsync would never let those real futures run.
    test('crediting a goal advances its accumulator and persists it', () async {
      final counting = CountingStorageRepository();
      await counting.initialize();
      await counting.seedCatalog();
      final container = ProviderContainer(
        overrides: <Override>[
          storageRepositoryProvider.overrideWithValue(counting),
        ],
      );
      addTearDown(container.dispose);

      final mala = findSeedInstrument('mala_gayatri_108')!;
      await container
          .read(sessionProvider.notifier)
          .start(template: mala, goalId: 'goal_test');

      await container
          .read(goalsProvider.notifier)
          .save(
            PracticeGoal(
              id: 'goal_test',
              title: const LocalizedText({
                'es': 'Sadhana de prueba',
                'en': 'Test sadhana',
              }),
              tradition: TraditionType.hinduBuddhist,
              instrumentId: mala.id,
              targetTotalBeads: 108000,
              createdAt: DateTime(2026, 3),
            ),
          );

      final notifier = container.read(sessionProvider.notifier);
      expect(container.read(sessionProvider)!.state.activeGoalId, 'goal_test');
      expect(counting.goals['goal_test'], isNotNull);

      final first = await notifier.advance();
      expect(first, isNotNull);
      expect(first!.didAdvance, isTrue);
      expect(first.state.activeGoalId, 'goal_test');
      for (var i = 1; i < 4; i++) {
        await notifier.advance();
      }
      // The goal id must survive every engine transition.
      expect(container.read(sessionProvider)!.state.activeGoalId, 'goal_test');

      // Crediting is queued behind the transitions; drain the queue.
      await notifier.pendingCredits;

      expect(
        counting.loadGoalCalls,
        greaterThan(0),
        reason: 'the credit path never looked up the goal',
      );
      final goal = counting.goals['goal_test'];
      expect(goal, isNotNull);
      // Not 1, not 3: every rapid tap must be credited exactly once.
      expect(goal!.accumulatedBeads, 4);
      expect(goal.instrumentId, mala.id);
      expect(goal.targetTotalBeads, 108000);
      expect(counting.saveGoalCalls, greaterThanOrEqualTo(4));
    });
  });
}
