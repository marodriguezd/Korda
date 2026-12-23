---
name: korda-procedural-identity
description: Korda's own visual and sensory identity — the Chameleon Theme that re-skins the whole app per tradition, beads drawn procedurally with CustomPainter, and audio synthesized as PCM/WAV. Use for any work touching this app's theme, bead rendering or sound. Authored from this repository's implementation; there is no upstream.
license: Project-owned (Korda)
---

# Korda Procedural Identity

Korda ships **no assets at all** — no images, no font files, no audio
files, nothing fetched from the network. That is a mechanized rule,
not a taste: `test/guardrails_test.dart` fails if the pubspec grows an
`assets:` section or an `assets/` directory appears. Everything the
user sees and hears is computed:

- **Colour** — literal `Color` values in the Chameleon Theme.
- **Beads** — `CustomPainter` canvas work, animated by a physics
  controller.
- **Sound** — PCM samples synthesized in Dart and wrapped as WAV.

Any change that reaches for an asset file is a design error here;
compute it instead.

## The Chameleon Theme

`lib/theme/chameleon_theme.dart` holds one `ChameleonProfile` per
tradition (`TraditionType`: hinduBuddhist, christian, islamic, jewish,
secularStoic) per brightness, registered as a `ThemeExtension` and
read through `context.chameleon`. Switching tradition re-skins the
entire app — palette, bead materials, textures — from literals alone.

Rules when touching it:

1. Every colour is a literal in the profile. No `ColorScheme.fromSeed`
   surprises, no runtime palette generation: the profile is the
   palette, auditable value by value (see
   `references/identity-parameters.md` for the anchor profile).
2. A new surface takes its colours from `context.chameleon`, never
   from a hardcoded `Colors.*` or a one-off hex.
3. Korda keeps its **own identity** — warm, material, per-tradition.
   It does not adopt the fleet's Verdigrís layer; where the vendored
   `material-expressive-skill` and this identity disagree, this
   identity wins.

## Surfaces: the matte law

Korda's surfaces are **matte**: flat alpha, zero blur. There is no
`BackdropFilter` anywhere in the app and there must not be one —
frosted glass belongs to the fleet's Verdigrís identity, not to this
one (finesse audit, 23 Dec 2026; ratified by Miguel the same day).

Translucency exists in exactly three places, always as a flat
`withValues(alpha:)` tint over the house palette:

1. The session control deck — `surface` at 0.6 over the bead canvas,
   the only surface with moving content beneath it.
2. Status pills — `surfaceVariant` at 0.5 (primary at 0.16 when
   emphasised).
3. The completion banner — `gold` at 0.15.

The pocket-mode OLED overlay is not a fourth case: its near-opaque
black scrim is a functional blackout, not a surface treatment.

A new surface is opaque by default. A new flat-alpha tint needs the
same justification these three have, and a blur filter is a design
error here — it would import another identity's signature.

## Procedural beads

`lib/canvas/` draws the instrument: `ForegroundBeadPainter` renders
the focused bead (material shading, engraved numerals), the minimap
painter renders the string's topology, and `BeadPhysicsController`
drives the motion. Bead look comes from painter math (gradients,
highlights, shadow ellipses), never from sprites. Keep per-frame
allocations out of `paint()`; the session screen is the app's heart
and its frame budget is the user experience.

## Synthesized audio

`lib/sensory/pcm_wav_synthesizer.dart` builds every cue (bead click,
round bell, completion) as 44.1 kHz PCM and writes the WAV header by
hand. New sounds are new synthesis parameters, not new files. The
voice-cadence detector and the sensory feedback service consume the
same pipeline; keep them in sync when changing cue shapes.
