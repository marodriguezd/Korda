#!/usr/bin/env python3
"""Generate Korda's app-icon SVG masters from one shared geometry.

Design A (chosen by Miguel, 17 Dec 2026): the full mala — a ring of
alternating amber and cream beads, the larger amber master (guru) bead at
the bottom and its tassel — on a warm charcoal-brown ground (#1C1917).
Reference render: ~/workspace/korda/icono/ (candidate A).

Outputs (next to this script):
  icon.svg             full master: ground + mala
  icon_foreground.svg  mala only, transparent, padded for adaptive icons
  icon_monochrome.svg  mala only, white alpha shapes for themed icons

Rasterize the PNGs the launcher config consumes with librsvg:
  rsvg-convert -w 1024 -h 1024 icon.svg            -o icon.png
  rsvg-convert -w 1024 -h 1024 icon_foreground.svg -o icon_foreground.png
  rsvg-convert -w 1024 -h 1024 icon_monochrome.svg -o icon_monochrome.png
  rsvg-convert -w 512  -h 512  icon.svg            -o <fastlane icon.png>
Then regenerate the platform sets from the repo root:
  dart run flutter_launcher_icons
"""

import math
from pathlib import Path

OUT = Path(__file__).resolve().parent

# --- Palette (design A) -------------------------------------------------
GROUND = "#1C1917"
GROUND_GLOW = "#2C211A"
GROUND_EDGE = "#120E0C"
AMBER_STOPS = [(0.0, "#F2A84E"), (0.7, "#D97724"), (1.0, "#C2660F")]
CREAM_STOPS = [(0.0, "#FCF4E0"), (0.7, "#F0DFC0"), (1.0, "#E2CC9E")]
MASTER_STOPS = [(0.0, "#EE9A3C"), (0.6, "#CE6E18"), (1.0, "#A8540E")]
DARK_LINE = "#7C430C"
STRAND = "#8A4E12"

# --- Geometry (512 canvas) ----------------------------------------------
CX, CY, RING_R, BEAD_R, N_BEADS = 256.0, 222.0, 140.0, 13.8, 37
MASTER_CY, MASTER_R = CY + RING_R, 26.0


def bead_positions():
    """37 beads (the reference's count), gap centred at the bottom.

    j even -> cream, j odd -> amber. 37 small beads plus the master
    bead make an even cycle, so the alternation closes perfectly:
    both beads flanking the master bead are cream, it carries the
    amber beat, and the top bead is cream.
    """
    step = 360.0 / N_BEADS
    for j in range(N_BEADS):
        theta = math.radians(90.0 - (j + 0.5) * step)
        x = CX + RING_R * math.cos(theta)
        y = CY + RING_R * math.sin(theta)
        yield x, y, (j % 2 == 1)


def mala_group(monochrome=False):
    """The mala as an SVG group; recentre/scale it via a transform."""
    parts = []
    for x, y, amber in bead_positions():
        if monochrome:
            fill = 'fill="#FFFFFF" fill-opacity="0.92"' if amber else \
                'fill="#FFFFFF" fill-opacity="0.45"'
            parts.append(f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{BEAD_R}" {fill}/>')
        else:
            grad = "amberGrad" if amber else "creamGrad"
            parts.append(
                f'<circle cx="{x:.1f}" cy="{y:.1f}" r="{BEAD_R}" fill="url(#{grad})"/>'
                f'<circle cx="{x - 4.5:.1f}" cy="{y - 5:.1f}" r="4.2" '
                f'fill="#FFFFFF" opacity="0.5"/>'
            )
    if monochrome:
        parts.append(
            f'<circle cx="{CX}" cy="{MASTER_CY:.0f}" r="{MASTER_R}" fill="#FFFFFF"/>'
            f'<circle cx="{CX}" cy="393" r="5" fill="none" stroke="#FFFFFF" '
            f'stroke-width="3"/>'
            f'<path d="M244 396 L268 396 L271 412 L241 412 Z" '
            f'fill="#FFFFFF" fill-opacity="0.8"/>'
            f'<path d="M241 412 L271 412 L277 452 Q256 460 235 452 Z" '
            f'fill="#FFFFFF" fill-opacity="0.7"/>'
        )
    else:
        parts.append(
            f'<circle cx="{CX}" cy="{MASTER_CY:.0f}" r="{MASTER_R}" '
            f'fill="url(#masterGrad)"/>'
            f'<circle cx="{CX - 8}" cy="{MASTER_CY - 9:.0f}" r="5.5" '
            f'fill="#FFFFFF" opacity="0.5"/>'
            f'<circle cx="{CX}" cy="393" r="5" fill="none" '
            f'stroke="{DARK_LINE}" stroke-width="3"/>'
            f'<path d="M244 396 L268 396 L271 412 L241 412 Z" fill="#B85C12"/>'
            f'<path d="M242.5 402 L269.5 402 M242 407.5 L270 407.5" '
            f'stroke="{DARK_LINE}" stroke-width="2.5"/>'
            f'<clipPath id="skirtClip"><path d="M241 412 L271 412 L277 452 '
            f'Q256 460 235 452 Z"/></clipPath>'
            f'<path d="M241 412 L271 412 L277 452 Q256 460 235 452 Z" '
            f'fill="url(#tasselGrad)"/>'
            f'<g clip-path="url(#skirtClip)" stroke="{STRAND}" '
            f'stroke-width="2" opacity="0.5">'
            + "".join(
                f'<path d="M{x} 416 L{x} 456"/>' for x in (245, 250.5, 256, 261.5, 267)
            )
            + "</g>"
        )
    return "<g>" + "".join(parts) + "</g>"


DEFS = f"""<defs>
  <radialGradient id="groundGrad" cx="50%" cy="46%" r="72%">
    <stop offset="0%" stop-color="{GROUND_GLOW}"/>
    <stop offset="58%" stop-color="{GROUND}"/>
    <stop offset="100%" stop-color="{GROUND_EDGE}"/>
  </radialGradient>
  <radialGradient id="amberGrad" cx="35%" cy="30%" r="80%">
    {''.join(f'<stop offset="{o * 100:.0f}%" stop-color="{c}"/>' for o, c in AMBER_STOPS)}
  </radialGradient>
  <radialGradient id="creamGrad" cx="35%" cy="30%" r="80%">
    {''.join(f'<stop offset="{o * 100:.0f}%" stop-color="{c}"/>' for o, c in CREAM_STOPS)}
  </radialGradient>
  <radialGradient id="masterGrad" cx="35%" cy="30%" r="80%">
    {''.join(f'<stop offset="{o * 100:.0f}%" stop-color="{c}"/>' for o, c in MASTER_STOPS)}
  </radialGradient>
  <linearGradient id="tasselGrad" x1="0" y1="0" x2="0" y2="1">
    <stop offset="0%" stop-color="#D97724"/>
    <stop offset="100%" stop-color="#B85C12"/>
  </linearGradient>
</defs>"""

HEADER = '<svg width="512" height="512" viewBox="0 0 512 512" xmlns="http://www.w3.org/2000/svg">'

# Full master: ground + mala.
(OUT / "icon.svg").write_text(
    HEADER + DEFS
    + f'<rect width="512" height="512" fill="url(#groundGrad)"/>'
    + mala_group() + "</svg>\n",
    encoding="utf-8",
)

# Adaptive foreground: mala centred on the canvas and scaled into the
# safe zone (design spans y 68..460, centre ~264).
fg_transform = "translate(256 256) scale(0.82) translate(-256 -264)"
(OUT / "icon_foreground.svg").write_text(
    HEADER + DEFS + f'<g transform="{fg_transform}">' + mala_group() + "</g></svg>\n",
    encoding="utf-8",
)

# Themed-icon monochrome: white alpha shapes, no ground, no gradients.
(OUT / "icon_monochrome.svg").write_text(
    HEADER + f'<g transform="{fg_transform}">' + mala_group(monochrome=True) + "</g></svg>\n",
    encoding="utf-8",
)

print("wrote icon.svg, icon_foreground.svg, icon_monochrome.svg")
