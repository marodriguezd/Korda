/// The Korda **Chameleon Theme**: one app that morphs its entire aesthetic when
/// the active [TraditionType] changes.
///
/// Nothing here loads an image, a font file or a network resource — every
/// colour is a literal, so `Korda` stays 100% offline and asset-free.
library;

import 'package:korda/domain/models/tradition_profile.dart';
import 'package:material_ui/material_ui.dart';

/// The full visual identity of one tradition in one brightness.
///
/// Registered as a [ThemeExtension] on the [ThemeData] produced by
/// [buildKordaTheme], and reachable from any widget through the
/// [ChameleonThemeX] extension (`context.chameleon`).
class ChameleonProfile extends ThemeExtension<ChameleonProfile> {
  const ChameleonProfile({
    required this.tradition,
    required this.isDark,
    required this.primary,
    required this.secondary,
    required this.accent,
    required this.gold,
    required this.background,
    required this.surface,
    required this.surfaceVariant,
    required this.onSurface,
    required this.onSurfaceMuted,
    required this.divider,
    required this.cordColor,
    required this.beadBase,
    required this.beadHighlight,
    required this.beadShadow,
    required this.glow,
    required this.backgroundGradient,
  });

  /// Which tradition this palette belongs to.
  final TraditionType tradition;

  final bool isDark;

  /// Saffron / Marian blue / emerald / slate — the dominant hue.
  final Color primary;

  /// Deep sandalwood / liturgical burgundy / obsidian / carbon.
  final Color secondary;

  /// Terracotta / parchment / turquoise-gold / raw stone.
  final Color accent;

  /// Antique gold / olive / gold / high-contrast grey.
  final Color gold;

  /// Page background, outside every card.
  final Color background;

  /// Card and sheet surface.
  final Color surface;

  /// Recessed surface (inputs, unselected chips, minimap wells).
  final Color surfaceVariant;

  /// Primary reading colour.
  final Color onSurface;

  /// Secondary / caption colour: transliteration, counters, hints.
  final Color onSurfaceMuted;

  /// Hairlines between sections.
  final Color divider;

  /// Colour of the physical cord the beads are strung on.
  final Color cordColor;

  /// Base body colour of a bead.
  final Color beadBase;

  /// Highlight face of a bead.
  final Color beadHighlight;

  /// Occlusion / ambient shadow around a bead.
  final Color beadShadow;

  /// Emissive accent: pulsing current bead, mystery halo, progress glow.
  final Color glow;

  /// Low-frequency page gradient, painted behind the bead track.
  final List<Color> backgroundGradient;

  bool get isHindu => tradition == TraditionType.hinduBuddhist;
  bool get isChristian => tradition == TraditionType.christian;
  bool get isIslamic => tradition == TraditionType.islamic;
  bool get isStoic => tradition == TraditionType.secularStoic;
  bool get isJewish => tradition == TraditionType.jewish;

  /// Colour of the "current bead" reticle / progress arc.
  Color get tracingAccent => isDark ? glow : primary;

  /// Specular colours sampled by the procedural bead painter, dark to bright.
  List<Color> get beadSheen => <Color>[
    beadShadow,
    beadBase,
    beadHighlight,
    glow,
  ];

  @override
  ChameleonProfile copyWith({
    TraditionType? tradition,
    bool? isDark,
    Color? primary,
    Color? secondary,
    Color? accent,
    Color? gold,
    Color? background,
    Color? surface,
    Color? surfaceVariant,
    Color? onSurface,
    Color? onSurfaceMuted,
    Color? divider,
    Color? cordColor,
    Color? beadBase,
    Color? beadHighlight,
    Color? beadShadow,
    Color? glow,
    List<Color>? backgroundGradient,
  }) {
    return ChameleonProfile(
      tradition: tradition ?? this.tradition,
      isDark: isDark ?? this.isDark,
      primary: primary ?? this.primary,
      secondary: secondary ?? this.secondary,
      accent: accent ?? this.accent,
      gold: gold ?? this.gold,
      background: background ?? this.background,
      surface: surface ?? this.surface,
      surfaceVariant: surfaceVariant ?? this.surfaceVariant,
      onSurface: onSurface ?? this.onSurface,
      onSurfaceMuted: onSurfaceMuted ?? this.onSurfaceMuted,
      divider: divider ?? this.divider,
      cordColor: cordColor ?? this.cordColor,
      beadBase: beadBase ?? this.beadBase,
      beadHighlight: beadHighlight ?? this.beadHighlight,
      beadShadow: beadShadow ?? this.beadShadow,
      glow: glow ?? this.glow,
      backgroundGradient: backgroundGradient ?? this.backgroundGradient,
    );
  }

  @override
  ChameleonProfile lerp(ThemeExtension<ChameleonProfile>? other, double t) {
    if (other is! ChameleonProfile) return this;
    if (t <= 0) return this;
    if (t >= 1) return other;
    return ChameleonProfile(
      // Categorical values snap at the midpoint; nothing can interpolate a
      // tradition or a brightness.
      tradition: t < 0.5 ? tradition : other.tradition,
      isDark: t < 0.5 ? isDark : other.isDark,
      primary: _mix(primary, other.primary, t),
      secondary: _mix(secondary, other.secondary, t),
      accent: _mix(accent, other.accent, t),
      gold: _mix(gold, other.gold, t),
      background: _mix(background, other.background, t),
      surface: _mix(surface, other.surface, t),
      surfaceVariant: _mix(surfaceVariant, other.surfaceVariant, t),
      onSurface: _mix(onSurface, other.onSurface, t),
      onSurfaceMuted: _mix(onSurfaceMuted, other.onSurfaceMuted, t),
      divider: _mix(divider, other.divider, t),
      cordColor: _mix(cordColor, other.cordColor, t),
      beadBase: _mix(beadBase, other.beadBase, t),
      beadHighlight: _mix(beadHighlight, other.beadHighlight, t),
      beadShadow: _mix(beadShadow, other.beadShadow, t),
      glow: _mix(glow, other.glow, t),
      backgroundGradient: _mixList(
        backgroundGradient,
        other.backgroundGradient,
        t,
      ),
    );
  }

  static Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t) ?? a;

  static List<Color> _mixList(List<Color> a, List<Color> b, double t) {
    if (a.isEmpty) return b;
    if (b.isEmpty) return a;
    final length = a.length < b.length ? a.length : b.length;
    return List<Color>.generate(
      length,
      (i) => _mix(a[i], b[i], t),
      growable: false,
    );
  }

  @override
  bool operator ==(Object other) {
    if (identical(this, other)) return true;
    return other is ChameleonProfile &&
        other.tradition == tradition &&
        other.isDark == isDark &&
        other.primary == primary &&
        other.secondary == secondary &&
        other.accent == accent &&
        other.gold == gold &&
        other.background == background &&
        other.surface == surface &&
        other.surfaceVariant == surfaceVariant &&
        other.onSurface == onSurface &&
        other.onSurfaceMuted == onSurfaceMuted &&
        other.divider == divider &&
        other.cordColor == cordColor &&
        other.beadBase == beadBase &&
        other.beadHighlight == beadHighlight &&
        other.beadShadow == beadShadow &&
        other.glow == glow &&
        _sameColors(other.backgroundGradient, backgroundGradient);
  }

  @override
  int get hashCode => Object.hashAll(<Object?>[
    tradition,
    isDark,
    primary,
    secondary,
    accent,
    gold,
    background,
    surface,
    surfaceVariant,
    onSurface,
    onSurfaceMuted,
    divider,
    cordColor,
    beadBase,
    beadHighlight,
    beadShadow,
    glow,
    Object.hashAll(backgroundGradient),
  ]);

  @override
  String toString() =>
      'ChameleonProfile(${tradition.id}, ${isDark ? 'dark' : 'light'})';
}

bool _sameColors(List<Color> a, List<Color> b) {
  if (identical(a, b)) return true;
  if (a.length != b.length) return false;
  for (var i = 0; i < a.length; i++) {
    if (a[i] != b[i]) return false;
  }
  return true;
}

/// The ten frozen palettes. Hex values are part of the design contract:
/// `hinduBuddhist` saffron `#D97724` / sandalwood `#2C1A12`,
/// `christian` Marian blue `#1B365D` / burgundy `#7A1C24` / parchment `#F5F0E6`,
/// `islamic` emerald `#0F4C3A` / gold `#C5A059` / obsidian `#0B1915`,
/// `secularStoic` slate `#334155` / raw stone `#94A3B8` / carbon `#0F172A`,
/// `jewish` tekhelet `#1E3A8A` / tallit ivory `#F8FAFC`–`#0F172A` /
/// rimonim `#D4AF37`.
const Map<TraditionType, Map<Brightness, ChameleonProfile>> _kProfiles =
    <TraditionType, Map<Brightness, ChameleonProfile>>{
      TraditionType.hinduBuddhist: <Brightness, ChameleonProfile>{
        Brightness.dark: ChameleonProfile(
          tradition: TraditionType.hinduBuddhist,
          isDark: true,
          primary: Color(0xFFD97724),
          secondary: Color(0xFF2C1A12),
          accent: Color(0xFFB45A2B),
          gold: Color(0xFFC9A227),
          background: Color(0xFF17100B),
          surface: Color(0xFF2C1A12),
          surfaceVariant: Color(0xFF3E2718),
          onSurface: Color(0xFFF4E8DA),
          onSurfaceMuted: Color(0xFFC6AE96),
          divider: Color(0xFF4A3122),
          cordColor: Color(0xFF7A4B2A),
          beadBase: Color(0xFF6B3410),
          beadHighlight: Color(0xFFC9752F),
          beadShadow: Color(0xFF2A1206),
          glow: Color(0xFFFFB65C),
          backgroundGradient: <Color>[
            Color(0xFF1C1209),
            Color(0xFF2C1A12),
            Color(0xFF120B06),
          ],
        ),
        Brightness.light: ChameleonProfile(
          tradition: TraditionType.hinduBuddhist,
          isDark: false,
          primary: Color(0xFFD97724),
          secondary: Color(0xFF2C1A12),
          accent: Color(0xFFB45A2B),
          gold: Color(0xFFC9A227),
          background: Color(0xFFFBF3E7),
          surface: Color(0xFFFFFDF9),
          surfaceVariant: Color(0xFFF1E1CC),
          onSurface: Color(0xFF2C1A12),
          onSurfaceMuted: Color(0xFF6E5642),
          divider: Color(0xFFDDC7A8),
          cordColor: Color(0xFF8A6A45),
          beadBase: Color(0xFFA0521C),
          beadHighlight: Color(0xFFE29A4C),
          beadShadow: Color(0xFF7A3A12),
          glow: Color(0xFFE08A34),
          backgroundGradient: <Color>[
            Color(0xFFFFF8EE),
            Color(0xFFF6E7D1),
            Color(0xFFF1DCC0),
          ],
        ),
      },
      TraditionType.christian: <Brightness, ChameleonProfile>{
        Brightness.dark: ChameleonProfile(
          tradition: TraditionType.christian,
          isDark: true,
          primary: Color(0xFF1B365D),
          secondary: Color(0xFF7A1C24),
          accent: Color(0xFFF5F0E6),
          gold: Color(0xFF6B6B47),
          background: Color(0xFF181A20),
          surface: Color(0xFF212532),
          surfaceVariant: Color(0xFF2C3040),
          onSurface: Color(0xFFF5F0E6),
          onSurfaceMuted: Color(0xFFBEB6A6),
          divider: Color(0xFF3A3F52),
          cordColor: Color(0xFF6E7488),
          beadBase: Color(0xFF24395C),
          beadHighlight: Color(0xFF4E6EA0),
          beadShadow: Color(0xFF0F1A2C),
          glow: Color(0xFF7FA3D8),
          backgroundGradient: <Color>[
            Color(0xFF141822),
            Color(0xFF1F2532),
            Color(0xFF10131A),
          ],
        ),
        Brightness.light: ChameleonProfile(
          tradition: TraditionType.christian,
          isDark: false,
          primary: Color(0xFF1B365D),
          secondary: Color(0xFF7A1C24),
          accent: Color(0xFFF5F0E6),
          gold: Color(0xFF6B6B47),
          background: Color(0xFFF7F4EC),
          surface: Color(0xFFFFFDF8),
          surfaceVariant: Color(0xFFEDE6D6),
          onSurface: Color(0xFF1B2436),
          onSurfaceMuted: Color(0xFF5C6478),
          divider: Color(0xFFD8CEB8),
          cordColor: Color(0xFF9A8F72),
          beadBase: Color(0xFF4C6A9C),
          beadHighlight: Color(0xFF8FA9CF),
          beadShadow: Color(0xFF22334F),
          glow: Color(0xFFC6A24A),
          backgroundGradient: <Color>[
            Color(0xFFFFFDF6),
            Color(0xFFF3EDDF),
            Color(0xFFE9E0CC),
          ],
        ),
      },
      TraditionType.islamic: <Brightness, ChameleonProfile>{
        Brightness.dark: ChameleonProfile(
          tradition: TraditionType.islamic,
          isDark: true,
          primary: Color(0xFF0F4C3A),
          secondary: Color(0xFF123027),
          accent: Color(0xFFC5A059),
          gold: Color(0xFFC5A059),
          background: Color(0xFF0B1915),
          surface: Color(0xFF123027),
          surfaceVariant: Color(0xFF1A4034),
          onSurface: Color(0xFFECF6F0),
          onSurfaceMuted: Color(0xFFA9C6B8),
          divider: Color(0xFF235247),
          cordColor: Color(0xFF2E6B57),
          beadBase: Color(0xFF0F4C3A),
          beadHighlight: Color(0xFF2A8E6B),
          beadShadow: Color(0xFF05130F),
          glow: Color(0xFF62D1A6),
          backgroundGradient: <Color>[
            Color(0xFF08130F),
            Color(0xFF12302A),
            Color(0xFF061010),
          ],
        ),
        Brightness.light: ChameleonProfile(
          tradition: TraditionType.islamic,
          isDark: false,
          primary: Color(0xFF0F4C3A),
          secondary: Color(0xFF123027),
          accent: Color(0xFFC5A059),
          gold: Color(0xFFC5A059),
          background: Color(0xFFF2F7F3),
          surface: Color(0xFFFFFFFF),
          surfaceVariant: Color(0xFFE1EEE6),
          onSurface: Color(0xFF0B241C),
          onSurfaceMuted: Color(0xFF4C6B60),
          divider: Color(0xFFC3DACD),
          cordColor: Color(0xFF4E7A69),
          beadBase: Color(0xFF1B7A5C),
          beadHighlight: Color(0xFF4FB48C),
          beadShadow: Color(0xFF0A3A2C),
          glow: Color(0xFFC5A059),
          backgroundGradient: <Color>[
            Color(0xFFFBFDFB),
            Color(0xFFEAF3EC),
            Color(0xFFDCEBE2),
          ],
        ),
      },
      TraditionType.secularStoic: <Brightness, ChameleonProfile>{
        Brightness.dark: ChameleonProfile(
          tradition: TraditionType.secularStoic,
          isDark: true,
          primary: Color(0xFF334155),
          secondary: Color(0xFF1B2437),
          accent: Color(0xFF94A3B8),
          gold: Color(0xFFCBD5E1),
          background: Color(0xFF0F172A),
          surface: Color(0xFF1B2437),
          surfaceVariant: Color(0xFF26324A),
          onSurface: Color(0xFFE7ECF3),
          onSurfaceMuted: Color(0xFF98A6BC),
          divider: Color(0xFF33405A),
          cordColor: Color(0xFF475569),
          beadBase: Color(0xFF334155),
          beadHighlight: Color(0xFF64748B),
          beadShadow: Color(0xFF0A1120),
          glow: Color(0xFF94A3B8),
          backgroundGradient: <Color>[
            Color(0xFF0B1220),
            Color(0xFF182237),
            Color(0xFF0A0F1A),
          ],
        ),
        Brightness.light: ChameleonProfile(
          tradition: TraditionType.secularStoic,
          isDark: false,
          primary: Color(0xFF334155),
          secondary: Color(0xFF1B2437),
          accent: Color(0xFF94A3B8),
          gold: Color(0xFF64748B),
          background: Color(0xFFF4F6F9),
          surface: Color(0xFFFFFFFF),
          surfaceVariant: Color(0xFFE7EBF1),
          onSurface: Color(0xFF0F172A),
          onSurfaceMuted: Color(0xFF5A6A80),
          divider: Color(0xFFC9D1DD),
          cordColor: Color(0xFF7C8AA0),
          beadBase: Color(0xFF64748B),
          beadHighlight: Color(0xFFA8B6C9),
          beadShadow: Color(0xFF3A485E),
          glow: Color(0xFF334155),
          backgroundGradient: <Color>[
            Color(0xFFFFFFFF),
            Color(0xFFEFF3F8),
            Color(0xFFE2E8F0),
          ],
        ),
      },
      TraditionType.jewish: <Brightness, ChameleonProfile>{
        Brightness.dark: ChameleonProfile(
          tradition: TraditionType.jewish,
          isDark: true,
          primary: Color(0xFF1E3A8A),
          secondary: Color(0xFF14224F),
          accent: Color(0xFFF8FAFC),
          gold: Color(0xFFD4AF37),
          background: Color(0xFF0F172A),
          surface: Color(0xFF16213F),
          surfaceVariant: Color(0xFF1E2A4A),
          onSurface: Color(0xFFF8FAFC),
          onSurfaceMuted: Color(0xFFB7C0D4),
          divider: Color(0xFF2A3A66),
          cordColor: Color(0xFFE8E4D9),
          beadBase: Color(0xFFEDE8DC),
          beadHighlight: Color(0xFFFFFFFF),
          beadShadow: Color(0xFF8B8878),
          glow: Color(0xFF5B7FD4),
          backgroundGradient: <Color>[
            Color(0xFF0B1224),
            Color(0xFF13204A),
            Color(0xFF0A0F1F),
          ],
        ),
        Brightness.light: ChameleonProfile(
          tradition: TraditionType.jewish,
          isDark: false,
          primary: Color(0xFF1E3A8A),
          secondary: Color(0xFF14224F),
          accent: Color(0xFF1E3A8A),
          gold: Color(0xFFD4AF37),
          background: Color(0xFFF8FAFC),
          surface: Color(0xFFFFFFFF),
          surfaceVariant: Color(0xFFE9EDF4),
          onSurface: Color(0xFF0F172A),
          onSurfaceMuted: Color(0xFF566078),
          divider: Color(0xFFCBD5E1),
          cordColor: Color(0xFFB9B3A3),
          beadBase: Color(0xFFDCD6C6),
          beadHighlight: Color(0xFFFFFFFF),
          beadShadow: Color(0xFF8F897A),
          glow: Color(0xFF1E3A8A),
          backgroundGradient: <Color>[
            Color(0xFFFFFFFF),
            Color(0xFFF1F4F9),
            Color(0xFFE4E9F2),
          ],
        ),
      },
    };

/// The palette for [tradition] at the given [brightness].
///
/// Never returns `null` — unknown combinations fall back to the japa-mala
/// palette so the app can always paint something.
ChameleonProfile chameleonProfileFor(
  TraditionType tradition,
  Brightness brightness,
) {
  final byBrightness =
      _kProfiles[tradition] ?? _kProfiles[TraditionType.hinduBuddhist];
  if (byBrightness == null) {
    return _kProfiles[TraditionType.hinduBuddhist]![Brightness.dark]!;
  }
  return byBrightness[brightness] ?? byBrightness[Brightness.dark]!;
}

/// Locale for a Korda language code (`es` → `es_ES`, `de` → `de_DE`).
Locale kordaLocaleFor(String languageCode) =>
    switch (LanguageCode.normalize(languageCode)) {
      LanguageCode.spanish => const Locale('es', 'ES'),
      LanguageCode.german => const Locale('de', 'DE'),
      LanguageCode.french => const Locale('fr', 'FR'),
      LanguageCode.italian => const Locale('it', 'IT'),
      LanguageCode.chinese => const Locale('zh', 'CN'),
      _ => const Locale('en', 'US'),
    };

/// Builds the whole Korda [ThemeData] for one tradition + brightness.
///
/// The returned theme carries the tradition's [ChameleonProfile] in
/// `extensions`, so `context.chameleon` works anywhere below the app.
ThemeData buildKordaTheme({
  required TraditionType tradition,
  required String languageCode,
  Brightness brightness = Brightness.dark,
}) {
  final profile = chameleonProfileFor(tradition, brightness);
  final scheme =
      ColorScheme.fromSeed(
        seedColor: profile.primary,
        brightness: brightness,
      ).copyWith(
        primary: profile.primary,
        onPrimary: _readableOn(profile.primary),
        secondary: profile.accent,
        onSecondary: _readableOn(profile.accent),
        tertiary: profile.gold,
        onTertiary: _readableOn(profile.gold),
        // `error` is intentionally left to the Material scheme: a liturgical
        // burgundy or a sandalwood brown would be unreadable as a failure state.
        surface: profile.surface,
        onSurface: profile.onSurface,
        surfaceContainerHighest: profile.surfaceVariant,
        outline: profile.divider,
        outlineVariant: profile.divider,
        shadow: profile.beadShadow,
        scrim: profile.beadShadow,
      );

  // Material 3 is the default on this Flutter channel, so the (fast-aging)
  // `useMaterial3` flag is deliberately not passed.
  // No asset fonts: Noto families are resolved from the OS when present and
  // silently skipped when they are not, so Devanagari and Arabic never render
  // as tofu on a stock Linux/Windows/macOS/Android install. `fontFamilyFallback`
  // exists on the `ThemeData` constructor only, not on `copyWith`.
  final base = ThemeData(
    brightness: brightness,
    colorScheme: scheme,
    fontFamilyFallback: const <String>[
      'Noto Sans Devanagari',
      'Noto Naskh Arabic',
      'Noto Sans',
      'Helvetica',
      'Arial',
    ],
  );

  final baseText = base.textTheme;
  final textTheme = baseText
      .apply(bodyColor: profile.onSurface, displayColor: profile.onSurface)
      .copyWith(
        displaySmall: baseText.displaySmall?.copyWith(
          fontSize: 32,
          height: 1.25,
          letterSpacing: 0.2,
          fontWeight: FontWeight.w300,
        ),
        headlineMedium: baseText.headlineMedium?.copyWith(
          fontSize: 28,
          height: 1.28,
          fontWeight: FontWeight.w400,
        ),
        headlineSmall: baseText.headlineSmall?.copyWith(
          fontSize: 24,
          height: 1.3,
          fontWeight: FontWeight.w400,
        ),
        titleLarge: baseText.titleLarge?.copyWith(
          fontSize: 21,
          height: 1.3,
          fontWeight: FontWeight.w600,
        ),
        titleMedium: baseText.titleMedium?.copyWith(
          fontSize: 17,
          letterSpacing: 0.15,
          fontWeight: FontWeight.w600,
        ),
        bodyLarge: baseText.bodyLarge?.copyWith(
          fontSize: 17,
          height: 1.6,
          letterSpacing: 0.15,
          color: profile.onSurface,
        ),
        bodyMedium: baseText.bodyMedium?.copyWith(
          fontSize: 15,
          height: 1.5,
          color: profile.onSurface,
        ),
        bodySmall: baseText.bodySmall?.copyWith(
          fontSize: 13,
          height: 1.4,
          color: profile.onSurfaceMuted,
        ),
        labelLarge: baseText.labelLarge?.copyWith(
          fontSize: 15,
          letterSpacing: 0.4,
          fontWeight: FontWeight.w600,
        ),
        labelSmall: baseText.labelSmall?.copyWith(
          fontSize: 11,
          letterSpacing: 0.8,
          color: profile.onSurfaceMuted,
        ),
      );

  // The fleet shape law, Korda edition (finesse pass, 23 Dec 2026):
  // clickables are squircles, capsules are reserved for unique visual
  // elements. Buttons (48 dp) get a 14 dp superellipse; chips (~32 dp)
  // get 12 dp — both well under the capsule threshold of half the height.
  const clickableShape = RoundedSuperellipseBorder(
    borderRadius: BorderRadius.all(Radius.circular(14)),
  );

  return base.copyWith(
    textTheme: textTheme,
    scaffoldBackgroundColor: profile.background,
    dividerColor: profile.divider,
    hintColor: profile.onSurfaceMuted,
    iconTheme: IconThemeData(color: profile.onSurfaceMuted, size: 22),
    primaryIconTheme: IconThemeData(color: profile.primary, size: 24),
    cardTheme: CardThemeData(
      color: profile.surface,
      shadowColor: profile.beadShadow,
      elevation: 2,
      margin: const EdgeInsets.symmetric(horizontal: 12, vertical: 6),
      shape: RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(18),
        side: BorderSide(color: profile.divider, width: 0.6),
      ),
    ),
    chipTheme: ChipThemeData(
      brightness: brightness,
      backgroundColor: profile.surfaceVariant,
      selectedColor: profile.primary,
      disabledColor: profile.surfaceVariant,
      checkmarkColor: _readableOn(profile.primary),
      showCheckmark: true,
      side: BorderSide(color: profile.divider, width: 0.6),
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 4),
      labelStyle: TextStyle(
        fontSize: 13,
        letterSpacing: 0.2,
        color: profile.onSurface,
      ),
      secondaryLabelStyle: TextStyle(
        fontSize: 13,
        letterSpacing: 0.2,
        color: _readableOn(profile.primary),
      ),
      shape: const RoundedSuperellipseBorder(
        borderRadius: BorderRadius.all(Radius.circular(12)),
      ),
    ),
    filledButtonTheme: FilledButtonThemeData(
      style: FilledButton.styleFrom(shape: clickableShape),
    ),
    outlinedButtonTheme: OutlinedButtonThemeData(
      style: OutlinedButton.styleFrom(shape: clickableShape),
    ),
    textButtonTheme: TextButtonThemeData(
      style: TextButton.styleFrom(shape: clickableShape),
    ),
    // Shell chrome pinned to the house palette (finesse pass D5): without
    // these, the app bar and the navigation bar take ColorScheme.fromSeed
    // tones (surfaceContainer) that sit next to the palette instead of in
    // it, and drift differently per tradition.
    appBarTheme: AppBarThemeData(
      // Pinned to the tone the bar already rendered with (the scheme's
      // surface, #2C1A12 on the anchor profile): D5 pins the palette, it
      // does not redesign the bar. An earlier draft used the page
      // background here and the session goldens caught the shift.
      backgroundColor: profile.surface,
      foregroundColor: profile.onSurface,
      surfaceTintColor: Colors.transparent,
      elevation: 0,
      scrolledUnderElevation: 0,
    ),
    navigationBarTheme: NavigationBarThemeData(
      backgroundColor: profile.surface,
      indicatorColor: profile.primary.withValues(alpha: 0.22),
      surfaceTintColor: Colors.transparent,
      elevation: 0,
    ),
    sliderTheme: SliderThemeData(
      activeTrackColor: profile.primary,
      inactiveTrackColor: profile.surfaceVariant,
      thumbColor: profile.glow,
      overlayColor: profile.glow,
      activeTickMarkColor: profile.onSurfaceMuted,
      inactiveTickMarkColor: profile.divider,
      valueIndicatorColor: profile.primary,
      trackHeight: 3,
      thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 8),
      overlayShape: const RoundSliderOverlayShape(overlayRadius: 18),
    ),
    progressIndicatorTheme: ProgressIndicatorThemeData(
      color: profile.glow,
      linearTrackColor: profile.surfaceVariant,
      circularTrackColor: profile.surfaceVariant,
      linearMinHeight: 6,
    ),
    listTileTheme: ListTileThemeData(
      iconColor: profile.onSurfaceMuted,
      textColor: profile.onSurface,
      selectedColor: profile.primary,
      selectedTileColor: profile.surfaceVariant,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(14)),
      contentPadding: const EdgeInsets.symmetric(horizontal: 16, vertical: 4),
    ),
    snackBarTheme: SnackBarThemeData(
      backgroundColor: profile.surfaceVariant,
      contentTextStyle: TextStyle(color: profile.onSurface, fontSize: 14),
      actionTextColor: profile.glow,
      elevation: 3,
      behavior: SnackBarBehavior.floating,
      shape: RoundedRectangleBorder(borderRadius: BorderRadius.circular(12)),
    ),
    extensions: <ThemeExtension<dynamic>>[profile],
  );
}

/// Picks black or white depending on how bright [color] is, so text on a
/// saffron or emerald fill stays legible in both brightnesses.
Color _readableOn(Color color) {
  final luminance = color.computeLuminance();
  return luminance > 0.45 ? const Color(0xFF121212) : const Color(0xFFF7F7F7);
}

/// `context.chameleon` / `context.activeTradition` / `context.isDarkMode`.
extension ChameleonThemeX on BuildContext {
  /// The active tradition palette, falling back to the japa-mala palette when
  /// no Korda theme is installed above this widget (plain widget tests).
  ChameleonProfile get chameleon {
    final theme = Theme.of(this);
    return theme.extension<ChameleonProfile>() ??
        chameleonProfileFor(TraditionType.hinduBuddhist, theme.brightness);
  }

  TraditionType get activeTradition => chameleon.tradition;

  bool get isDarkMode => Theme.of(this).brightness == Brightness.dark;
}
