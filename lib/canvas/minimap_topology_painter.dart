/// Macroscopic topology mini-map: the whole instrument at a glance.
///
/// Part of `lib/canvas/`. Renders either the closed loop of a mala/tasbih/focus
/// rope (with the Guru node pinned at the top) or the authentic branched rosary
/// silhouette (pendant tail → medallion → upper loop of decades), always
/// illuminating the exact bead the session currently sits on.
library;

import 'dart:math' as math;

import 'package:korda/canvas/foreground_bead_painter.dart';
import 'package:korda/domain/models/bead_node.dart';
import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/session_state.dart';
import 'package:korda/domain/services/sequence_engine.dart';
import 'package:material_ui/material_ui.dart';

const SequenceEngine _engine = SequenceEngine();

/// Base stroke width of the topology lines, in logical pixels.
const double _strokeWidth = 1.2;

/// Compact topology map for the session header / desktop side rail.
class MinimapTopologyPainter extends CustomPainter {
  MinimapTopologyPainter({
    required this.template,
    required this.session,
    required this.palette,
    this.pulse = 0.0,
    this.reversedDirection = false,
  });

  final InstrumentTemplate template;
  final SessionState session;
  final BeadPalette palette;

  /// `0 .. 1`, animated externally, drives the active-bead pulse.
  final double pulse;

  /// True when the cord has been flipped by a Sumeru turnaround.
  final bool reversedDirection;

  @override
  void paint(Canvas canvas, Size size) {
    if (size.isEmpty) return;
    if (template.nodes.isEmpty) {
      _paintPlaceholder(canvas, size);
      return;
    }
    if (template.isBranchedRosary) {
      _paintRosary(canvas, size);
    } else {
      _paintLoop(canvas, size);
    }
  }

  @override
  bool shouldRepaint(covariant MinimapTopologyPainter old) =>
      old.template.id != template.id ||
      old.template.nodeCount != template.nodeCount ||
      old.session.currentNodeIndex != session.currentNodeIndex ||
      old.session.currentRound != session.currentRound ||
      old.session.isReversedDirection != session.isReversedDirection ||
      old.reversedDirection != reversedDirection ||
      old.pulse != pulse ||
      old.palette != palette;

  // ---------------------------------------------------------------------------
  // Circular loop (japa mala, tasbih, Stoic focus rope)
  // ---------------------------------------------------------------------------

  void _paintLoop(Canvas canvas, Size size) {
    final cx = size.width / 2;
    final cy = size.height / 2;
    final pad = math.max(3.0, math.min(size.width, size.height) * 0.08);
    final rx = math.max(1.0, cx - pad);
    final ry = math.max(1.0, cy - pad);
    final center = Offset(cx, cy);
    final rect = Rect.fromCenter(center: center, width: rx * 2, height: ry * 2);
    final n = template.nodes.length;
    final head = template.headIndex;
    final focus = session.currentNodeIndex.clamp(0, template.lastIndex);
    final reversed = reversedDirection || session.isReversedDirection;
    final pulseT = pulse.clamp(0.0, 1.0).toDouble();

    canvas.drawOval(
      rect,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.5, _strokeWidth * 0.6)
        ..color = _fade(palette.cord, 0.55),
    );

    // Current-round progress sweep around the cord.
    final progress = _engine.roundProgress(template, session);
    if (progress > 0.001) {
      canvas.drawArc(
        rect,
        -math.pi / 2,
        progress * 2 * math.pi * (reversed ? -1 : 1),
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.8, _strokeWidth * 1.5)
          ..strokeCap = StrokeCap.round
          ..color = _fade(palette.glow, 0.70),
      );
    }

    final unit = math.min(rx, ry);
    final baseDot = math.max(
      0.9,
      unit * (n > 120 ? 0.010 : (n > 40 ? 0.022 : 0.035)),
    );

    for (var i = 0; i < n; i++) {
      final a = -math.pi / 2 + 2 * math.pi * i / n;
      final pos = Offset(cx + math.cos(a) * rx, cy + math.sin(a) * ry);
      final node = template.nodes[i];
      final isHead = head != null && i == head;
      final isActive = i == focus;
      final passed = reversed ? i > focus : i < focus;

      var r = baseDot;
      if (isHead) {
        r = baseDot * 1.9;
      } else if (node.nodeType == BeadNodeType.majorDivider) {
        r = baseDot * 1.5;
      } else if (node.nodeType == BeadNodeType.meditationHeader) {
        r = baseDot * 1.25;
      }
      if (isActive) r = baseDot * 2.4;

      final Color color;
      if (isActive) {
        color = palette.glow;
      } else if (isHead || node.nodeType == BeadNodeType.majorDivider) {
        color = palette.gold;
      } else if (node.nodeType == BeadNodeType.meditationHeader) {
        color = _fade(palette.gold, 0.55);
      } else if (passed) {
        color = palette.divider;
      } else {
        color = _fade(palette.base, 0.60);
      }

      if (isActive) {
        canvas.drawCircle(
          pos,
          r + baseDot * (1.2 + 1.8 * pulseT),
          Paint()..color = _fade(palette.glow, (1 - pulseT) * 0.32),
        );
        canvas.drawCircle(
          pos,
          r + baseDot * 0.6,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(0.5, _strokeWidth)
            ..color = _fade(palette.glow, 0.90),
        );
      }

      canvas.drawCircle(pos, r, Paint()..color = color);

      if (isHead) {
        canvas.drawCircle(
          pos,
          r + baseDot * 0.9,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(0.5, _strokeWidth)
            ..color = _fade(palette.gold, 0.65),
        );
      }
    }

    if (reversed) {
      final arcSize = baseDot * 7;
      final arcRect = Rect.fromCenter(
        center: Offset(cx, cy - ry * 0.70),
        width: arcSize,
        height: arcSize,
      );
      canvas.drawArc(
        arcRect,
        math.pi * 0.15,
        math.pi * 0.70,
        false,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = math.max(0.8, _strokeWidth * 1.2)
          ..strokeCap = StrokeCap.round
          ..color = _fade(palette.glow, 0.80),
      );
    }
  }

  // ---------------------------------------------------------------------------
  // Branched rosary / chotki silhouette
  // ---------------------------------------------------------------------------

  void _paintRosary(Canvas canvas, Size size) {
    final nodes = template.nodes;
    final n = nodes.length;
    if (n == 0) return;

    final focus = session.currentNodeIndex.clamp(0, n - 1);
    final reversed = reversedDirection || session.isReversedDirection;
    final pulseT = pulse.clamp(0.0, 1.0).toDouble();

    // The pendant tail is everything before the first Mystery announcement.
    var introCount = 0;
    while (introCount < n &&
        nodes[introCount].nodeType != BeadNodeType.meditationHeader) {
      introCount++;
    }
    if (introCount == n && n > 7) introCount = 7;

    final w = size.width;
    final h = size.height;
    final pad = math.max(2.0, math.min(w, h) * 0.06);
    final cx = w / 2;
    final tailBottom = h - pad;
    final junctionY = math.max(pad + 4.0, math.min(h * 0.72, tailBottom - pad));
    final loopTop = pad;
    final centerY = (junctionY + loopTop) / 2;
    final rx = math.max(1.0, cx - pad);
    final ry = math.max(1.0, (junctionY - loopTop) / 2);
    final loopCenter = Offset(cx, centerY);
    final loopCount = n - introCount;
    final unit = math.min(w, h);
    final baseDot = math.max(0.9, unit * (n > 120 ? 0.011 : 0.022));

    final cordPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.5, _strokeWidth * 0.6)
      ..color = _fade(palette.cord, 0.55);

    if (loopCount > 0) {
      canvas.drawOval(
        Rect.fromCenter(center: loopCenter, width: rx * 2, height: ry * 2),
        cordPaint,
      );
    }
    canvas.drawLine(Offset(cx, junctionY), Offset(cx, tailBottom), cordPaint);

    // Medallion junction between tail and loop.
    final medallion = math.max(1.6, baseDot * 1.6);
    canvas.drawCircle(
      Offset(cx, junctionY),
      medallion,
      Paint()..color = palette.gold,
    );
    canvas.drawCircle(
      Offset(cx, junctionY),
      medallion + baseDot * 0.8,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = math.max(0.5, _strokeWidth)
        ..color = _fade(palette.gold, 0.55),
    );

    Offset positionOf(int i) {
      if (i < introCount) {
        final t = introCount > 1 ? i / (introCount - 1) : 1.0;
        return Offset(cx, tailBottom - t * (tailBottom - junctionY));
      }
      final k = i - introCount;
      final denom = (loopCount + 1).toDouble();
      final a = math.pi / 2 + (k + 1) * 2 * math.pi / denom;
      return Offset(cx + math.cos(a) * rx, centerY + math.sin(a) * ry);
    }

    for (var i = 0; i < n; i++) {
      final node = nodes[i];
      final pos = positionOf(i);
      final isActive = i == focus;
      final passed = reversed ? i > focus : i < focus;

      var r = baseDot;
      if (node.nodeType == BeadNodeType.headTerminal) {
        r = baseDot * 1.7;
      } else if (node.nodeType == BeadNodeType.majorDivider) {
        r = baseDot * 1.55;
      } else if (node.nodeType == BeadNodeType.meditationHeader) {
        r = baseDot * 1.35;
      } else if (node.nodeType == BeadNodeType.closingNode) {
        r = baseDot * 1.3;
      }
      if (isActive) r = baseDot * 2.3;

      final Color color;
      if (isActive) {
        color = palette.glow;
      } else if (node.nodeType == BeadNodeType.majorDivider ||
          node.nodeType == BeadNodeType.headTerminal) {
        color = palette.gold;
      } else if (node.nodeType == BeadNodeType.meditationHeader) {
        color = _fade(palette.gold, 0.60);
      } else if (node.nodeType == BeadNodeType.closingNode) {
        color = _fade(palette.highlight, 0.85);
      } else if (passed) {
        color = palette.divider;
      } else {
        color = _fade(palette.base, 0.60);
      }

      if (isActive) {
        canvas.drawCircle(
          pos,
          r + baseDot * (1.3 + 1.9 * pulseT),
          Paint()..color = _fade(palette.glow, (1 - pulseT) * 0.32),
        );
        canvas.drawCircle(
          pos,
          r + baseDot * 0.7,
          Paint()
            ..style = PaintingStyle.stroke
            ..strokeWidth = math.max(0.5, _strokeWidth)
            ..color = _fade(palette.glow, 0.90),
        );
      }

      if (node.nodeType == BeadNodeType.meditationHeader) {
        // Diamond marker instead of a bead.
        final marker = Path()
          ..moveTo(pos.dx, pos.dy - r)
          ..lineTo(pos.dx + r, pos.dy)
          ..lineTo(pos.dx, pos.dy + r)
          ..lineTo(pos.dx - r, pos.dy)
          ..close();
        canvas.drawPath(marker, Paint()..color = color);
      } else {
        canvas.drawCircle(pos, r, Paint()..color = color);
      }
    }

    // The Cross at the tip of the pendant tail.
    final headIndex = template.headIndex ?? 0;
    final headPos = positionOf(headIndex.clamp(0, n - 1));
    final arm = math.max(2.0, baseDot * 2.6);
    final crossPaint = Paint()
      ..style = PaintingStyle.stroke
      ..strokeWidth = math.max(0.8, _strokeWidth * 1.3)
      ..strokeCap = StrokeCap.round
      ..color = _fade(palette.gold, 0.95);
    canvas.drawLine(
      Offset(headPos.dx, headPos.dy - arm),
      Offset(headPos.dx, headPos.dy + arm * 0.6),
      crossPaint,
    );
    canvas.drawLine(
      Offset(headPos.dx - arm * 0.75, headPos.dy - arm * 0.25),
      Offset(headPos.dx + arm * 0.75, headPos.dy - arm * 0.25),
      crossPaint,
    );
  }

  // ---------------------------------------------------------------------------

  void _paintPlaceholder(Canvas canvas, Size size) {
    final center = size.center(Offset.zero);
    final r =
        math.min(size.width, size.height) / 2 - math.max(2.0, _strokeWidth);
    if (r <= 0) return;
    canvas.drawCircle(
      center,
      r,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = _strokeWidth
        ..color = _fade(palette.cord, 0.40),
    );
  }
}

Color _fade(Color c, double alpha) => c.withValues(alpha: alpha);
