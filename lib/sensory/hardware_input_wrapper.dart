/// Cross-platform hardware input for Korda's bead track.
///
/// Wraps the whole contemplation surface and turns physical input into bead
/// advances / retreats **without stealing focus from text fields**: the wrapper
/// is a `Focus` *ancestor*, so an inner `TextField` consumes its own keys first
/// and the wrapper only sees what nobody else wanted.
///
/// | Input                                        | Effect                  |
/// |----------------------------------------------|-------------------------|
/// | `Space`, `ArrowDown`, `PageDown`, `Enter`     | `onAdvance`             |
/// | `Backspace`, `ArrowUp`, `PageUp`              | `onRetreat`             |
/// | `M`                                           | `onMuteToggle`          |
/// | `B`                                           | `onBlackoutToggle`      |
/// | `T`                                           | `onAutoPacerToggle`     |
/// | Mouse wheel / trackpad scroll down            | `onAdvance` (debounced) |
/// | Mouse wheel / trackpad scroll up              | `onRetreat` (debounced) |
/// | Swipe down / up on the surface                | advance / retreat       |
/// | Tap on the surface                            | `onAdvance`             |
/// | Volume Up / Volume Down (Android, Linux)      | advance / retreat       |
///
/// Only `KeyDownEvent`s are honoured — key *repeats* are ignored so a held key
/// cannot flood the counter.
library;

import 'package:flutter/gestures.dart';
import 'package:flutter/services.dart';
import 'package:material_ui/material_ui.dart';

/// Full-surface input adapter. Place it directly under the app's `Scaffold`
/// body (or wrap the entire route) and drive it with the session callbacks.
class HardwareInputWrapper extends StatefulWidget {
  const HardwareInputWrapper({
    super.key,
    required this.child,
    required this.onAdvance,
    required this.onRetreat,
    this.onMuteToggle,
    this.onBlackoutToggle,
    this.onAutoPacerToggle,
    this.enabled = true,
    this.autofocus = true,
    this.tapToAdvance = true,
    this.dragThreshold = 48.0,
    this.velocityThreshold = 120.0,
    this.wheelDebounce = const Duration(milliseconds: 90),
  });

  /// The subtree to make "listening" (usually the whole session view).
  final Widget child;

  /// One bead forward.
  final VoidCallback onAdvance;

  /// One bead back.
  final VoidCallback onRetreat;

  /// `M` — toggles mute. The wrapper keeps no mute state of its own; the
  /// owner (and its audio service) is the single source of truth.
  final VoidCallback? onMuteToggle;

  /// `B` — toggles the pocket / OLED blackout overlay.
  final VoidCallback? onBlackoutToggle;

  /// `T` — toggles the timer auto-pacer.
  final VoidCallback? onAutoPacerToggle;

  /// When false the wrapper consumes nothing and calls nothing.
  final bool enabled;

  /// Requests keyboard focus on first build.
  final bool autofocus;

  /// A plain tap on the surface counts as one bead.
  final bool tapToAdvance;

  /// Vertical drag distance (logical px) that counts as a swipe.
  final double dragThreshold;

  /// Drag velocity (logical px/s) that counts as a flick.
  final double velocityThreshold;

  /// Repeat wheel signals inside this window are ignored.
  final Duration wheelDebounce;

  /// True when this wrapper intercepts hardware volume keys. Volume keys arrive
  /// through Flutter's `HardwareKeyboard` stream and are reported as handled so
  /// the platform does not also show its volume HUD.
  bool get handlesVolumeKeys => true;

  @override
  State<HardwareInputWrapper> createState() => _HardwareInputWrapperState();
}

class _HardwareInputWrapperState extends State<HardwareInputWrapper> {
  // Not `const`: `LogicalKeyboardKey` overrides `==`, so a const set of keys is
  // rejected by the analyzer. `static final` is built once per isolate.
  static final Set<LogicalKeyboardKey> _advanceKeys = <LogicalKeyboardKey>{
    LogicalKeyboardKey.space,
    LogicalKeyboardKey.arrowDown,
    LogicalKeyboardKey.pageDown,
    LogicalKeyboardKey.enter,
    LogicalKeyboardKey.numpadEnter,
  };

  static final Set<LogicalKeyboardKey> _retreatKeys = <LogicalKeyboardKey>{
    LogicalKeyboardKey.backspace,
    LogicalKeyboardKey.arrowUp,
    LogicalKeyboardKey.pageUp,
  };

  final FocusNode _focusNode = FocusNode(debugLabel: 'korda_hardware_input');
  final Stopwatch _wheelClock = Stopwatch()..start();

  int _lastWheelMs = -10000;
  double _dragDeltaY = 0;

  @override
  void dispose() {
    _focusNode.dispose();
    _wheelClock.stop();
    super.dispose();
  }

  KeyEventResult _onKey(FocusNode node, KeyEvent event) {
    if (!widget.enabled) return KeyEventResult.ignored;
    if (event is! KeyDownEvent) return KeyEventResult.ignored;

    final key = event.logicalKey;

    if (_advanceKeys.contains(key)) {
      widget.onAdvance();
      return KeyEventResult.handled;
    }
    if (_retreatKeys.contains(key)) {
      widget.onRetreat();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyM) {
      widget.onMuteToggle?.call();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyB) {
      widget.onBlackoutToggle?.call();
      return KeyEventResult.handled;
    }
    if (key == LogicalKeyboardKey.keyT) {
      widget.onAutoPacerToggle?.call();
      return KeyEventResult.handled;
    }
    if (widget.handlesVolumeKeys &&
        (key == LogicalKeyboardKey.audioVolumeUp ||
            key == LogicalKeyboardKey.audioVolumeDown)) {
      if (key == LogicalKeyboardKey.audioVolumeUp) {
        widget.onAdvance();
      } else {
        widget.onRetreat();
      }
      return KeyEventResult.handled;
    }
    return KeyEventResult.ignored;
  }

  void _onPointerSignal(PointerSignalEvent event) {
    if (!widget.enabled) return;
    if (event is! PointerScrollEvent) return;

    final now = _wheelClock.elapsedMilliseconds;
    if (now - _lastWheelMs < widget.wheelDebounce.inMilliseconds) return;
    _lastWheelMs = now;

    final dy = event.scrollDelta.dy;
    if (dy > 0) {
      widget.onAdvance();
    } else if (dy < 0) {
      widget.onRetreat();
    }
  }

  void _onVerticalDragStart(DragStartDetails _) {
    _dragDeltaY = 0;
  }

  void _onVerticalDragUpdate(DragUpdateDetails details) {
    _dragDeltaY += details.delta.dy;
  }

  void _onVerticalDragEnd(DragEndDetails details) {
    if (!widget.enabled) return;
    final delta = _dragDeltaY;
    _dragDeltaY = 0;
    final velocity = details.primaryVelocity ?? 0;

    if (delta.abs() >= widget.dragThreshold) {
      if (delta > 0) {
        widget.onAdvance();
      } else {
        widget.onRetreat();
      }
      return;
    }
    if (velocity.abs() >= widget.velocityThreshold) {
      if (velocity > 0) {
        widget.onAdvance();
      } else {
        widget.onRetreat();
      }
    }
  }

  @override
  Widget build(BuildContext context) {
    return Focus(
      focusNode: _focusNode,
      autofocus: widget.autofocus,
      onKeyEvent: _onKey,
      child: Listener(
        behavior: HitTestBehavior.translucent,
        onPointerSignal: _onPointerSignal,
        child: GestureDetector(
          behavior: HitTestBehavior.translucent,
          onVerticalDragStart: _onVerticalDragStart,
          onVerticalDragUpdate: _onVerticalDragUpdate,
          onVerticalDragEnd: _onVerticalDragEnd,
          onTap: widget.enabled && widget.tapToAdvance
              ? widget.onAdvance
              : null,
          child: widget.child,
        ),
      ),
    );
  }
}
