# Identity parameters

Source of truth: `lib/theme/chameleon_theme.dart`. This page records
the anchor profile so reviews can spot drift without opening the
code; when the code and this page disagree, the code wins and this
page is the bug.

## Anchor profile — hinduBuddhist, dark

The default face of the app (the amber mala):

| Role | Value |
|---|---|
| primary | `#D97724` (amber) |
| secondary | `#2C1A12` |
| accent | `#B45A2B` |
| gold | `#C9A227` |
| background | `#17100B` (warm near-black brown) |
| surface | `#2C1A12` |
| surfaceVariant | `#3E2718` |
| onSurface | `#F4E8DA` (warm cream) |

The app icon (v1.0.2, `tool/icon/`) is drawn from the same family:
amber `#D97724` deepening to `#C2660F`, cream `#FCF4E0` → `#E2CC9E`,
on the charcoal-brown disc `#1C1917`.

## Invariants

- Five traditions × two brightnesses, all literal profiles; the
  fallback tradition is `hinduBuddhist`.
- No seed-based colour generation, no bundled fonts (system fonts
  only), no image or audio assets anywhere in the package.
- Bead rendering and audio cues are procedural (see the skill body);
  their parameters live in `lib/canvas/` and `lib/sensory/`, not in
  asset files.
