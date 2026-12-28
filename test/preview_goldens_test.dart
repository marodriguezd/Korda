/// Golden pins for the widget-preview catalogue.
///
/// These tests render the exact widgets the `@Preview` catalogue in
/// `lib/previews/korda_previews.dart` shows — seeded through the same
/// harness (`lib/previews/preview_harness.dart`) — and pin them as PNGs
/// under `test/goldens/`. Coverage matches the catalogue: the app shell,
/// every screen, and every state that changes what a screen renders. A
/// visual change to a main screen, intended or not, has to walk past this
/// file: regenerate deliberately with
/// `flutter test --update-goldens test/preview_goldens_test.dart` and
/// review the diff like code.
///
/// The point of the pair (previews + goldens) is the fleet standard of
/// 21 Dec 2026: interface prototypes are real renders of the code.
library;

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:flutter_test/flutter_test.dart';
import 'package:korda/app.dart';
import 'package:korda/domain/models/tradition_profile.dart';
import 'package:korda/presentation/screens/catalog_and_builder_screen.dart';
import 'package:korda/presentation/screens/goals_and_settings_screen.dart';
import 'package:korda/presentation/screens/session_screen.dart';
import 'package:korda/previews/korda_previews.dart';
import 'package:korda/previews/preview_harness.dart';
import 'package:material_ui/material_ui.dart';

void main() {
  /// Seeds a container and pumps [app] over it at the catalogue's size,
  /// then captures [golden] from the pumped tree.
  Future<void> captureGolden(
    WidgetTester tester, {
    required Widget Function(ProviderContainer container) app,
    required String golden,
    bool sessionActive = false,
    bool sessionCompleted = false,
    TraditionType? tradition,
    String instrumentId = previewInstrumentId,
  }) async {
    tester.view.physicalSize = phonePreviewSize;
    tester.view.devicePixelRatio = 1.0;
    addTearDown(tester.view.reset);

    final container = await seedPreviewContainer(
      sessionActive: sessionActive,
      sessionCompleted: sessionCompleted,
      tradition: tradition,
      instrumentId: instrumentId,
    );
    addTearDown(container.dispose);

    // Two-phase capture, shaped by two measured behaviours:
    //
    // 1. Hydration needs live tickers. Under Riverpod 3, provider
    //    notifications never reach the widget tree while its tickers are
    //    frozen, so a tree pumped with its tickers already frozen never
    //    rebuilds: the session screen stays on its empty state and the
    //    catalog on its spinner even though the container holds the
    //    seeded data (measured on PR #44: state at bead 6 in the
    //    container, empty state on screen; a minimal watcher repro
    //    froze the same way and unfroze the moment tickers ran).
    //    The tree is therefore pumped with tickers ON and flushed with
    //    zero-duration pumps: notifications and the screens' async
    //    restores land, but no animation advances.
    // 2. The capture itself is frozen. The session screen runs continuous
    //    animations (the current bead's pulse, the bead physics) whose
    //    phase at capture time would otherwise depend on sub-frame
    //    bootstrap timing and differ between machines — the first CI run
    //    of this suite diffed 12% on exactly those two goldens while the
    //    five static ones matched. Re-wrapping the same tree with
    //    TickerMode off (same root type, so no remount and no state
    //    loss) freezes every animation at its initial phase for the
    //    capture. The previews in the Widget Previewer keep their
    //    motion; goldens pin layout and paint, not animation phase.
    //
    // The seed date is pinned for the same reason (see previewSeedDate):
    // the Rosary seed rotates its mysteries by weekday, so an unpinned
    // seed would make the pins depend on the weekday they run.
    await tester.pumpWidget(TickerMode(enabled: true, child: app(container)));
    // Fixed pumps, never pumpAndSettle: the golden must capture a named
    // moment, not "whenever things quiet down". Zero duration, so the
    // flush cannot advance any animation phase.
    for (var i = 0; i < 5; i++) {
      await tester.pump(Duration.zero);
    }
    await tester.pumpWidget(TickerMode(enabled: false, child: app(container)));
    await expectLater(
      find.byType(MaterialApp),
      matchesGoldenFile('goldens/$golden'),
    );
  }

  Widget Function(ProviderContainer) screenApp(Widget screen) =>
      (container) => KordaPreviewApp(container: container, screen: screen);

  testWidgets('golden: app shell', (tester) async {
    await captureGolden(
      tester,
      app: (container) => UncontrolledProviderScope(
        container: container,
        child: const KordaApp(),
      ),
      golden: 'app_shell.png',
    );
  });

  // The two active-session goldens seed the Catholic rosary, not the
  // Gayatri mala the previewer shows: the Gayatri's Devanagari prayer
  // block rasterises differently between the local and CI Flutter
  // engines (a fixed 12.20% / 10.91% pixel diff on exactly these two
  // renders, identical across runs, while every Latin-script render
  // matches), which would make the pins churn with the toolchain
  // instead of with the design. The rosary exercises the same screen,
  // the same prayer block and the same bead canvas in Latin script.
  testWidgets('golden: session in progress', (tester) async {
    await captureGolden(
      tester,
      app: screenApp(const SessionScreen()),
      sessionActive: true,
      tradition: TraditionType.christian,
      instrumentId: 'rosary_catholic',
      golden: 'session_in_progress.png',
    );
  });

  testWidgets('golden: session at rest', (tester) async {
    await captureGolden(
      tester,
      app: screenApp(const SessionScreen()),
      golden: 'session_at_rest.png',
    );
  });

  testWidgets('golden: session completed', (tester) async {
    await captureGolden(
      tester,
      app: screenApp(const SessionScreen()),
      sessionCompleted: true,
      tradition: TraditionType.christian,
      instrumentId: 'rosary_catholic',
      golden: 'session_completed.png',
    );
  });

  testWidgets('golden: catalog & builder', (tester) async {
    await captureGolden(
      tester,
      app: screenApp(const CatalogAndBuilderScreen()),
      golden: 'catalog_and_builder.png',
    );
  });

  testWidgets('golden: catalog & builder, Christian tradition', (tester) async {
    await captureGolden(
      tester,
      app: screenApp(const CatalogAndBuilderScreen()),
      tradition: TraditionType.christian,
      golden: 'catalog_christian.png',
    );
  });

  testWidgets('golden: goals & settings', (tester) async {
    await captureGolden(
      tester,
      app: screenApp(const GoalsAndSettingsScreen()),
      golden: 'goals_and_settings.png',
    );
  });
}
