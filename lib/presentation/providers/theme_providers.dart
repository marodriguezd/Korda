// Theme, locale and vocabulary providers of the Korda Riverpod graph.
//
// Re-exported by `app_providers.dart`.

import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:korda/canvas/foreground_bead_painter.dart';
import 'package:korda/domain/models/tradition_profile.dart';
import 'package:korda/presentation/providers/settings_providers.dart';
import 'package:korda/theme/chameleon_theme.dart';
import 'package:korda/theme/localization_strings.dart';
import 'package:material_ui/material_ui.dart';

// -----------------------------------------------------------------------------
// Theme, locale and vocabulary
// -----------------------------------------------------------------------------

/// The active Chameleon palette for the selected tradition + brightness.
final chameleonProfileProvider = Provider<ChameleonProfile>((ref) {
  final settings = ref.watch(settingsProvider);
  return chameleonProfileFor(
    settings.tradition,
    settings.darkMode ? Brightness.dark : Brightness.light,
  );
});

/// The fully generated Material 3 theme.
final themeProvider = Provider<ThemeData>((ref) {
  final settings = ref.watch(settingsProvider);
  return buildKordaTheme(
    tradition: settings.tradition,
    languageCode: settings.languageCode,
    brightness: settings.darkMode ? Brightness.dark : Brightness.light,
  );
});

final localeProvider = Provider<Locale>((ref) {
  return kordaLocaleFor(ref.watch(settingsProvider).languageCode);
});

/// All fixed UI copy in the active language.
final stringsProvider = Provider<AppStrings>((ref) {
  return AppStrings(ref.watch(settingsProvider).languageCode);
});

/// Tradition-specific vocabulary (Japa Mala / Rosario / Tasbih / Cuerda…).
final vocabularyProvider = Provider<TraditionVocabulary>((ref) {
  final settings = ref.watch(settingsProvider);
  return AppStrings(settings.languageCode).vocabularyFor(settings.tradition);
});

/// The render palette for the bead canvas, tinted by the active tradition.
final beadPaletteProvider = Provider.family<BeadPalette, BeadMaterial>((
  ref,
  material,
) {
  final profile = ref.watch(chameleonProfileProvider);
  final base = BeadPalette.forMaterial(material, isDark: profile.isDark);
  return base.copyWith(
    cord: profile.cordColor,
    divider: profile.divider,
    gold: profile.gold,
    glow: profile.glow,
    background: profile.background,
  );
});
