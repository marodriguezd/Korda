/// Finger-drag + spring-snap physics behind the foreground bead cord.
///
/// Part of `lib/canvas/`. Owned by the canvas layer: it knows nothing about
/// the domain, the theme or audio. The session screen owns one instance per
/// contemplation view, feeds it raw gesture deltas and reacts to the
/// [DragDisposition] returned by [BeadPhysicsController.end].
library;

import 'package:flutter/material.dart';

/// What a finished drag gesture decided the practitioner did.
enum DragDisposition {
  /// The pull stayed under the snap threshold — no bead should move.
  none,

  /// Pulled far enough toward the next bead.
  advance,

  /// Pulled far enough back toward the previous bead.
  retreat,
}

/// Normalized pull / settle / 180°-flip animation state for the bead track.
///
/// The controller is deliberately free of engine knowledge: the caller decides
/// what an [DragDisposition.advance] means and then calls [playArrival] or
/// [playTurnaround] so the visuals match what actually happened.
class BeadPhysicsController extends ChangeNotifier {
  BeadPhysicsController({
    required TickerProvider vsync,
    this.snapThreshold = 0.30,
    this.maxPullPixels = 140,
    Duration snapDuration = const Duration(milliseconds: 220),
    Duration arrivalDuration = const Duration(milliseconds: 260),
    Duration flipDuration = const Duration(milliseconds: 700),
    this.reduceMotionQuery,
  })  : snapDuration = snapDuration,
        arrivalDuration = arrivalDuration,
        flipDuration = flipDuration,
        _settle = AnimationController(vsync: vsync, duration: snapDuration),
        _arrival = AnimationController(vsync: vsync, duration: arrivalDuration),
        _flip = AnimationController(vsync: vsync, duration: flipDuration) {
    _settle.addListener(_onSettleTick);
    _arrival.addListener(_onArrivalTick);
    _flip.addListener(notifyListeners);
  }

  /// Fraction of a full bead the pull must cross to count as a decision.
  final double snapThreshold;

  /// Drag distance (in logical pixels) that maps to a full bead of pull.
  final double maxPullPixels;

  final Duration snapDuration;
  final Duration arrivalDuration;
  final Duration flipDuration;

  /// Injected so the host can honour the platform "reduce motion" setting.
  final bool Function()? reduceMotionQuery;

  final AnimationController _settle;
  final AnimationController _arrival;
  final AnimationController _flip;

  double _pull = 0;
  double _settleFrom = 0;
  double _settleTarget = 0;
  double _arrivalFrom = 0;
  Curve _settleCurve = Curves.easeOutCubic;
  bool _dragging = false;
  bool _decisionTaken = false;
  bool _disposed = false;

  /// `-1.0 .. 1.0` — how far the cord has been dragged toward the next bead
  /// (positive) or the previous bead (negative).
  double get pull => _pull;

  bool get isDragging => _dragging;

  bool get isAnimating =>
      _settle.isAnimating || _arrival.isAnimating || _flip.isAnimating;

  /// `0 .. 1` progress of the settle-to-rest animation.
  double get snapProgress => _settle.value;

  /// `0 .. 1` progress of the 180° Sumeru turnaround. Back to `0` when idle.
  double get flipTurns => _flip.value;

  bool get isFlipping => _flip.isAnimating;

  /// True when the platform asks for reduced motion.
  bool get reduceMotion => reduceMotionQuery?.call() ?? false;

  /// The [Listenable] a `CustomPainter` should be constructed with.
  Listenable get repaint => this;

  // ---------------------------------------------------------------------------
  // Gesture handling
  // ---------------------------------------------------------------------------

  void start(DragStartDetails details) {
    if (_disposed) return;
    _settle.stop();
    _arrival.stop();
    _dragging = true;
    _decisionTaken = false;
    notifyListeners();
  }

  void update(DragUpdateDetails details) {
    if (_disposed) return;
    _dragging = true;
    final delta = maxPullPixels <= 0 ? 0.0 : details.delta.dy / maxPullPixels;
    _pull = (_pull + delta).clamp(-1.0, 1.0).toDouble();
    notifyListeners();
  }

  /// Settles the cord back to rest and reports what the gesture decided.
  DragDisposition end(DragEndDetails details) {
    if (_disposed) return DragDisposition.none;
    _dragging = false;
    var decision = DragDisposition.none;
    if (!_decisionTaken && _pull.abs() >= snapThreshold) {
      decision = _pull > 0 ? DragDisposition.advance : DragDisposition.retreat;
    }
    _decisionTaken = true;
    _settleTo(0);
    return decision;
  }

  /// Abandons the gesture without reporting an outcome.
  void cancel() {
    if (_disposed) return;
    _dragging = false;
    _settleTo(0);
  }

  // ---------------------------------------------------------------------------
  // Presentation animations driven by the caller's engine outcome
  // ---------------------------------------------------------------------------

  /// Small overshoot-and-settle after a bead actually moved.
  Future<void> playArrival() async {
    if (_disposed) return;
    _settle.stop();
    if (reduceMotion) {
      _pull = 0;
      notifyListeners();
      return;
    }
    // Always give the eye something to read, even if the drag already settled.
    _arrivalFrom = _pull <= 0.05 ? 0.22 : _pull;
    await _arrival.forward(from: 0);
    if (_disposed) return;
    _pull = 0;
    notifyListeners();
  }

  /// The 180° "Sumeru turnaround" flip, played when the mala reverses.
  Future<void> playTurnaround() async {
    if (_disposed) return;
    _flip.value = 0;
    if (reduceMotion) {
      notifyListeners();
      return;
    }
    await _flip.forward(from: 0);
    if (_disposed) return;
    _flip.value = 0;
    notifyListeners();
  }

  // ---------------------------------------------------------------------------
  // Internals
  // ---------------------------------------------------------------------------

  void _settleTo(double target) {
    _settleFrom = _pull;
    _settleTarget = target;
    _settleCurve = Curves.easeOutCubic;
    _settle.forward(from: 0);
  }

  void _onSettleTick() {
    if (_disposed) return;
    final t = _settleCurve.transform(_settle.value);
    _pull = _settleFrom + (_settleTarget - _settleFrom) * t;
    notifyListeners();
  }

  void _onArrivalTick() {
    if (_disposed) return;
    final eased = Curves.easeOutBack.transform(_arrival.value);
    _pull = _arrivalFrom * (1 - eased);
    notifyListeners();
  }

  @override
  void dispose() {
    if (_disposed) return;
    _disposed = true;
    _settle.dispose();
    _arrival.dispose();
    _flip.dispose();
    super.dispose();
  }
}
