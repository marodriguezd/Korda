/// The shared engine behind Korda's widget previews and golden tests.
///
/// A preview is only worth anything if it renders the *real* app: the real
/// screens, the real Chameleon theme and locale providers, and the real seed
/// catalog. This harness provides exactly that, backed by the hermetic
/// [InMemoryStorageRepository] instead of SQLite, so a preview (or a golden)
/// needs no device, no database file and no setup beyond pumping it.
///
/// The `@Preview` catalogue lives in `korda_previews.dart`; the golden tests
/// in `test/preview_goldens_test.dart` seed and pump through these same two
/// entry points, so a golden can never drift from the preview it pins.
library;

import 'package:flutter/material.dart';
import 'package:flutter_localizations/flutter_localizations.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:korda/app.dart';
import 'package:korda/data/in_memory_storage_repository.dart';
import 'package:korda/data/seeds/default_catalog_seeds.dart';
import 'package:korda/domain/models/tradition_profile.dart';
import 'package:korda/presentation/providers/app_providers.dart';

/// The instrument the active-session preview and golden practise with: the
/// Gayatri mala, the same seed the smoke tests use.
const String previewInstrumentId = 'mala_gayatri_108';

/// How far into the mala the active-session render sits: bead 7 of 108,
/// far enough in for the minimap, the counter and the prayer text to all
/// be doing something.
const int previewBeadAdvances = 6;

/// The fixed date the preview seed catalog is built for.
///
/// The shipped Rosary seed rotates its mystery set by weekday
/// (`buildDefaultRosary()` defaults to today), so an unpinned seed makes
/// every render that shows the Rosary — the catalog, its mystery panel,
/// the rosary session — depend on the weekday the render runs. The
/// golden pins generated on Monday 21 Dec 2026 (joyful mysteries) failed
/// CI on Wednesday (glorious) with ~4-5 % diffs on exactly those
/// renders. [seedPreviewContainer] therefore overwrites the Rosary with
/// the build for this fixed Wednesday (glorious mysteries), and the
/// pins are weekday-independent from then on. The production seed keeps
/// rotating; only the preview/golden seed is pinned. The same date also
/// pins the UI clock (`currentDateProvider`): the catalog screen swaps
/// the Rosary to today's set at render time and its panel highlights
/// it — a second, render-time leak of the weekday that the seed pin
/// alone did not close (the Christian catalog golden failed on a
/// Thursday with the selector's highlight moved, 2.99 %).
final DateTime previewSeedDate = DateTime(2026, 12, 23);

/// Builds a provider container over a seeded in-memory repository.
///
/// With [sessionActive], a session is started on [instrumentId] and
/// advanced [previewBeadAdvances] beads before the container is handed
/// over, so the session screen renders mid-practice instead of at its
/// start state. With [sessionCompleted], the session is advanced all the
/// way to completion instead, so the completion banner renders. With
/// [tradition], the app's tradition is switched away from the
/// hindu-buddhist default — the catalog renders materially differently
/// per tradition (the Christian catalog carries the Rosary mystery
/// panel, for instance).
///
/// The caller owns the returned container and must dispose it.
Future<ProviderContainer> seedPreviewContainer({
  bool sessionActive = false,
  bool sessionCompleted = false,
  TraditionType? tradition,
  String instrumentId = previewInstrumentId,
}) async {
  final repository = InMemoryStorageRepository();
  await repository.initialize();
  await repository.seedCatalog();
  // Pin the one date-dependent seed (see [previewSeedDate]).
  await repository.saveInstrument(buildDefaultRosary(previewSeedDate));
  final container = ProviderContainer(
    overrides: <Override>[
      storageRepositoryProvider.overrideWithValue(repository),
      // Pin "today" as well: the catalog screen reads the clock through
      // this provider, and its Rosary panel highlights today's set.
      currentDateProvider.overrideWithValue(previewSeedDate),
    ],
  );
  if (tradition != null) {
    await container.read(settingsProvider.notifier).setTradition(tradition);
  }
  if (sessionActive || sessionCompleted) {
    // Build the session state with the pure sequence engine and persist
    // it, exactly as if the practitioner had closed the app mid-session:
    // the session screen's own restore() then hydrates it when pumped.
    // Going through the notifier's advance() instead would fire the
    // sensory layer (procedural audio has no platform plugin in the
    // preview/golden environment) for a state the engine computes alone.
    // Read the template back from the repository (not the seed cache),
    // so a session on the Rosary runs on the date-pinned build above.
    final templates = await repository.loadInstruments();
    final mala = templates.firstWhere((t) => t.id == instrumentId);
    final engine = container.read(sequenceEngineProvider);
    var state = engine.startSession(mala);
    // The Gayatri mala completes at 108 advances; the cap only guards
    // against an engine change silently turning this into an endless seed.
    final steps = sessionCompleted ? 1000 : previewBeadAdvances;
    for (var i = 0; i < steps; i++) {
      if (state.isCompleted) break;
      state = engine.advanceDetailed(mala, state, now: DateTime.now()).state;
    }
    await repository.saveSessionState(state);
  }
  return container;
}

/// The preview shell: the seeded [container]'s scope plus a [MaterialApp]
/// configured exactly like `KordaApp` (same theme, locale and framework
/// localization delegates, read from the same providers), with [screen] in
/// place of the navigation shell so each screen previews on its own.
class KordaPreviewApp extends StatelessWidget {
  const KordaPreviewApp({
    super.key,
    required this.container,
    required this.screen,
  });

  final ProviderContainer container;
  final Widget screen;

  @override
  Widget build(BuildContext context) {
    return UncontrolledProviderScope(
      container: container,
      child: Consumer(
        builder: (context, ref, _) {
          final theme = ref.watch(themeProvider);
          final locale = ref.watch(localeProvider);
          final strings = ref.watch(stringsProvider);
          return MaterialApp(
            title: strings.appTitle,
            debugShowCheckedModeBanner: false,
            theme: theme,
            locale: locale,
            supportedLocales: const <Locale>[
              Locale('es', 'ES'),
              Locale('en', 'US'),
              Locale('de', 'DE'),
              Locale('fr', 'FR'),
              Locale('it', 'IT'),
              Locale('zh', 'CN'),
            ],
            localizationsDelegates: GlobalMaterialLocalizations.delegates,
            home: Scaffold(body: screen),
          );
        },
      ),
    );
  }
}

/// Stateful wrapper the `@Preview` functions return: it seeds a container
/// (see [seedPreviewContainer]) and then renders [KordaPreviewApp]. While
/// the seed is still landing it shows the anchor tradition's background
/// colour, so the previewer never flashes a foreign-looking placeholder.
class KordaPreviewHarness extends StatefulWidget {
  const KordaPreviewHarness({
    super.key,
    required this.screen,
    this.sessionActive = false,
    this.sessionCompleted = false,
    this.tradition,
  });

  final Widget screen;
  final bool sessionActive;
  final bool sessionCompleted;
  final TraditionType? tradition;

  @override
  State<KordaPreviewHarness> createState() => _KordaPreviewHarnessState();
}

class _KordaPreviewHarnessState extends State<KordaPreviewHarness> {
  ProviderContainer? _container;

  @override
  void initState() {
    super.initState();
    seedPreviewContainer(
      sessionActive: widget.sessionActive,
      sessionCompleted: widget.sessionCompleted,
      tradition: widget.tradition,
    ).then((container) {
      if (!mounted) {
        container.dispose();
        return;
      }
      setState(() => _container = container);
    });
  }

  @override
  void dispose() {
    _container?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final container = _container;
    if (container == null) {
      // The hindu-buddhist dark anchor background from the Chameleon theme:
      // the surface a seeded preview is about to paint over.
      return const ColoredBox(color: Color(0xFF17100B));
    }
    return KordaPreviewApp(container: container, screen: widget.screen);
  }
}

/// The full-app preview: the real [KordaApp] — shell, bottom navigation
/// and all — over a seeded container, for the catalogue entry that shows
/// the app exactly as it launches.
class KordaFullAppHarness extends StatefulWidget {
  const KordaFullAppHarness({super.key});

  @override
  State<KordaFullAppHarness> createState() => _KordaFullAppHarnessState();
}

class _KordaFullAppHarnessState extends State<KordaFullAppHarness> {
  ProviderContainer? _container;

  @override
  void initState() {
    super.initState();
    seedPreviewContainer().then((container) {
      if (!mounted) {
        container.dispose();
        return;
      }
      setState(() => _container = container);
    });
  }

  @override
  void dispose() {
    _container?.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final container = _container;
    if (container == null) {
      return const ColoredBox(color: Color(0xFF17100B));
    }
    return UncontrolledProviderScope(
      container: container,
      child: const KordaApp(),
    );
  }
}
