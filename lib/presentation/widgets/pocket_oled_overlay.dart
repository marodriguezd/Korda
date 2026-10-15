/// Pocket / OLED blackout mode.
///
/// Turns ~98% of the screen pure `#000000` (real black pixels on an OLED panel
/// draw no power and cannot light a dark room), locks the navigation controls
/// behind an [IgnorePointer] so a palm cannot fire them, and shows only a dim
/// 15 %-opacity bead counter and short mantra line.
///
/// Exit gesture: **double tap, then keep holding** (see [_ExitGesture]).
library;

import 'dart:async';

import 'package:flutter/material.dart';

/// Wraps [child] and, when [enabled], blacks the screen out for eyes-free use.
class PocketOledOverlay extends StatefulWidget {
  const PocketOledOverlay({
    super.key,
    required this.enabled,
    required this.beadLabel,
    required this.headline,
    required this.onExit,
    required this.child,
    this.glowColor = const Color(0xFFFFFFFF),
  });

  /// When false the overlay is invisible and [child] behaves normally.
  final bool enabled;

  /// e.g. `42 / 108`.
  final String beadLabel;

  /// The current mantra / prayer, kept short — this is the only thing visible.
  final String headline;

  /// Fired by the double-tap-and-hold exit gesture.
  final VoidCallback onExit;

  /// The normal session view underneath.
  final Widget child;

  /// Dim accent used for the counter; keep it close to white for OLED sanity.
  final Color glowColor;

  @override
  State<PocketOledOverlay> createState() => _PocketOledOverlayState();
}

class _PocketOledOverlayState extends State<PocketOledOverlay> {
  /// Opacity of the blackout scrim: 0.98 keeps a hairline of the app visible
  /// while still reading as absolute black.
  static const double _scrimOpacity = 0.98;

  /// Opacity of the retained counter text.
  static const double _textOpacity = 0.15;

  @override
  Widget build(BuildContext context) {
    return Stack(
      fit: StackFit.expand,
      children: <Widget>[
        // The real UI stays mounted so the timer, VAD and audio keep running,
        // but it can neither be seen nor touched.
        IgnorePointer(
          ignoring: widget.enabled,
          child: AnimatedOpacity(
            opacity: widget.enabled ? 0 : 1,
            duration: const Duration(milliseconds: 260),
            child: widget.child,
          ),
        ),
        if (widget.enabled)
          _ExitGesture(
            onExit: widget.onExit,
            child: ColoredBox(
              color: Colors.black.withValues(alpha: _scrimOpacity),
              child: Center(
                child: Column(
                  mainAxisSize: MainAxisSize.min,
                  children: <Widget>[
                    Opacity(
                      opacity: _textOpacity,
                      child: Text(
                        widget.beadLabel,
                        style: const TextStyle(
                          color: Colors.white,
                          fontSize: 64,
                          fontWeight: FontWeight.w200,
                          letterSpacing: 2,
                          decoration: TextDecoration.none,
                        ),
                      ),
                    ),
                    const SizedBox(height: 14),
                    Opacity(
                      opacity: _textOpacity,
                      child: Padding(
                        padding: const EdgeInsets.symmetric(horizontal: 48),
                        child: Text(
                          widget.headline,
                          textAlign: TextAlign.center,
                          maxLines: 2,
                          overflow: TextOverflow.ellipsis,
                          style: const TextStyle(
                            color: Colors.white,
                            fontSize: 17,
                            height: 1.4,
                            decoration: TextDecoration.none,
                          ),
                        ),
                      ),
                    ),
                  ],
                ),
              ),
            ),
          ),
      ],
    );
  }
}

/// Recognises *double tap, then hold*: two taps within [_tapWindow], the second
/// one held for [_holdDuration], fires [onExit].
class _ExitGesture extends StatefulWidget {
  const _ExitGesture({required this.onExit, required this.child});

  final VoidCallback onExit;
  final Widget child;

  @override
  State<_ExitGesture> createState() => _ExitGestureState();
}

class _ExitGestureState extends State<_ExitGesture> {
  static const Duration _tapWindow = Duration(milliseconds: 420);
  static const Duration _holdDuration = Duration(milliseconds: 650);

  DateTime? _lastTapUp;
  Timer? _holdTimer;

  void _onPointerDown(PointerDownEvent event) {
    final last = _lastTapUp;
    if (last == null) return;
    // Only the second tap of a double tap arms the exit hold.
    if (DateTime.now().difference(last) > _tapWindow) return;

    _holdTimer?.cancel();
    _holdTimer = Timer(_holdDuration, () {
      // Still armed: the finger never came up.
      if (!mounted || _holdTimer == null) return;
      widget.onExit();
    });
  }

  void _onPointerUp(PointerUpEvent event) {
    _holdTimer?.cancel();
    _holdTimer = null;
    _lastTapUp = DateTime.now();
  }

  void _onPointerCancel(PointerCancelEvent event) {
    _holdTimer?.cancel();
    _holdTimer = null;
  }

  @override
  void dispose() {
    _holdTimer?.cancel();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return Listener(
      behavior: HitTestBehavior.opaque,
      onPointerDown: _onPointerDown,
      onPointerUp: _onPointerUp,
      onPointerCancel: _onPointerCancel,
      child: widget.child,
    );
  }
}
