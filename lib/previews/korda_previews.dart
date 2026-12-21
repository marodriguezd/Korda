/// Korda's widget-preview catalogue: every screen of the app as a real
/// render.
///
/// Fleet standard (21 Dec 2026): interface prototypes are renders of the
/// actual code, never generated images, and the catalogue's coverage goal
/// is 100% of the app's screens — Miguel can browse every screen of every
/// app without compiling it. Korda has exactly three screens; this file
/// catalogues all three, in the states that change what they render, plus
/// the full app shell exactly as it launches:
///
/// - the app shell (`KordaApp` with its bottom navigation),
/// - the session screen at rest, in progress and completed,
/// - the catalog & builder under the default tradition and under the
///   Christian tradition (which adds the Rosary mystery panel),
/// - goals & settings.
///
/// Open the catalogue with `flutter widget-preview start`: what you see is
/// the shipped screen, with the shipped Chameleon theme and the shipped
/// seed catalog, over the hermetic in-memory repository (see
/// `preview_harness.dart`). The golden tests in
/// `test/preview_goldens_test.dart` pin these same renders.
///
/// Korda keeps its own identity: every preview renders with the Chameleon
/// theme, not the fleet's Verdigrís. The two confirmation dialogs the app
/// shows (delete instrument, clear data) are dialogs, not screens, and are
/// deliberately not catalogued.
library;

import 'package:flutter/widget_previews.dart';
import 'package:flutter/widgets.dart';
import 'package:korda/domain/models/tradition_profile.dart';
import 'package:korda/presentation/screens/catalog_and_builder_screen.dart';
import 'package:korda/presentation/screens/goals_and_settings_screen.dart';
import 'package:korda/presentation/screens/session_screen.dart';
import 'package:korda/previews/preview_harness.dart';

/// Phone size the catalogue is composed at: the A059's logical size
/// (1080 × 2392 at a 2.625 pixel ratio), and the size the goldens pin.
/// Public because `@Preview` arguments may only reference literals and
/// public symbols.
const Size phonePreviewSize = Size(412, 915);

@Preview(name: 'App shell', group: 'Screens', size: phonePreviewSize)
Widget appShellPreview() => const KordaFullAppHarness();

@Preview(
  name: 'Session · Gayatri in progress',
  group: 'Screens',
  size: phonePreviewSize,
)
Widget sessionInProgressPreview() =>
    const KordaPreviewHarness(screen: SessionScreen(), sessionActive: true);

@Preview(name: 'Session · at rest', group: 'Screens', size: phonePreviewSize)
Widget sessionAtRestPreview() =>
    const KordaPreviewHarness(screen: SessionScreen());

@Preview(name: 'Session · completed', group: 'Screens', size: phonePreviewSize)
Widget sessionCompletedPreview() =>
    const KordaPreviewHarness(screen: SessionScreen(), sessionCompleted: true);

@Preview(name: 'Catalog & builder', group: 'Screens', size: phonePreviewSize)
Widget catalogPreview() =>
    const KordaPreviewHarness(screen: CatalogAndBuilderScreen());

@Preview(
  name: 'Catalog & builder · Christian tradition',
  group: 'Screens',
  size: phonePreviewSize,
)
Widget catalogChristianPreview() => const KordaPreviewHarness(
  screen: CatalogAndBuilderScreen(),
  tradition: TraditionType.christian,
);

@Preview(name: 'Goals & settings', group: 'Screens', size: phonePreviewSize)
Widget goalsAndSettingsPreview() =>
    const KordaPreviewHarness(screen: GoalsAndSettingsScreen());
