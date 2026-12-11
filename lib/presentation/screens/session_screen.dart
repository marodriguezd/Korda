/// The main contemplation view.
///
/// Adaptive: on desktop/landscape a split view (text reader | bead track +
/// topology mini-map); on mobile portrait an ergonomic vertical stack.
///
/// Every input path — finger, mouse wheel, keyboard, hardware volume keys and
/// the offline voice cadence detector — funnels through
/// [SessionNotifier.advance], so counting, persistence, audio and goal
/// crediting can never disagree with each other.
library;

import 'dart:async';

import 'package:flutter/material.dart';
import 'package:flutter_riverpod/flutter_riverpod.dart';
import 'package:korda/canvas/bead_physics_controller.dart';
import 'package:korda/canvas/foreground_bead_painter.dart';
import 'package:korda/canvas/minimap_topology_painter.dart';
import 'package:korda/domain/models/bead_node.dart';
import 'package:korda/domain/models/instrument_template.dart';
import 'package:korda/domain/models/prayer_text.dart';
import 'package:korda/domain/models/session_state.dart';
import 'package:korda/presentation/providers/app_providers.dart';
import 'package:korda/presentation/widgets/pocket_oled_overlay.dart';
import 'package:korda/presentation/widgets/text_layer_reader.dart';
import 'package:korda/sensory/hardware_input_wrapper.dart';
import 'package:korda/sensory/voice_cadence_detector.dart';
import 'package:korda/theme/chameleon_theme.dart';
import 'package:korda/theme/localization_strings.dart';

/// Breakpoint below which the layout stacks vertically.
const double _kSplitBreakpoint = 900;

/// The full-screen bead counting surface.
class SessionScreen extends ConsumerStatefulWidget {
  const SessionScreen({super.key});

  @override
  ConsumerState<SessionScreen> createState() => _SessionScreenState();
}

class _SessionScreenState extends ConsumerState<SessionScreen>
    with TickerProviderStateMixin {
  late final BeadPhysicsController _physics;
  late final AnimationController _pulse;

  Timer? _clock;
  Timer? _pacer;

  /// Resolved once in [initState] so [dispose] can stop the detector without
  /// touching `ref`, which is illegal once the widget has been deactivated.
  late final VoiceCadenceDetector _cadence;
  bool _muted = false;
  bool _cadenceSimulated = false;
  bool _completionDismissed = false;

  @override
  void initState() {
    super.initState();
    _physics = BeadPhysicsController(
      vsync: this,
      reduceMotionQuery: () {
        final media = MediaQuery.maybeOf(context);
        return media?.disableAnimations ?? false;
      },
    );
    _pulse = AnimationController(
      vsync: this,
      duration: const Duration(milliseconds: 1600),
    )..repeat(reverse: true);
    _cadence = ref.read(voiceCadenceDetectorProvider);

    // Resume the session that was in flight, if the screen was opened cold.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      unawaited(_bootstrap());
    });
  }

  Future<void> _bootstrap() async {
    final notifier = ref.read(sessionProvider.notifier);
    if (!notifier.isActive) {
      await notifier.restore();
    }
    if (!mounted) return;
    _clock = Timer.periodic(const Duration(seconds: 1), (_) {
      ref.read(sessionProvider.notifier).refreshElapsed();
    });
    _syncAutoPacer();
    _syncVoiceCadence();
  }

  @override
  void dispose() {
    _clock?.cancel();
    _pacer?.cancel();
    // Stop listening but do NOT dispose: the provider owns the detector's
    // lifetime, so a re-entered screen gets a live instance back.
    unawaited(_cadence.detachSource());
    _cadence.stop();
    _physics.dispose();
    _pulse.dispose();
    super.dispose();
  }

  // ---------------------------------------------------------------------------
  // Input
  // ---------------------------------------------------------------------------

  Future<void> _advance() async {
    final transition = await ref.read(sessionProvider.notifier).advance();
    if (transition == null || !mounted) return;
    if (transition.isTurnaround) {
      await _physics.playTurnaround();
    } else if (transition.didAdvance) {
      await _physics.playArrival();
    }
  }

  Future<void> _stepBack() async {
    final transition = await ref.read(sessionProvider.notifier).stepBack();
    if (transition == null || !mounted) return;
    if (transition.isTurnaround || transition.didRetreat) {
      await _physics.playArrival();
    }
  }

  Future<void> _toggleMute() async {
    final sensory = ref.read(sensoryFeedbackProvider);
    await sensory.toggleMute();
    if (!mounted) return;
    setState(() => _muted = sensory.isMuted);
  }

  void _togglePocket() {
    final notifier = ref.read(settingsProvider.notifier);
    unawaited(notifier.togglePocketMode());
  }

  void _syncAutoPacer() {
    _pacer?.cancel();
    _pacer = null;
    final settings = ref.read(settingsProvider);
    if (!settings.autoPacerEnabled) return;
    _pacer = Timer.periodic(
      Duration(seconds: settings.autoPacerSeconds),
      (_) => unawaited(_advance()),
    );
  }

  void _syncVoiceCadence() {
    final enabled = ref.read(settingsProvider).voiceCadenceEnabled;
    if (!enabled) {
      _cadence.stop();
      if (_cadenceSimulated) {
        unawaited(_cadence.detachSource());
        _cadenceSimulated = false;
      }
      return;
    }
    _cadence.start();
    if (!_cadence.hasSource) {
      // No microphone plugin is bundled: the deterministic cadence simulator
      // stands in so the feature stays calibratable and testable on every
      // platform (the spec's "Cadence Simulator / Mic Stream Adapter").
      _cadence.attachSource(CadenceSimulator().source);
      _cadenceSimulated = true;
    }
  }

  // ---------------------------------------------------------------------------
  // Build
  // ---------------------------------------------------------------------------

  @override
  Widget build(BuildContext context) {
    final snapshot = ref.watch(sessionProvider);
    final strings = ref.watch(stringsProvider);
    final settings = ref.watch(settingsProvider);
    final profile = ref.watch(chameleonProfileProvider);

    // Keep the external toggles in sync without rebuilding on every beat.
    ref.listen<bool>(
      settingsProvider.select((s) => s.autoPacerEnabled),
      (_, _) => _syncAutoPacer(),
    );
    ref.listen<int>(
      settingsProvider.select((s) => s.autoPacerSeconds),
      (_, _) => _syncAutoPacer(),
    );
    ref.listen<bool>(
      settingsProvider.select((s) => s.voiceCadenceEnabled),
      (_, _) => _syncVoiceCadence(),
    );

    if (snapshot == null) {
      return _EmptySession(
        strings: strings,
        profile: profile,
        onBack: () => Navigator.of(context).maybePop(),
      );
    }

    final content = ref
        .watch(prayerCatalogProvider)
        .valueOrNull?[snapshot.prayerContentId];
    final engine = ref.watch(sequenceEngineProvider);
    final roundLength = engine.roundLength(snapshot.template);
    final elapsed = engine.beadsElapsedInRound(
      snapshot.template,
      snapshot.state,
    );
    final totalBeads = snapshot.template.nodeCount - 1;
    final palette = ref.watch(beadPaletteProvider(snapshot.template.material));

    final body = LayoutBuilder(
      builder: (context, constraints) {
        final wide = constraints.maxWidth >= _kSplitBreakpoint;
        final reader = _ReaderPanel(
          template: snapshot.template,
          state: snapshot.state,
          content: content,
          compact: !wide,
        );
        final track = _TrackPanel(
          template: snapshot.template,
          state: snapshot.state,
          palette: palette,
          physics: _physics,
          pulse: _pulse,
          roundProgress: engine.roundProgress(
            snapshot.template,
            snapshot.state,
          ),
          onTap: _advance,
          onDragEnd: (disposition) {
            switch (disposition) {
              case DragDisposition.advance:
                unawaited(_advance());
              case DragDisposition.retreat:
                unawaited(_stepBack());
              case DragDisposition.none:
                break;
            }
          },
        );

        if (wide) {
          return Row(
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: <Widget>[
              Expanded(flex: 3, child: reader),
              VerticalDivider(width: 1, color: profile.divider),
              Expanded(flex: 2, child: track),
            ],
          );
        }
        return Column(
          crossAxisAlignment: CrossAxisAlignment.stretch,
          children: <Widget>[
            SizedBox(height: constraints.maxHeight * 0.30, child: track),
            Divider(height: 1, color: profile.divider),
            Expanded(child: reader),
          ],
        );
      },
    );

    return Scaffold(
      appBar: AppBar(
        title: Text(
          snapshot.template.name.resolve(settings.languageCode),
          overflow: TextOverflow.ellipsis,
        ),
        actions: <Widget>[
          IconButton(
            tooltip: _muted ? strings.unmute : strings.mute,
            icon: Icon(_muted ? Icons.volume_off : Icons.volume_up),
            onPressed: _toggleMute,
          ),
          IconButton(
            tooltip: strings.pocketMode,
            icon: const Icon(Icons.dark_mode_outlined),
            onPressed: _togglePocket,
          ),
          IconButton(
            tooltip: strings.endSession,
            icon: const Icon(Icons.stop_circle_outlined),
            onPressed: () async {
              await ref.read(sessionProvider.notifier).end();
              if (context.mounted) Navigator.of(context).maybePop();
            },
          ),
        ],
      ),
      body: HardwareInputWrapper(
        onAdvance: () => unawaited(_advance()),
        onRetreat: () => unawaited(_stepBack()),
        onMuteToggle: (muted) => setState(() => _muted = muted),
        onBlackoutToggle: _togglePocket,
        onAutoPacerToggle: () => unawaited(
          ref
              .read(settingsProvider.notifier)
              .setAutoPacerEnabled(
                !ref.read(settingsProvider).autoPacerEnabled,
              ),
        ),
        // The bead track owns taps; hardware keys, wheel and the full-screen
        // swipe stay here so an eyes-free swipe works from anywhere.
        tapToAdvance: false,
        child: PocketOledOverlay(
          enabled: settings.pocketMode,
          beadLabel: '$elapsed / $roundLength',
          headline:
              content?.title.resolve(settings.languageCode) ??
              snapshot.template.name.resolve(settings.languageCode),
          onExit: _togglePocket,
          child: Column(
            children: <Widget>[
              _StatusStrip(
                state: snapshot.state,
                strings: strings,
                roundLength: roundLength,
                elapsed: elapsed,
                totalBeads: totalBeads,
              ),
              if (!_completionDismissed && snapshot.state.isCompleted)
                _CompletionBanner(
                  strings: strings,
                  profile: profile,
                  onDone: () => setState(() => _completionDismissed = true),
                ),
              Expanded(child: body),
              _ControlBar(
                strings: strings,
                settings: settings,
                simulatedCadence: _cadenceSimulated,
                phase: ref.watch(voiceCadenceDetectorProvider).phase,
                onAdvance: () => unawaited(_advance()),
                onRetreat: () => unawaited(_stepBack()),
                onVoiceCadence: (value) => unawaited(
                  ref
                      .read(settingsProvider.notifier)
                      .setVoiceCadenceEnabled(value),
                ),
                onAutoPacer: (value) => unawaited(
                  ref
                      .read(settingsProvider.notifier)
                      .setAutoPacerEnabled(value),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

// -----------------------------------------------------------------------------
// Panels
// -----------------------------------------------------------------------------

/// Left/top panel: the layered prayer text, section heading and meditation note.
class _ReaderPanel extends StatelessWidget {
  const _ReaderPanel({
    required this.template,
    required this.state,
    required this.content,
    required this.compact,
  });

  final InstrumentTemplate template;
  final SessionState state;
  final PrayerContent? content;

  /// Tightens typography and spacing for the narrow, portrait stack.
  final bool compact;

  @override
  Widget build(BuildContext context) {
    final node = template.nodeAt(state.currentNodeIndex);
    return SingleChildScrollView(
      padding: EdgeInsets.fromLTRB(
        compact ? 14 : 18,
        14,
        compact ? 14 : 18,
        24,
      ),
      child: TextLayerReader(
        content: content,
        sectionTitle: node?.sectionTitle,
        compact: compact,
      ),
    );
  }
}

/// Right/bottom panel: the bead cord, focal reticle and topology mini-map.
class _TrackPanel extends StatelessWidget {
  const _TrackPanel({
    required this.template,
    required this.state,
    required this.palette,
    required this.physics,
    required this.pulse,
    required this.roundProgress,
    required this.onTap,
    required this.onDragEnd,
  });

  final InstrumentTemplate template;
  final SessionState state;
  final BeadPalette palette;
  final BeadPhysicsController physics;
  final Animation<double> pulse;
  final double roundProgress;
  final Future<void> Function() onTap;
  final void Function(DragDisposition) onDragEnd;

  @override
  Widget build(BuildContext context) {
    final profile = context.chameleon;

    return Padding(
      padding: const EdgeInsets.all(12),
      child: Column(
        children: <Widget>[
          SizedBox(
            height: 118,
            child: AnimatedBuilder(
              animation: pulse,
              builder: (context, _) => CustomPaint(
                painter: MinimapTopologyPainter(
                  template: template,
                  session: state,
                  palette: palette,
                  pulse: pulse.value,
                  reversedDirection: state.isReversedDirection,
                ),
                child: const SizedBox.expand(),
              ),
            ),
          ),
          const SizedBox(height: 6),
          LinearProgressIndicator(
            value: roundProgress,
            minHeight: 3,
            backgroundColor: profile.surfaceVariant,
            color: profile.glow,
          ),
          const SizedBox(height: 8),
          Expanded(
            child: GestureDetector(
              behavior: HitTestBehavior.opaque,
              onTap: () => unawaited(onTap()),
              onVerticalDragStart: physics.start,
              onVerticalDragUpdate: physics.update,
              onVerticalDragEnd: (details) => onDragEnd(physics.end(details)),
              onVerticalDragCancel: physics.cancel,
              child: AnimatedBuilder(
                animation: physics.repaint,
                builder: (context, _) => CustomPaint(
                  painter: ForegroundBeadPainter(
                    template: template,
                    currentNodeIndex: state.currentNodeIndex,
                    palette: palette,
                    pull: physics.pull,
                    flipTurns: physics.flipTurns,
                    reversedDirection: state.isReversedDirection,
                    beadNumberLabel: (node) =>
                        node.nodeType == BeadNodeType.standardBead
                        ? '${node.beadNumberInSubSection}'
                        : '',
                    repaint: physics.repaint,
                  ),
                  child: const SizedBox.expand(),
                ),
              ),
            ),
          ),
        ],
      ),
    );
  }
}

/// Round / bead / elapsed read-out with the live cadence.
class _StatusStrip extends StatelessWidget {
  const _StatusStrip({
    required this.state,
    required this.strings,
    required this.roundLength,
    required this.elapsed,
    required this.totalBeads,
  });

  final SessionState state;
  final AppStrings strings;
  final int roundLength;
  final int elapsed;
  final int totalBeads;

  @override
  Widget build(BuildContext context) {
    final minutes = state.elapsedSeconds ~/ 60;
    final seconds = state.elapsedSeconds % 60;
    final clock = '$minutes:${seconds.toString().padLeft(2, '0')}';

    return Padding(
      padding: const EdgeInsets.fromLTRB(16, 10, 16, 4),
      child: Wrap(
        spacing: 10,
        runSpacing: 6,
        crossAxisAlignment: WrapCrossAlignment.center,
        children: <Widget>[
          _Pill(
            icon: state.isReversedDirection
                ? Icons.swap_vert_circle_outlined
                : Icons.loop,
            label: strings.roundLabel(state.currentRound),
          ),
          _Pill(
            icon: Icons.circle_outlined,
            label: strings.beadOfLabel(elapsed, roundLength),
            emphasis: true,
          ),
          _Pill(icon: Icons.timer_outlined, label: clock),
          _Pill(
            icon: Icons.check_circle_outline,
            label: strings.goalProgressLabel(
              state.totalBeadsInSession,
              totalBeads,
            ),
          ),
          if (state.isReversedDirection)
            const _Pill(icon: Icons.replay, label: '↺'),
        ],
      ),
    );
  }
}

class _Pill extends StatelessWidget {
  const _Pill({required this.icon, required this.label, this.emphasis = false});

  final IconData icon;
  final String label;
  final bool emphasis;

  @override
  Widget build(BuildContext context) {
    final profile = context.chameleon;
    return Container(
      padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
      decoration: BoxDecoration(
        color: emphasis
            ? profile.primary.withValues(alpha: 0.16)
            : profile.surfaceVariant.withValues(alpha: 0.5),
        borderRadius: BorderRadius.circular(20),
        border: Border.all(
          color: emphasis ? profile.primary : profile.divider,
          width: 0.7,
        ),
      ),
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: <Widget>[
          Icon(
            icon,
            size: 14,
            color: emphasis ? profile.primary : profile.onSurfaceMuted,
          ),
          const SizedBox(width: 5),
          Text(
            label,
            style: Theme.of(context).textTheme.labelMedium?.copyWith(
              fontWeight: emphasis ? FontWeight.w700 : FontWeight.w500,
            ),
          ),
        ],
      ),
    );
  }
}

/// Bottom bar: step back / advance, VAD switch, auto-pacer switch.
class _ControlBar extends StatelessWidget {
  const _ControlBar({
    required this.strings,
    required this.settings,
    required this.simulatedCadence,
    required this.phase,
    required this.onAdvance,
    required this.onRetreat,
    required this.onVoiceCadence,
    required this.onAutoPacer,
  });

  final AppStrings strings;
  final SettingsState settings;
  final bool simulatedCadence;
  final VadPhase phase;
  final VoidCallback onAdvance;
  final VoidCallback onRetreat;
  final ValueChanged<bool> onVoiceCadence;
  final ValueChanged<bool> onAutoPacer;

  @override
  Widget build(BuildContext context) {
    final profile = context.chameleon;
    return Material(
      color: profile.surface.withValues(alpha: 0.6),
      child: Padding(
        padding: const EdgeInsets.fromLTRB(12, 8, 12, 10),
        child: Column(
          mainAxisSize: MainAxisSize.min,
          children: <Widget>[
            Wrap(
              spacing: 8,
              runSpacing: 4,
              alignment: WrapAlignment.center,
              crossAxisAlignment: WrapCrossAlignment.center,
              children: <Widget>[
                FilterChip(
                  avatar: Icon(
                    Icons.mic_none,
                    size: 16,
                    color: settings.voiceCadenceEnabled
                        ? profile.primary
                        : null,
                  ),
                  label: Text(
                    simulatedCadence
                        ? '${strings.voiceCadence} · ${_simLabel(context)}'
                        : strings.voiceCadence,
                  ),
                  selected: settings.voiceCadenceEnabled,
                  onSelected: onVoiceCadence,
                  visualDensity: VisualDensity.compact,
                ),
                FilterChip(
                  avatar: const Icon(Icons.timer_outlined, size: 16),
                  label: Text(
                    '${strings.autoPacer} · ${settings.autoPacerSeconds}s',
                  ),
                  selected: settings.autoPacerEnabled,
                  onSelected: onAutoPacer,
                  visualDensity: VisualDensity.compact,
                ),
                if (settings.voiceCadenceEnabled)
                  _Pill(icon: Icons.graphic_eq, label: phase.name),
              ],
            ),
            const SizedBox(height: 6),
            Row(
              children: <Widget>[
                IconButton.filledTonal(
                  tooltip: strings.stepBack,
                  onPressed: onRetreat,
                  icon: const Icon(Icons.keyboard_arrow_up),
                ),
                const SizedBox(width: 10),
                Expanded(
                  child: FilledButton.icon(
                    onPressed: onAdvance,
                    icon: const Icon(Icons.add),
                    label: Text(strings.advance),
                    style: FilledButton.styleFrom(
                      minimumSize: const Size.fromHeight(48),
                    ),
                  ),
                ),
              ],
            ),
          ],
        ),
      ),
    );
  }

  String _simLabel(BuildContext context) =>
      Localizations.maybeLocaleOf(context)?.languageCode == 'es'
      ? 'simulador'
      : 'simulator';
}

/// Shown when a linear instrument reaches its closing node.
class _CompletionBanner extends StatelessWidget {
  const _CompletionBanner({
    required this.strings,
    required this.profile,
    required this.onDone,
  });

  final AppStrings strings;
  final ChameleonProfile profile;
  final VoidCallback onDone;

  @override
  Widget build(BuildContext context) {
    return Container(
      width: double.infinity,
      margin: const EdgeInsets.fromLTRB(16, 6, 16, 6),
      padding: const EdgeInsets.fromLTRB(14, 10, 8, 10),
      decoration: BoxDecoration(
        color: profile.gold.withValues(alpha: 0.15),
        borderRadius: BorderRadius.circular(12),
        border: Border.all(color: profile.gold, width: 0.8),
      ),
      child: Row(
        children: <Widget>[
          Icon(Icons.check_circle, color: profile.gold, size: 18),
          const SizedBox(width: 8),
          Expanded(child: Text(strings.sessionComplete)),
          TextButton(onPressed: onDone, child: Text(strings.cancel)),
        ],
      ),
    );
  }
}

/// Shown when there is no session to display.
class _EmptySession extends StatelessWidget {
  const _EmptySession({
    required this.strings,
    required this.profile,
    required this.onBack,
  });

  final AppStrings strings;
  final ChameleonProfile profile;
  final VoidCallback onBack;

  @override
  Widget build(BuildContext context) {
    return Scaffold(
      appBar: AppBar(title: Text(strings.sessionTitle)),
      body: Center(
        child: Padding(
          padding: const EdgeInsets.all(32),
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Icon(Icons.spa_outlined, size: 44, color: profile.onSurfaceMuted),
              const SizedBox(height: 16),
              Text(
                strings.emptyCatalog,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.titleMedium,
              ),
              const SizedBox(height: 8),
              Text(
                strings.catalogSubtitle,
                textAlign: TextAlign.center,
                style: Theme.of(context).textTheme.bodyMedium
                    ?.copyWith(color: profile.onSurfaceMuted),
              ),
              const SizedBox(height: 20),
              FilledButton(
                onPressed: onBack,
                child: Text(strings.catalogTitle),
              ),
            ],
          ),
        ),
      ),
    );
  }
}
