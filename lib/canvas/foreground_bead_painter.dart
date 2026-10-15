/// Procedural 2D vector rendering of the active bead cord.
///
/// Part of `lib/canvas/`. **Zero external assets**: every bead, groove, wood
/// grain, specular highlight, tassel, cross and cord twist is drawn with
/// `CustomPainter` + `Path` + gradients. Nothing is loaded from disk or the
/// network, and no `dart:ui` image decode ever happens.
///
/// The painter is fully theme-agnostic: the presentation layer hands it a
/// [BeadPalette] derived from the active `ChameleonProfile`, which keeps the
/// canvas layer independently compilable and testable.
library;

import 'dart:math' as math;

import 'package:flutter/material.dart';
import 'package:korda/domain/models/bead_node.dart';
import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/tradition_profile.dart';

/// Flat render palette for the cord. The presentation layer maps the active
/// `ChameleonProfile` onto this so `lib/canvas/` never imports `lib/theme/`.
@immutable
class BeadPalette {
  const BeadPalette({
    required this.base,
    required this.highlight,
    required this.shadow,
    required this.cord,
    required this.divider,
    required this.gold,
    required this.glow,
    required this.background,
  });

  /// Dominant material colour for the current [BeadMaterial].
  final Color base;

  /// Rim / top-light colour.
  final Color highlight;

  /// Crevice / drop-shadow colour.
  final Color shadow;

  /// Twine colour of the cord itself.
  final Color cord;

  /// Secondary bead colour used for spacers and medallions.
  final Color divider;

  /// Metallic accent for knots, engravings and pyrite flecks.
  final Color gold;

  /// Accent used for the focal glow, progress arcs and pulses.
  final Color glow;

  /// Canvas background behind the cord.
  final Color background;

  /// Sensible per-material defaults so the canvas is usable standalone.
  static BeadPalette forMaterial(BeadMaterial material, {bool isDark = true}) {
    final background =
        isDark ? const Color(0xFF0B0B0E) : const Color(0xFFF6F2EA);
    final cord = isDark ? const Color(0xFF4A4038) : const Color(0xFFB9A98F);
    final divider = isDark ? const Color(0xFF3B3630) : const Color(0xFFCBBFA8);
    final gold = isDark ? const Color(0xFFC5A059) : const Color(0xFF9A7A2E);

    return switch (material) {
      BeadMaterial.rudraksha => BeadPalette(
          base: const Color(0xFF6B3F22),
          highlight: const Color(0xFFB5793F),
          shadow: const Color(0xFF2C1A12),
          cord: cord,
          divider: divider,
          gold: gold,
          glow: const Color(0xFFE08A3C),
          background: background,
        ),
      BeadMaterial.sandalwood => BeadPalette(
          base: const Color(0xFFC09055),
          highlight: const Color(0xFFEDCFA1),
          shadow: const Color(0xFF6B4A29),
          cord: cord,
          divider: divider,
          gold: gold,
          glow: const Color(0xFFE2B36B),
          background: background,
        ),
      BeadMaterial.oliveWood => BeadPalette(
          base: const Color(0xFF8B7A47),
          highlight: const Color(0xFFC9BA7C),
          shadow: const Color(0xFF463B24),
          cord: cord,
          divider: divider,
          gold: gold,
          glow: const Color(0xFFB9C46E),
          background: background,
        ),
      BeadMaterial.motherOfPearl => BeadPalette(
          base: const Color(0xFFEDE6DA),
          highlight: const Color(0xFFFFFFFF),
          shadow: const Color(0xFFA79C8C),
          cord: cord,
          divider: divider,
          gold: gold,
          glow: const Color(0xFFCFE4F0),
          background: background,
        ),
      BeadMaterial.amberCrystal => BeadPalette(
          base: const Color(0xFFD2872A),
          highlight: const Color(0xFFFFD99B),
          shadow: const Color(0xFF73460D),
          cord: cord,
          divider: divider,
          gold: gold,
          glow: const Color(0xFFFFC061),
          background: background,
        ),
      BeadMaterial.matteBasalt => BeadPalette(
          base: const Color(0xFF3A3A40),
          highlight: const Color(0xFF7A7A84),
          shadow: const Color(0xFF121218),
          cord: cord,
          divider: divider,
          gold: gold,
          glow: const Color(0xFF9AA3B2),
          background: background,
        ),
      BeadMaterial.lapisLazuli => BeadPalette(
          base: const Color(0xFF1F4E9C),
          highlight: const Color(0xFF5C93DE),
          shadow: const Color(0xFF0A1B3C),
          cord: cord,
          divider: divider,
          gold: gold,
          glow: const Color(0xFF4E86D8),
          background: background,
        ),
      BeadMaterial.tzitzitWool => BeadPalette(
          // Ivory wool strand + tekhelet blue cord twist.
          base: const Color(0xFFEDE8DC),
          highlight: const Color(0xFFFFFFFF),
          shadow: const Color(0xFF8B8878),
          cord: isDark ? const Color(0xFF2B4BA8) : const Color(0xFF1E3A8A),
          divider: const Color(0xFFC9C2B0),
          gold: const Color(0xFFD4AF37),
          glow: isDark ? const Color(0xFF6B8FE0) : const Color(0xFF3B5FC0),
          background: background,
        ),
      BeadMaterial.jerusalemStone => BeadPalette(
          // Warm matte limestone, speckled like Jerusalem stone.
          base: const Color(0xFFD8C9A8),
          highlight: const Color(0xFFF2E7CB),
          shadow: const Color(0xFF8A7B5C),
          cord: cord,
          divider: const Color(0xFFC4B48C),
          gold: const Color(0xFFD4AF37),
          glow: const Color(0xFFE0C87E),
          background: background,
        ),
    };
  }

  BeadPalette copyWith({
    Color? base,
    Color? highlight,
    Color? shadow,
    Color? cord,
    Color? divider,
    Color? gold,
    Color? glow,
    Color? background,
  }) {
    return BeadPalette(
      base: base ?? this.base,
      highlight: highlight ?? this.highlight,
      shadow: shadow ?? this.shadow,
      cord: cord ?? this.cord,
      divider: divider ?? this.divider,
      gold: gold ?? this.gold,
      glow: glow ?? this.glow,
      background: background ?? this.background,
    );
  }

  @override
  bool operator ==(Object other) =>
      other is BeadPalette &&
      other.base == base &&
      other.highlight == highlight &&
      other.shadow == shadow &&
      other.cord == cord &&
      other.divider == divider &&
      other.gold == gold &&
      other.glow == glow &&
      other.background == background;

  @override
  int get hashCode => Object.hash(
        base,
        highlight,
        shadow,
        cord,
        divider,
        gold,
        glow,
        background,
      );
}

/// Renders the visible segment of the cord: [ForegroundBeadPainter.visibleBeads]
/// nodes along a subtle Bezier path with the active node locked in the focal
/// reticle.
class ForegroundBeadPainter extends CustomPainter {
  ForegroundBeadPainter({
    required this.template,
    required this.currentNodeIndex,
    required this.palette,
    required this.pull,
    required this.flipTurns,
    required this.reversedDirection,
    this.visibleBeads = 7,
    this.focalRadius = 34,
    this.showCord = true,
    this.beadNumberLabel,
    super.repaint,
  });

  final InstrumentTemplate template;
  final int currentNodeIndex;
  final BeadPalette palette;

  /// `-1.0 .. 1.0` normalized drag pull, from `BeadPhysicsController.pull`.
  final double pull;

  /// `0 .. 1` progress of the 180° Sumeru turnaround.
  final double flipTurns;

  /// True when traversal has been flipped by a turnaround.
  final bool reversedDirection;

  /// How many beads are drawn along the cord (odd numbers look best).
  final int visibleBeads;

  /// Radius of a standard bead at the focal point, in logical pixels.
  final double focalRadius;

  final bool showCord;

  /// Optional short label painted next to each bead (e.g. the running count).
  final String Function(BeadNode node)? beadNumberLabel;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;

    final flip = flipTurns.clamp(0.0, 1.0).toDouble();
    final cx = size.width / 2;
    final cy = size.height / 2;
    final count = visibleBeads < 3 ? 3 : visibleBeads;
    final spacing = size.height / (count + 1);
    final half = (count - 1) ~/ 2;
    final radius = focalRadius <= 0 ? 12.0 : focalRadius;
    final center = Offset(cx, cy);

    if (template.nodes.isEmpty) {
      _paintEmpty(canvas, center, radius);
      return;
    }

    final focus = currentNodeIndex.clamp(0, template.nodes.length - 1);

    // The cord itself flips with the mala so the turnaround reads physically.
    canvas.save();
    if (flip > 0) {
      canvas.translate(cx, cy);
      canvas.rotate(math.pi * flip);
      canvas.translate(-cx, -cy);
    }
    if (showCord) _paintCord(canvas, size, cx, spacing);

    for (var offset = half; offset >= -half; offset--) {
      final index = reversedDirection ? focus - offset : focus + offset;
      if (index < 0 || index >= template.nodes.length) continue;
      final y = cy + (offset - pull) * spacing;
      if (y < -radius * 3.4 || y > size.height + radius * 3.4) continue;
      final distance =
          half == 0 ? 0.0 : (offset.abs() / half).clamp(0.0, 1.0).toDouble();
      final scale = 1.0 - 0.22 * distance;
      final node = template.nodes[index];
      final r = radius * node.visualRadiusScale * scale;
      final passed = reversedDirection ? index > focus : index < focus;
      final dim = passed ? 0.36 : (offset == 0 ? 1.0 : 0.88);
      _paintNode(canvas, Offset(cx, y), r, node, index, dim);

      final label = beadNumberLabel?.call(node);
      if (label != null && label.isNotEmpty) {
        _paintLabel(canvas, Offset(cx + r * 1.7, y), label, dim);
      }
    }
    canvas.restore();

    _paintReticle(canvas, center, radius, flip);
    if (flip > 0) _paintTurnaroundSweep(canvas, size, center, flip);
  }

  @override
  bool shouldRepaint(covariant ForegroundBeadPainter old) =>
      old.template.id != template.id ||
      old.template.nodeCount != template.nodeCount ||
      old.currentNodeIndex != currentNodeIndex ||
      old.palette != palette ||
      old.pull != pull ||
      old.flipTurns != flipTurns ||
      old.reversedDirection != reversedDirection ||
      old.visibleBeads != visibleBeads ||
      old.focalRadius != focalRadius ||
      old.showCord != showCord ||
      old.beadNumberLabel != beadNumberLabel;

  // ---------------------------------------------------------------------------
  // Node dispatch
  // ---------------------------------------------------------------------------

  void _paintNode(
    Canvas canvas,
    Offset c,
    double r,
    BeadNode node,
    int seed,
    double dim,
  ) {
    switch (node.nodeType) {
      case BeadNodeType.headTerminal:
        _paintTerminal(canvas, c, r, seed, dim);
        return;
      case BeadNodeType.majorDivider:
        _paintSpacer(canvas, c, r, dim);
        return;
      case BeadNodeType.meditationHeader:
        _paintHeaderMarker(canvas, c, r, dim);
        return;
      case BeadNodeType.closingNode:
        _paintClosingMotif(canvas, c, r, dim);
        return;
      case BeadNodeType.standardBead:
        _paintMaterialBead(canvas, c, r, template.material, seed, dim);
    }
  }

  void _paintMaterialBead(
    Canvas canvas,
    Offset c,
    double r,
    BeadMaterial material,
    int seed,
    double dim,
  ) {
    switch (material) {
      case BeadMaterial.rudraksha:
        _paintRudraksha(canvas, c, r, seed, dim);
        return;
      case BeadMaterial.sandalwood:
        _paintWood(canvas, c, r, seed, dim, olive: false);
        return;
      case BeadMaterial.oliveWood:
        _paintWood(canvas, c, r, seed, dim, olive: true);
        return;
      case BeadMaterial.motherOfPearl:
        _paintNacre(canvas, c, r, dim);
        return;
      case BeadMaterial.amberCrystal:
        _paintFaceted(canvas, c, r, dim);
        return;
      case BeadMaterial.matteBasalt:
        _paintBasalt(canvas, c, r, seed, dim);
        return;
      case BeadMaterial.lapisLazuli:
        _paintLapis(canvas, c, r, seed, dim);
        return;
      case BeadMaterial.tzitzitWool:
        _paintTzitzitKnot(canvas, c, r, seed, dim);
        return;
      case BeadMaterial.jerusalemStone:
        _paintJerusalemStone(canvas, c, r, seed, dim);
    }
  }

  // ---------------------------------------------------------------------------
  // Materials
  // ---------------------------------------------------------------------------

  /// Multi-lobed organic seed: five bezier lobes wrapped in radial crevices.
  void _paintRudraksha(Canvas canvas, Offset c, double r, int seed, double dim) {
    final rect = Rect.fromCircle(center: c, radius: r);
    final body = _blobPath(c, r, 5, 0.06);
    canvas.drawPath(
      body,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.40),
          radius: 1.05,
          colors: _grad(dim, [
            _lighten(palette.base, 0.34),
            palette.base,
            _darken(palette.base, 0.55),
          ]),
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect),
    );

    canvas.save();
    canvas.clipPath(body);
    for (var i = 0; i < 5; i++) {
      final a = -math.pi / 2 + i * 2 * math.pi / 5;
      final lobe = Offset(c.dx + math.cos(a) * r * 0.42,
          c.dy + math.sin(a) * r * 0.42);
      final lobeR = r * (0.60 + 0.06 * _rnd(seed, i));
      canvas.drawCircle(
        lobe,
        lobeR,
        Paint()
          ..shader = RadialGradient(
            center: const Alignment(-0.30, -0.40),
            radius: 1.0,
            colors: _grad(dim, [
              _lighten(palette.base, 0.24),
              _darken(palette.base, 0.22),
            ]),
          ).createShader(Rect.fromCircle(center: lobe, radius: lobeR)),
      );
    }

    final groove = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.6, r * 0.07)
      ..strokeCap = StrokeCap.round
      ..color = _fade(_darken(palette.shadow, 0.15), dim * 0.85);
    for (var i = 0; i < 6; i++) {
      final a = -math.pi / 2 + i * math.pi / 3 + 0.18;
      final spread = 0.20 + 0.24 * _rnd(seed, i + 40);
      final depth = 0.18 + 0.22 * _rnd(seed, i + 90);
      final p0 = Offset(c.dx + math.cos(a - spread) * r * 0.92,
          c.dy + math.sin(a - spread) * r * 0.92);
      final p1 = Offset(c.dx + math.cos(a) * r * depth,
          c.dy + math.sin(a) * r * depth);
      final p2 = Offset(c.dx + math.cos(a + spread) * r * 0.92,
          c.dy + math.sin(a + spread) * r * 0.92);
      canvas.drawPath(
        Path()
          ..moveTo(p0.dx, p0.dy)
          ..quadraticBezierTo(p1.dx, p1.dy, p2.dx, p2.dy),
        groove,
      );
    }

    final speckle =
        Paint()..color = _fade(_darken(palette.base, 0.5), dim * 0.35);
    for (var i = 0; i < 9; i++) {
      final a = _rnd(seed, i + 7) * math.pi * 2;
      final d = _rnd(seed, i + 17) * r * 0.82;
      canvas.drawCircle(
        Offset(c.dx + math.cos(a) * d, c.dy + math.sin(a) * d),
        math.max(0.5, r * 0.045),
        speckle,
      );
    }
    canvas.restore();

    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.7, r * 0.05)
        ..color = _fade(_darken(palette.shadow, 0.25), dim * 0.7),
    );
  }

  /// Warm wood (sandalwood / olive) with curved grain lines and end-grain rings.
  void _paintWood(
    Canvas canvas,
    Offset c,
    double r,
    int seed,
    double dim, {
    required bool olive,
  }) {
    final rect = Rect.fromCircle(center: c, radius: r);
    final base =
        olive ? _mix(palette.base, const Color(0xFF7E8B4A), 0.35) : palette.base;
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.30, -0.45),
          radius: 1.1,
          colors: _grad(dim, [
            _lighten(base, 0.40),
            base,
            _darken(base, 0.45),
          ]),
          stops: const [0.0, 0.50, 1.0],
        ).createShader(rect),
    );

    canvas.save();
    canvas.clipPath(Path()..addOval(rect));

    final lines = 7 + (_hash(seed, 3) % 3);
    final grain = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.5, r * 0.05)
      ..color = _fade(_darken(base, 0.40), dim * 0.50);
    for (var i = 0; i < lines; i++) {
      final y = c.dy + (i / (lines - 1) - 0.5) * r * 1.75;
      final bend = (_rnd(seed, i) - 0.5) * r * 0.7;
      canvas.drawPath(
        Path()
          ..moveTo(c.dx - r * 1.2, y)
          ..cubicTo(c.dx - r * 0.2, y + bend, c.dx + r * 0.3, y - bend,
              c.dx + r * 1.2, y),
        grain,
      );
    }

    final ringRect = Rect.fromCenter(
      center: Offset(c.dx - r * 0.28, c.dy - r * 0.30),
      width: r * 0.75,
      height: r * 0.60,
    );
    final ring = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.5, r * 0.05)
      ..color = _fade(_darken(base, 0.50), dim * 0.45);
    canvas.drawOval(ringRect, ring);
    canvas.drawOval(ringRect.deflate(r * 0.16), ring);
    canvas.restore();

    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.7, r * 0.045)
        ..color = _fade(_darken(base, 0.50), dim * 0.60),
    );
  }

  /// Mother of pearl: layered nacre sheen, iridescent rim, double specular.
  void _paintNacre(Canvas canvas, Offset c, double r, double dim) {
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.35, -0.40),
          radius: 1.05,
          colors: _grad(dim, [
            _lighten(palette.base, 0.50),
            palette.base,
            _darken(palette.base, 0.35),
          ]),
          stops: const [0.0, 0.55, 1.0],
        ).createShader(rect),
    );

    canvas.save();
    canvas.clipPath(Path()..addOval(rect));

    const tints = <Color>[
      Color(0xFFBFD9E8),
      Color(0xFFE8C6DD),
      Color(0xFFC6E8CE),
    ];
    for (var i = 0; i < tints.length; i++) {
      final t = -0.55 + i * 0.50;
      final layer = Rect.fromCenter(
        center: Offset(c.dx + t * r * 0.60, c.dy + t * r * 0.35),
        width: r * 1.7,
        height: r * 1.2,
      );
      canvas.drawOval(
        layer,
        Paint()
          ..shader = RadialGradient(
            colors: [
              _fade(tints[i], dim * 0.45),
              _fade(tints[i], 0),
            ],
          ).createShader(layer),
      );
    }

    canvas.drawCircle(
      Offset(c.dx - r * 0.34, c.dy - r * 0.38),
      r * 0.20,
      Paint()
        ..color = _fade(const Color(0xFFFFFFFF), dim * 0.92)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.10),
    );
    canvas.drawCircle(
      Offset(c.dx + r * 0.30, c.dy + r * 0.36),
      r * 0.09,
      Paint()
        ..color = _fade(const Color(0xFFFFFFFF), dim * 0.55)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.06),
    );
    canvas.restore();

    final rimRect = Rect.fromCircle(center: c, radius: r * 0.99);
    canvas.drawCircle(
      c,
      r * 0.99,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, r * 0.06)
        ..shader = SweepGradient(
          colors: _grad(dim * 0.80, [
            palette.glow,
            _lighten(palette.highlight, 0.20),
            palette.glow,
            _darken(palette.base, 0.20),
            palette.glow,
          ]),
        ).createShader(rimRect),
    );
  }

  /// Amber crystal: faceted polygon, inner translucency, hard specular.
  void _paintFaceted(Canvas canvas, Offset c, double r, double dim) {
    final facet = _blobPath(c, r, 6, 0.0);
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawPath(
      facet,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.30, -0.35),
          radius: 1.15,
          colors: _grad(dim, [
            _lighten(palette.highlight, 0.25),
            palette.base,
            _darken(palette.base, 0.50),
          ]),
          stops: const [0.0, 0.45, 1.0],
        ).createShader(rect),
    );

    canvas.save();
    canvas.clipPath(facet);
    final edge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.6, r * 0.05)
      ..color = _fade(_lighten(palette.highlight, 0.10), dim * 0.45);
    for (var i = 0; i < 6; i++) {
      final a = -math.pi / 2 + i * math.pi / 3;
      canvas.drawLine(
        c,
        Offset(c.dx + math.cos(a) * r * 1.05, c.dy + math.sin(a) * r * 1.05),
        edge,
      );
    }
    canvas.drawCircle(
      Offset(c.dx + r * 0.15, c.dy + r * 0.20),
      r * 0.55,
      Paint()..color = _fade(_lighten(palette.base, 0.50), dim * 0.28),
    );
    canvas.restore();

    canvas.drawCircle(
      Offset(c.dx - r * 0.32, c.dy - r * 0.36),
      r * 0.16,
      Paint()
        ..color = _fade(const Color(0xFFFFFFFF), dim * 0.90)
        ..maskFilter = MaskFilter.blur(BlurStyle.normal, r * 0.07),
    );
    canvas.drawPath(
      facet,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.7, r * 0.055)
        ..color = _fade(_lighten(palette.highlight, 0.30), dim * 0.60),
    );
  }

  /// Matte basalt: no specular, micro-pitting, soft rim light only.
  void _paintBasalt(Canvas canvas, Offset c, double r, int seed, double dim) {
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.25, -0.30),
          radius: 1.20,
          colors: _grad(dim, [
            _lighten(palette.base, 0.18),
            palette.base,
            _darken(palette.base, 0.50),
          ]),
          stops: const [0.0, 0.45, 1.0],
        ).createShader(rect),
    );

    canvas.save();
    canvas.clipPath(Path()..addOval(rect));
    final pit = Paint()..color = _fade(_darken(palette.shadow, 0.10), dim * 0.50);
    for (var i = 0; i < 14; i++) {
      final a = _rnd(seed, i + 3) * math.pi * 2;
      final d = _rnd(seed, i + 23) * r * 0.85;
      canvas.drawCircle(
        Offset(c.dx + math.cos(a) * d, c.dy + math.sin(a) * d),
        math.max(0.4, r * (0.03 + 0.05 * _rnd(seed, i + 33))),
        pit,
      );
    }
    canvas.drawArc(
      rect.deflate(r * 0.06),
      math.pi * 1.05,
      math.pi * 0.75,
      false,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, r * 0.075)
        ..strokeCap = StrokeCap.round
        ..color = _fade(_lighten(palette.highlight, 0.25), dim * 0.50),
    );
    canvas.restore();

    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.6, r * 0.04)
        ..color = _fade(_darken(palette.shadow, 0.30), dim * 0.55),
    );
  }

  /// Lapis lazuli with deterministic gold pyrite flecks.
  void _paintLapis(Canvas canvas, Offset c, double r, int seed, double dim) {
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.32, -0.38),
          radius: 1.10,
          colors: _grad(dim, [
            _lighten(palette.base, 0.34),
            palette.base,
            _darken(palette.base, 0.55),
          ]),
          stops: const [0.0, 0.50, 1.0],
        ).createShader(rect),
    );

    canvas.save();
    canvas.clipPath(Path()..addOval(rect));
    for (var i = 0; i < 10; i++) {
      final a = _rnd(seed, i + 11) * math.pi * 2;
      final d = _rnd(seed, i + 51) * r * 0.80;
      final p = Offset(c.dx + math.cos(a) * d, c.dy + math.sin(a) * d);
      final fr = math.max(0.5, r * (0.04 + 0.06 * _rnd(seed, i + 61)));
      canvas.drawCircle(
        p,
        fr * 2.1,
        Paint()
          ..color = _fade(palette.gold, dim * 0.18)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, fr * 1.4),
      );
      canvas.drawCircle(
        p,
        fr,
        Paint()..color = _fade(_lighten(palette.gold, 0.35), dim * 0.95),
      );
    }
    canvas.restore();

    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.7, r * 0.05)
        ..color = _fade(_darken(palette.base, 0.50), dim * 0.70),
    );
  }

  // ---------------------------------------------------------------------------
  // Jewish materials & terminal
  // ---------------------------------------------------------------------------

  /// Tzitzit wool: instead of a spherical bead, a double-coiled *kesher* knot
  /// of braided ivory wool and *tekhelet* blue thread with *chuliyot*
  /// windings and a hanging fringe.
  void _paintTzitzitKnot(
    Canvas canvas,
    Offset c,
    double r,
    int seed,
    double dim,
  ) {
    final wool = palette.base;
    final tekhelet = palette.cord;

    // The strands the knot binds, running vertically through the node.
    final strand = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(0.8, r * 0.10);
    for (var i = 0; i < 2; i++) {
      final dx = (i == 0 ? -1 : 1) * r * 0.12;
      strand.color = _fade(_mix(wool, palette.shadow, 0.15 + 0.25 * i), dim);
      canvas.drawLine(
        Offset(c.dx + dx, c.dy - r * 1.5),
        Offset(c.dx + dx, c.dy + r * 1.4),
        strand,
      );
    }

    // Double-coiled kesher: stacked windings alternating wool and tekhelet.
    const windings = 5;
    const perCoil = 5;
    final coilW = r * 0.92;
    final coilH = r * 0.24;
    for (var i = 0; i < windings; i++) {
      final t = i / (windings - 1) - 0.5;
      final center = Offset(
        c.dx + t * r * 0.10 * (i.isEven ? 1 : -1),
        c.dy + t * r * 1.30,
      );
      final isTekhelet = i.isOdd;
      final thread = isTekhelet ? tekhelet : wool;
      final rect =
          Rect.fromCenter(center: center, width: coilW, height: coilH);
      final coil = RRect.fromRectAndRadius(rect, Radius.circular(coilH / 2));

      canvas.drawRRect(
        coil,
        Paint()
          ..shader = LinearGradient(
            begin: Alignment.topLeft,
            end: Alignment.bottomRight,
            colors: _grad(dim, [
              _lighten(thread, isTekhelet ? 0.30 : 0.20),
              thread,
              _darken(thread, isTekhelet ? 0.42 : 0.30),
            ]),
          ).createShader(rect),
      );

      // Chuliyot: diagonal thread windings across each coil.
      final twist = Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.5, r * 0.035)
        ..strokeCap = StrokeCap.round
        ..color = _fade(_darken(thread, 0.50), dim * 0.70);
      for (var k = 0; k < perCoil; k++) {
        final x = center.dx - coilW / 2 + (k + 0.5) * coilW / perCoil;
        canvas.drawLine(
          Offset(x - coilH * 0.28, center.dy - coilH / 2),
          Offset(x + coilH * 0.28, center.dy + coilH / 2),
          twist,
        );
      }

      canvas.drawRRect(
        coil,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.5, r * 0.035)
          ..color = _fade(_darken(palette.shadow, 0.20), dim * 0.55),
      );
    }

    // Gold accent thread binding the double knot.
    canvas.drawOval(
      Rect.fromCenter(
        center: Offset(c.dx, c.dy - r * 0.78),
        width: coilW * 0.44,
        height: r * 0.16,
      ),
      Paint()..color = _fade(palette.gold, dim * 0.90),
    );

    // Hanging fringe below the knot.
    final fringe = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(0.5, r * 0.045);
    for (var i = 0; i < 5; i++) {
      final t = i / 4 - 0.5;
      fringe.color = _fade(
        _mix(wool, tekhelet, i.isEven ? 0.12 : 0.55),
        dim * (0.75 + 0.20 * _rnd(seed, i)),
      );
      canvas.drawPath(
        Path()
          ..moveTo(c.dx + t * r * 0.55, c.dy + r * 0.78)
          ..quadraticBezierTo(c.dx + t * r * 0.85, c.dy + r * 1.25,
              c.dx + t * r * 1.05, c.dy + r * 1.70),
        fringe,
      );
    }
  }

  /// Jerusalem stone: a warm matte limestone bead — irregular rounded body,
  /// chalky speckles, hairline quarry fractures and deliberately **no**
  /// specular highlight.
  void _paintJerusalemStone(
    Canvas canvas,
    Offset c,
    double r,
    int seed,
    double dim,
  ) {
    final body = _blobPath(c, r, 7, 0.05 + 0.02 * _rnd(seed, 3));
    canvas.drawPath(
      body,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.30, -0.38),
          radius: 1.05,
          colors: _grad(dim, [
            _lighten(palette.base, 0.26),
            palette.base,
            _darken(palette.base, 0.44),
          ]),
          stops: const [0.0, 0.55, 1.0],
        ).createShader(Rect.fromCircle(center: c, radius: r)),
    );

    canvas.save();
    canvas.clipPath(body);
    for (var i = 0; i < 14; i++) {
      final a = _rnd(seed, i + 7) * math.pi * 2;
      final d = _rnd(seed, i + 27) * r * 0.85;
      final p = Offset(c.dx + math.cos(a) * d, c.dy + math.sin(a) * d);
      final pr = math.max(0.4, r * (0.025 + 0.04 * _rnd(seed, i + 47)));
      canvas.drawCircle(
        p,
        pr,
        Paint()
          ..color = _fade(
            _rnd(seed, i + 67) > 0.5
                ? _lighten(palette.highlight, 0.10)
                : _darken(palette.shadow, 0.10),
            dim * 0.45,
          ),
      );
    }

    // Hairline quarry fractures.
    final crack = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.5, r * 0.03)
      ..strokeCap = StrokeCap.round
      ..color = _fade(_darken(palette.shadow, 0.20), dim * 0.55);
    for (var i = 0; i < 2; i++) {
      final a0 = _rnd(seed, i + 87) * math.pi * 2;
      final start = Offset(c.dx + math.cos(a0) * r * 0.18,
          c.dy + math.sin(a0) * r * 0.18);
      final mid = Offset(c.dx + math.cos(a0 + 0.6) * r * 0.55,
          c.dy + math.sin(a0 + 0.6) * r * 0.55);
      final end = Offset(c.dx + math.cos(a0 - 0.3) * r * 0.95,
          c.dy + math.sin(a0 - 0.3) * r * 0.95);
      canvas.drawPath(
        Path()
          ..moveTo(start.dx, start.dy)
          ..quadraticBezierTo(mid.dx, mid.dy, end.dx, end.dy),
        crack,
      );
    }
    canvas.restore();

    canvas.drawPath(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.6, r * 0.045)
        ..color = _fade(_darken(palette.base, 0.42), dim * 0.60),
    );
  }

  /// Jewish terminal: an elongated braided **Shamash** master knot — a tall
  /// wrapped body with *tekhelet* chuliyot windings, gold bindings and a
  /// hanging fringe. Strictly a knot: no religious symbol of any kind.
  void _paintShamashKnot(
    Canvas canvas,
    Offset c,
    double r,
    int seed,
    double dim,
  ) {
    const wool = Color(0xFFEDE8DC);
    const tekhelet = Color(0xFF1E3A8A);

    // Elongated master body.
    final bodyRect =
        Rect.fromCenter(center: c, width: r * 1.15, height: r * 2.05);
    final body =
        RRect.fromRectAndRadius(bodyRect, Radius.circular(r * 0.52));
    canvas.drawRRect(
      body,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _grad(dim, [
            _lighten(wool, 0.18),
            wool,
            _darken(wool, 0.38),
          ]),
        ).createShader(bodyRect),
    );

    // Tekhelet chuliyot: seven windings around the master knot.
    const windings = 7;
    final wrap = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(0.8, r * 0.11);
    for (var i = 0; i < windings; i++) {
      final t = i / (windings - 1) - 0.5;
      final y = c.dy + t * r * 1.55;
      wrap.color = _fade(_mix(tekhelet, wool, 0.12 * (i % 3)), dim * 0.95);
      canvas.drawLine(
          Offset(c.dx - r * 0.52, y), Offset(c.dx + r * 0.52, y), wrap);
      wrap.color = _fade(_lighten(tekhelet, 0.35), dim * 0.55);
      canvas.drawLine(Offset(c.dx - r * 0.48, y - r * 0.035),
          Offset(c.dx + r * 0.48, y - r * 0.035), wrap);
    }

    // Gold rimon bindings above and below the coil.
    final goldPaint = Paint()..color = _fade(palette.gold, dim * 0.95);
    for (final dy in const <double>[-0.86, 0.86]) {
      canvas.drawOval(
        Rect.fromCenter(
          center: Offset(c.dx, c.dy + dy * r),
          width: r * 0.90,
          height: r * 0.14,
        ),
        goldPaint,
      );
    }

    // Fringe strands hanging from the master knot.
    final fringe = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(0.5, r * 0.05);
    for (var i = 0; i < 7; i++) {
      final t = i / 6 - 0.5;
      fringe.color = _fade(
        i == 3 ? tekhelet : wool,
        dim * (0.70 + 0.25 * _rnd(seed, i)),
      );
      canvas.drawPath(
        Path()
          ..moveTo(c.dx + t * r * 0.70, c.dy + r * 1.02)
          ..quadraticBezierTo(c.dx + t * r * 1.05, c.dy + r * 1.55,
              c.dx + t * r * 1.30, c.dy + r * 2.10),
        fringe,
      );
    }

    canvas.drawRRect(
      body,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.6, r * 0.05)
        ..color = _fade(_darken(palette.shadow, 0.25), dim * 0.60),
    );
  }

  // ---------------------------------------------------------------------------
  // Tradition terminals
  // ---------------------------------------------------------------------------

  void _paintTerminal(Canvas canvas, Offset c, double r, int seed, double dim) {
    switch (template.tradition) {
      case TraditionType.hinduBuddhist:
        _paintGuruBead(canvas, c, r, dim);
        return;
      case TraditionType.christian:
        _paintCross(canvas, c, r, dim);
        return;
      case TraditionType.islamic:
        _paintImamBead(canvas, c, r, dim);
        return;
      case TraditionType.secularStoic:
        _paintKeystone(canvas, c, r, dim);
        return;
      case TraditionType.jewish:
        _paintShamashKnot(canvas, c, r, seed, dim);
    }
  }

  /// Hindu/Buddhist Guru bead: rudraksha body, gold collar, fanning tassel.
  void _paintGuruBead(Canvas canvas, Offset c, double r, double dim) {
    _paintRudraksha(canvas, c, r, 101, dim);

    final collarCenter = Offset(c.dx, c.dy - r * 0.92);
    final collarRect = Rect.fromCenter(
      center: collarCenter,
      width: r * 0.62,
      height: r * 0.34,
    );
    canvas.drawOval(
      collarRect,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: _grad(dim, [
            _lighten(palette.gold, 0.45),
            palette.gold,
            _darken(palette.gold, 0.40),
          ]),
        ).createShader(collarRect),
    );

    final strand = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(0.7, r * 0.09);
    const strands = 9;
    for (var i = 0; i < strands; i++) {
      final t = i / (strands - 1) - 0.5;
      strand.color = _fade(
        _mix(palette.gold, palette.divider, i.isEven ? 0.25 : 0.55),
        dim,
      );
      canvas.drawPath(
        Path()
          ..moveTo(c.dx + t * r * 0.35, c.dy + r * 1.05)
          ..quadraticBezierTo(c.dx + t * r * 1.35, c.dy + r * 1.80,
              c.dx + t * r * 2.00, c.dy + r * 2.60),
        strand,
      );
    }

    final knot = Offset(c.dx, c.dy + r * 1.02);
    canvas.drawCircle(
      knot,
      r * 0.20,
      Paint()
        ..shader = RadialGradient(
          colors: _grad(dim, [
            _lighten(palette.gold, 0.40),
            _darken(palette.gold, 0.35),
          ]),
        ).createShader(Rect.fromCircle(center: knot, radius: r * 0.20)),
    );
  }

  /// Christian terminal: wooden/metal cross on a medallion.
  void _paintCross(Canvas canvas, Offset c, double r, double dim) {
    final medallionRect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r * 0.98,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.30, -0.35),
          radius: 1.10,
          colors: _grad(dim, [
            _lighten(palette.divider, 0.30),
            palette.divider,
            _darken(palette.divider, 0.50),
          ]),
          stops: const [0.0, 0.50, 1.0],
        ).createShader(medallionRect),
    );
    canvas.drawCircle(
      c,
      r * 0.98,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, r * 0.06)
        ..color = _fade(_lighten(palette.gold, 0.20), dim * 0.85),
    );

    final barW = r * 0.30;
    final vertRect = Rect.fromCenter(
      center: Offset(c.dx, c.dy + r * 0.04),
      width: barW,
      height: r * 1.42,
    );
    final horizRect = Rect.fromCenter(
      center: Offset(c.dx, c.dy - r * 0.24),
      width: r * 0.96,
      height: r * 0.28,
    );
    final vert = RRect.fromRectAndRadius(vertRect, Radius.circular(barW * 0.28));
    final horiz =
        RRect.fromRectAndRadius(horizRect, Radius.circular(r * 0.08));

    const drop = Offset(0.0, 1.6);
    final shadowPaint = Paint()..color = _fade(palette.shadow, dim * 0.60);
    canvas.drawRRect(vert.shift(drop), shadowPaint);
    canvas.drawRRect(horiz.shift(drop), shadowPaint);

    final wood = LinearGradient(
      begin: Alignment.topLeft,
      end: Alignment.bottomRight,
      colors: _grad(dim, [
        _lighten(palette.base, 0.42),
        _mix(palette.base, palette.highlight, 0.50),
        _darken(palette.base, 0.35),
      ]),
    );
    canvas.drawRRect(vert, Paint()..shader = wood.createShader(vertRect));
    canvas.drawRRect(horiz, Paint()..shader = wood.createShader(horizRect));

    final bevel = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.6, r * 0.045)
      ..color = _fade(_darken(palette.base, 0.45), dim * 0.70);
    canvas.drawRRect(vert, bevel);
    canvas.drawRRect(horiz, bevel);

    final innerEdge = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.5, r * 0.03)
      ..color = _fade(_lighten(palette.highlight, 0.35), dim * 0.50);
    canvas.drawRRect(vert.deflate(r * 0.035), innerEdge);
    canvas.drawRRect(horiz.deflate(r * 0.030), innerEdge);

    canvas.drawCircle(
      Offset(c.dx, c.dy - r * 0.24),
      r * 0.085,
      Paint()..color = _fade(_lighten(palette.gold, 0.20), dim * 0.95),
    );
  }

  /// Islamic terminal: elongated Imam bead, gold star motif, short tassel.
  void _paintImamBead(Canvas canvas, Offset c, double r, double dim) {
    final capsuleRect = Rect.fromCenter(
      center: c,
      width: r * 0.92,
      height: r * 2.05,
    );
    final capsule =
        RRect.fromRectAndRadius(capsuleRect, Radius.circular(r * 0.46));
    canvas.drawRRect(
      capsule,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.centerLeft,
          end: Alignment.centerRight,
          colors: _grad(dim, [
            _lighten(palette.base, 0.40),
            _lighten(palette.base, 0.12),
            _darken(palette.base, 0.50),
          ]),
          stops: const [0.0, 0.42, 1.0],
        ).createShader(capsuleRect),
    );
    canvas.drawRRect(
      capsule,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.7, r * 0.05)
        ..color = _fade(_darken(palette.base, 0.50), dim * 0.70),
    );

    final star = _starPath(c, r * 0.42, r * 0.19, 8);
    canvas.drawPath(
      star,
      Paint()..color = _fade(_lighten(palette.gold, 0.20), dim * 0.92),
    );
    canvas.drawPath(
      star,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.5, r * 0.035)
        ..color = _fade(_darken(palette.gold, 0.35), dim * 0.80),
    );

    final strand = Paint()
      ..style = PaintingStyle.stroke
      ..strokeCap = StrokeCap.round
      ..strokeWidth = math.max(0.6, r * 0.075);
    for (var i = 0; i < 7; i++) {
      final t = i / 6 - 0.5;
      strand.color = _fade(
        _mix(palette.divider, palette.gold, i.isEven ? 0.30 : 0.60),
        dim,
      );
      canvas.drawPath(
        Path()
          ..moveTo(c.dx + t * r * 0.30, c.dy + r * 1.00)
          ..quadraticBezierTo(c.dx + t * r * 1.10, c.dy + r * 1.70,
              c.dx + t * r * 1.60, c.dy + r * 2.40),
        strand,
      );
    }
  }

  /// Secular/Stoic terminal: a beveled geometric keystone.
  void _paintKeystone(Canvas canvas, Offset c, double r, double dim) {
    final w = r * 1.50;
    final h = r * 1.75;
    final topW = w * 0.72;
    final path = Path()
      ..moveTo(c.dx - topW / 2, c.dy - h / 2)
      ..lineTo(c.dx + topW / 2, c.dy - h / 2)
      ..lineTo(c.dx + w / 2, c.dy + h / 2)
      ..lineTo(c.dx - w / 2, c.dy + h / 2)
      ..close();
    final rect = Rect.fromCenter(center: c, width: w, height: h);
    canvas.drawPath(
      path,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topLeft,
          end: Alignment.bottomRight,
          colors: _grad(dim, [
            _lighten(palette.base, 0.42),
            palette.base,
            _darken(palette.base, 0.50),
          ]),
        ).createShader(rect),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.8, r * 0.06)
        ..color = _fade(_lighten(palette.highlight, 0.20), dim * 0.70),
    );

    final inset = Path()
      ..moveTo(c.dx - topW * 0.31, c.dy - h * 0.30)
      ..lineTo(c.dx + topW * 0.31, c.dy - h * 0.30)
      ..lineTo(c.dx + w * 0.31, c.dy + h * 0.31)
      ..lineTo(c.dx - w * 0.31, c.dy + h * 0.31)
      ..close();
    canvas.drawPath(
      inset,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.5, r * 0.04)
        ..color = _fade(_darken(palette.shadow, 0.20), dim * 0.70),
    );

    canvas.drawCircle(
      c,
      r * 0.16,
      Paint()..color = _fade(_lighten(palette.gold, 0.25), dim * 0.95),
    );
    canvas.drawCircle(
      c,
      r * 0.16,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.5, r * 0.03)
        ..color = _fade(_darken(palette.gold, 0.40), dim * 0.80),
    );
  }

  // ---------------------------------------------------------------------------
  // Non-counting decorations
  // ---------------------------------------------------------------------------

  /// Our Father / phase-separator spacer disc.
  void _paintSpacer(Canvas canvas, Offset c, double r, double dim) {
    final rect = Rect.fromCircle(center: c, radius: r);
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..shader = RadialGradient(
          center: const Alignment(-0.30, -0.40),
          radius: 1.10,
          colors: _grad(dim, [
            _lighten(palette.divider, 0.35),
            palette.divider,
            _darken(palette.divider, 0.50),
          ]),
          stops: const [0.0, 0.50, 1.0],
        ).createShader(rect),
    );
    canvas.drawCircle(
      c,
      r * 0.72,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.6, r * 0.07)
        ..color = _fade(palette.gold, dim * 0.85),
    );
    canvas.drawCircle(
      c,
      r * 0.42,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.5, r * 0.05)
        ..color = _fade(_lighten(palette.gold, 0.30), dim * 0.60),
    );
    canvas.drawCircle(
      c,
      r * 0.16,
      Paint()..color = _fade(_lighten(palette.gold, 0.35), dim * 0.90),
    );
    canvas.drawCircle(
      c,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.7, r * 0.06)
        ..color = _fade(_lighten(palette.gold, 0.15), dim * 0.75),
    );
  }

  /// Rosary mystery announcement / reflection header marker (not a bead).
  void _paintHeaderMarker(Canvas canvas, Offset c, double r, double dim) {
    final halo = Rect.fromCircle(center: c, radius: r * 1.05);
    canvas.drawCircle(
      c,
      r * 1.05,
      Paint()
        ..shader = RadialGradient(
          colors: [
            _fade(palette.glow, dim * 0.35),
            _fade(palette.glow, 0),
          ],
        ).createShader(halo),
    );
    final star = _starPath(c, r * 0.92, r * 0.30, 4);
    canvas.drawPath(
      star,
      Paint()..color = _fade(_lighten(palette.gold, 0.15), dim * 0.85),
    );
    canvas.drawPath(
      star,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.5, r * 0.05)
        ..color = _fade(_darken(palette.gold, 0.40), dim * 0.80),
    );
  }

  /// Closing node motif: ring + keyhole wedge.
  void _paintClosingMotif(Canvas canvas, Offset c, double r, double dim) {
    canvas.drawCircle(
      c,
      r * 0.92,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.9, r * 0.09)
        ..color = _fade(_lighten(palette.gold, 0.15), dim * 0.90),
    );
    canvas.drawCircle(
      c,
      r * 0.50,
      Paint()..color = _fade(_lighten(palette.base, 0.25), dim * 0.80),
    );
    canvas.drawPath(
      Path()
        ..moveTo(c.dx - r * 0.22, c.dy + r * 0.55)
        ..lineTo(c.dx + r * 0.22, c.dy + r * 0.55)
        ..lineTo(c.dx, c.dy + r * 0.10)
        ..close(),
      Paint()..color = _fade(_lighten(palette.gold, 0.25), dim * 0.90),
    );
  }

  // ---------------------------------------------------------------------------
  // Cord, reticle and turnaround flourish
  // ---------------------------------------------------------------------------

  void _paintCord(Canvas canvas, Size size, double cx, double spacing) {
    final p0 = Offset(cx, -spacing);
    final p1 = Offset(cx - spacing * 0.55, size.height * 0.28);
    final p2 = Offset(cx + spacing * 0.55, size.height * 0.72);
    final p3 = Offset(cx, size.height + spacing);
    final path = Path()
      ..moveTo(p0.dx, p0.dy)
      ..cubicTo(p1.dx, p1.dy, p2.dx, p2.dy, p3.dx, p3.dy);

    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, spacing * 0.075)
        ..strokeCap = StrokeCap.round
        ..color = _fade(palette.cord, 0.85),
    );
    canvas.drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.4, spacing * 0.028)
        ..strokeCap = StrokeCap.round
        ..color = _fade(_lighten(palette.cord, 0.35), 0.55),
    );

    final tick = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.4, spacing * 0.030)
      ..strokeCap = StrokeCap.round
      ..color = _fade(palette.cord, 0.50);
    for (var i = 1; i < 26; i++) {
      final t = i / 26;
      final point = _cubicPoint(p0, p1, p2, p3, t);
      final tangent = _cubicTangent(p0, p1, p2, p3, t);
      final len = math.max(tangent.distance, 0.0001);
      final normal = Offset(-tangent.dy / len, tangent.dx / len);
      final w = spacing * 0.055;
      canvas.drawLine(point - normal * w, point + normal * w, tick);
    }
  }

  void _paintReticle(Canvas canvas, Offset center, double radius, double flip) {
    final glowRect = Rect.fromCircle(center: center, radius: radius * 2.1);
    canvas.drawCircle(
      center,
      radius * 2.1,
      Paint()
        ..shader = RadialGradient(
          colors: [
            _fade(palette.glow, 0.20),
            _fade(palette.glow, 0),
          ],
        ).createShader(glowRect),
    );

    canvas.drawCircle(
      center,
      radius * 1.62,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(1.0, radius * 0.045)
        ..color = _fade(palette.glow, flip > 0 ? 0.30 : 0.55),
    );
    canvas.drawCircle(
      center,
      radius * 1.78,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.0
        ..color = _fade(palette.divider, 0.35),
    );

    final notch = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(1.0, radius * 0.05)
      ..strokeCap = StrokeCap.round
      ..color = _fade(palette.gold, 0.45);
    final inner = radius * 1.62;
    final outer = radius * 1.78;
    for (var i = 0; i < 4; i++) {
      final a = -math.pi / 2 + i * math.pi / 2;
      final dir = Offset(math.cos(a), math.sin(a));
      canvas.drawLine(center + dir * inner, center + dir * outer, notch);
    }
  }

  void _paintTurnaroundSweep(
    Canvas canvas,
    Size size,
    Offset center,
    double flip,
  ) {
    final alpha = (math.sin(math.pi * flip) * 0.55).clamp(0.0, 1.0).toDouble();
    if (alpha <= 0.001) return;
    final band = Rect.fromCenter(
      center: center,
      width: size.width * 1.4,
      height: math.max(6.0, size.height * 0.16),
    );
    canvas.drawRect(
      band,
      Paint()
        ..shader = LinearGradient(
          begin: Alignment.topCenter,
          end: Alignment.bottomCenter,
          colors: [
            _fade(palette.glow, 0),
            _fade(palette.gold, alpha),
            _fade(palette.glow, 0),
          ],
        ).createShader(band),
    );
  }

  /// Small running-count label painted beside a bead. Only ever allocates a
  /// [TextPainter] when the host actually asks for labels.
  void _paintLabel(Canvas canvas, Offset at, String text, double dim) {
    final painter = TextPainter(
      text: TextSpan(
        text: text,
        style: TextStyle(
          color: _fade(palette.highlight, dim * 0.85),
          fontSize: 11,
          height: 1.0,
          fontWeight: FontWeight.w600,
          letterSpacing: 0.2,
        ),
      ),
      textDirection: TextDirection.ltr,
      textAlign: TextAlign.center,
    )..layout();
    painter.paint(
      canvas,
      Offset(at.dx - painter.width / 2, at.dy - painter.height / 2),
    );
  }

  void _paintEmpty(Canvas canvas, Offset center, double radius) {
    canvas.drawCircle(
      center,
      radius,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = 1.5
        ..color = _fade(palette.divider, 0.40),
    );
    canvas.drawLine(
      Offset(center.dx - radius * 0.4, center.dy),
      Offset(center.dx + radius * 0.4, center.dy),
      Paint()
        ..strokeWidth = 1.2
        ..color = _fade(palette.divider, 0.35),
    );
  }
}

// -----------------------------------------------------------------------------
// Deterministic helpers (no `Random` — painters must be reproducible)
// -----------------------------------------------------------------------------

Color _mix(Color a, Color b, double t) => Color.lerp(a, b, t) ?? a;

Color _lighten(Color c, double t) => _mix(c, const Color(0xFFFFFFFF), t);

Color _darken(Color c, double t) => _mix(c, const Color(0xFF000000), t);

Color _fade(Color c, double alpha) => c.withValues(alpha: alpha);

/// Applies [dim] to a gradient's stop colours so a shader can be dimmable.
List<Color> _grad(double dim, List<Color> colors) =>
    colors.map((c) => _fade(c, dim)).toList(growable: false);

int _hash(int seed, int salt) {
  var h = (seed * 374761393 + salt * 668265263) & 0x7FFFFFFF;
  h = (h ^ (h >> 13)) & 0x7FFFFFFF;
  h = (h * 1274126177) & 0x7FFFFFFF;
  return (h ^ (h >> 16)) & 0x7FFFFFFF;
}

/// Stable pseudo-random value in `0.0 .. 1.0` derived from a node index.
double _rnd(int seed, int salt) => (_hash(seed, salt) % 10000) / 10000.0;

/// Smooth star/petal outline: `points` tips alternating with [depth] valleys.
Path _blobPath(Offset c, double r, int points, double depth) {
  final n = points * 2;
  final pts = <Offset>[];
  for (var i = 0; i < n; i++) {
    final a = -math.pi / 2 + math.pi * i / points;
    final rad = i.isEven ? r : r * (1 - depth);
    pts.add(Offset(c.dx + math.cos(a) * rad, c.dy + math.sin(a) * rad));
  }
  final path = Path()..moveTo(pts.first.dx, pts.first.dy);
  for (var i = 0; i < n; i++) {
    final cur = pts[i];
    final next = pts[(i + 1) % n];
    path.quadraticBezierTo(
      cur.dx,
      cur.dy,
      (cur.dx + next.dx) / 2,
      (cur.dy + next.dy) / 2,
    );
  }
  path.close();
  return path;
}

/// Straight-edged star polygon with [points] tips.
Path _starPath(Offset c, double outer, double inner, int points) {
  final n = points * 2;
  final path = Path();
  for (var i = 0; i < n; i++) {
    final a = -math.pi / 2 + math.pi * i / points;
    final rad = i.isEven ? outer : inner;
    final p = Offset(c.dx + math.cos(a) * rad, c.dy + math.sin(a) * rad);
    if (i == 0) {
      path.moveTo(p.dx, p.dy);
    } else {
      path.lineTo(p.dx, p.dy);
    }
  }
  path.close();
  return path;
}

Offset _cubicPoint(Offset p0, Offset p1, Offset p2, Offset p3, double t) {
  final u = 1 - t;
  final a = u * u * u;
  final b = 3 * u * u * t;
  final c = 3 * u * t * t;
  final d = t * t * t;
  return Offset(
    a * p0.dx + b * p1.dx + c * p2.dx + d * p3.dx,
    a * p0.dy + b * p1.dy + c * p2.dy + d * p3.dy,
  );
}

Offset _cubicTangent(Offset p0, Offset p1, Offset p2, Offset p3, double t) {
  final u = 1 - t;
  final a = 3 * u * u;
  final b = 6 * u * t;
  final c = 3 * t * t;
  return Offset(
    a * (p1.dx - p0.dx) + b * (p2.dx - p1.dx) + c * (p3.dx - p2.dx),
    a * (p1.dy - p0.dy) + b * (p2.dy - p1.dy) + c * (p3.dy - p2.dy),
  );
}
