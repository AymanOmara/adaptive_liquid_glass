import 'dart:async';

import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import '../core/effective_glass_mode.dart';
import '../core/glass_brightness.dart';
import '../core/glass_constants.dart';
import '../core/glass_ios27.dart';
import '../core/glass_render_mode.dart';
import '../core/liquid_glass_theme.dart';
import '../core/liquid_glass_theme_data.dart';
import '../core/render_mode_resolver.dart';
import '../core/shape_border.dart';
import '../foreground/foreground_brightness.dart';
import '../foreground/glass_backdrop_source.dart';
import '../foreground/glass_backdrop_sources.dart';
import '../foreground/glass_foreground.dart';
import '../foreground/sampled_foreground.dart';
import '../layer/glass_layer_anchor.dart';
import '../native/native_glass_layer.dart';
import '../native/shader_glass_keep_out.dart';
import '../navigation/nav_bar_glass.dart';
import '../platform/glass_platform.dart';
import '../shader/glass_backdrop.dart';
import '../shader/glass_backdrop_config.dart';
import '../shader/glass_program.dart';
import '../shader/raster_snapshot_gate.dart';
import '../shader/shader_glass_budget.dart';
import 'glass_group_scope.dart';
import 'glass_member_rendering.dart';
import 'glass_morph_controller.dart';
import 'glass_registry.dart';
import 'scroll_chain.dart';

/// Merges nearby `LiquidGlass` descendants into one shape, like SwiftUI's
/// `GlassEffectContainer(spacing:)`.
///
/// Members are drawn in one pass, sample the same backdrop, and can morph
/// into each other by `glassId`. Shapes closer than [spacing] blend; with
/// the default of 0 only touching shapes do, so a row of separate buttons
/// stays separate. Set [spacing] to at least the gap between members to
/// make them flow together as they near.
///
/// ```dart
/// GlassGroup(
///   spacing: 16, // >= the 12 px gap: the buttons blend
///   child: Row(
///     mainAxisSize: MainAxisSize.min,
///     spacing: 12,
///     children: [
///       const Icon(Icons.edit).glassEffect(padding: const EdgeInsets.all(14)),
///       const Icon(Icons.share).glassEffect(padding: const EdgeInsets.all(14)),
///     ],
///   ),
/// )
/// ```
///
/// Inside a group, the group's [mode] wins over members' modes.
class GlassGroup extends StatefulWidget {
  /// Creates a group.
  const GlassGroup({
    super.key,
    this.spacing = 0,
    this.mode,
    required this.child,
  });

  /// Shapes closer than this (logical px) blend together; 0 (the default)
  /// blends only shapes that touch.
  final double spacing;

  /// Rendering mode; defaults to the theme's.
  final GlassRenderMode? mode;

  /// Content containing `LiquidGlass` widgets.
  final Widget child;

  @override
  State<GlassGroup> createState() => _GlassGroupState();
}

/// Marks [child] as the group a `LiquidGlass` made for itself, which a
/// `GlassBatch` may draw. Internal.
class ImplicitGlassGroup extends InheritedWidget {
  /// Marks [child].
  const ImplicitGlassGroup({super.key, required GlassGroup super.child});

  /// Whether [group], built at [context], is the marked group.
  static bool marks(BuildContext context, GlassGroup group) => identical(
    context.getInheritedWidgetOfExactType<ImplicitGlassGroup>()?.child,
    group,
  );

  @override
  bool updateShouldNotify(ImplicitGlassGroup oldWidget) => false;
}

class _GlassGroupState extends State<GlassGroup> with TickerProviderStateMixin {
  final GlassRegistry _registry = GlassRegistry();
  final List<Listenable> _motion = [];

  /// Moves the content between the render paths' trees with its state.
  final GlobalKey _contentKey = GlobalKey(debugLabel: 'GlassGroup content');
  bool _settled = false;

  /// The rendering of the last build.
  GlassMemberRendering? _rendering;

  /// False between deactivate and activate/dispose: ancestor and render
  /// object lookups are not allowed then, and no ghost should start.
  bool _active = true;

  /// This group's place in the Android shader budget, while it wants the
  /// shader there.
  ShaderGlassTicket? _budgetTicket;

  /// The ancestor SnapshotWidget while it paints the page itself (a Zoom
  /// page transition's), during which the glass leaves the shared layer.
  late final GlassSnapshotWatch _snapshot = GlassSnapshotWatch(() {
    if (mounted && _active) setState(() {});
  });

  Timer? _sampler;
  Brightness? _sampled;
  Brightness? _pending;
  bool _sampling = false;

  late final GlassMorphController _morph = GlassMorphController(
    vsync: this,
    registry: _registry,
    // The group's first render object: the backdrop (or the native layer's
    // stack) when members register with it, so morph rects share the
    // renderer's local space.
    groupBox: () => _active ? context.findRenderObject() as RenderBox? : null,
    motion: () => _active
        ? context
                  .findAncestorWidgetOfExactType<LiquidGlassTheme>()
                  ?.data
                  .constants
                  .motion ??
              GlassConstants.standard.motion
        : GlassConstants.standard.motion,
  );

  @override
  void initState() {
    super.initState();
    _morph; // install the registry hooks before members register
    GlassPlatform.instance.ensureStarted();
    GlassPlatform.instance.environment.addListener(_onEnvironment);
    GlassBackdropSources.instance.revision.addListener(_onSources);
    ShaderGlassKeepOut.instance.addListener(_onKeepOut);
    SchedulerBinding.instance.addPostFrameCallback((_) {
      if (!mounted) return;
      _morph.markSettled();
      setState(() => _settled = true);
    });
  }

  @override
  void activate() {
    super.activate();
    _active = true;
  }

  @override
  void deactivate() {
    _active = false;
    super.deactivate();
  }

  void _onEnvironment() => setState(() {});

  /// Whether a native view here would cover another group's shader glass,
  /// greying it (see [nativeGlassWouldCover] and
  /// [shaderGlassFloatsOverScroll]). Geometry is only known once laid out,
  /// so this is last frame's answer: a group that lands over shader glass
  /// draws native for one frame, then shader.
  bool _covers = false;
  bool _keepOutScheduled = false;

  /// Whether [_covers] was measured. Until then a group in a scroll view
  /// creates no native view, which could grey a bar floating over it.
  bool _measured = false;

  /// Set once shader glass floated over a scroll view around the group. It
  /// stays, so a bar that hides and shows again (or a page that is covered
  /// and comes back) doesn't make every group create its view again.
  bool _underFloating = false;

  /// Whether the last build asked for native glass; other groups measure
  /// nothing.
  bool _wantsNative = false;

  /// The scroll view the group was last in.
  ScrollableState? _scrollable;

  /// Forgets what was measured, which no longer holds.
  void _forgetKeepOut() => _covers = _measured = _underFloating = false;

  /// Re-measures after the frame: a group that moves (a route) over shader
  /// glass changes no keep-out rect, so nothing notifies us.
  void _scheduleKeepOut() {
    if (_keepOutScheduled) return;
    _keepOutScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _keepOutScheduled = false;
      _onKeepOut();
    });
  }

  void _onKeepOut() {
    if (!mounted || !_active || !_wantsNative || _underFloating) return;
    _underFloating = shaderGlassFloatsOverScroll(context);
    final next =
        _underFloating ||
        nativeGlassWouldCover(
          context.findRenderObject() as RenderBox?,
          context: context,
        );
    if (next == _covers && _measured) return;
    // Only a native group in a scroll view waits for the first measure.
    final waits =
        !_measured &&
        _rendering == GlassMemberRendering.native &&
        Scrollable.maybeOf(context) != null;
    _measured = true;
    if (next != _covers || waits) setState(() => _covers = next);
  }

  void _onSources() {
    void rebuild() {
      if (mounted && _active) setState(() {});
    }

    // Sources register from initState, i.e. during build: defer then.
    if (SchedulerBinding.instance.schedulerPhase ==
        SchedulerPhase.persistentCallbacks) {
      SchedulerBinding.instance.addPostFrameCallback((_) => rebuild());
    } else {
      rebuild();
    }
  }

  void _updateSampler(GlassMemberRendering rendering) {
    final want =
        rendering.drawnByGroup &&
        GlassBackdropSources.instance.boundaries.isNotEmpty;
    if (want && _sampler == null) {
      _sampler = Timer.periodic(
        const Duration(milliseconds: 250),
        (_) => _sample(),
      );
    } else if (!want) {
      _sampler?.cancel();
      _sampler = null;
      _sampled = null;
      _pending = null;
    }
  }

  Future<void> _sample() async {
    if (_sampling || !mounted || !_active) return;
    // The sample is a raster snapshot (see RasterSnapshotGate).
    if (!RasterSnapshotGate.instance.isOpen) return;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.attached || !box.hasSize) return;
    _sampling = true;
    final sampler = _sampler;
    try {
      final region = MatrixUtils.transformRect(
        box.getTransformTo(null),
        Offset.zero & box.size,
      );
      // Before the first sample the labels follow the appearance; the
      // hysteresis starts from it, so a backdrop near middle grey keeps
      // them (as iOS 26.4's tab bar does over a mid-grey photo) whatever
      // was on screen at the first sample (an image still decoding).
      final shown = _sampled ?? GlassForeground.backgroundBrightnessOf(context);
      for (final b in GlassBackdropSources.instance.boundaries) {
        final l = await sampleLuminance(b, region);
        // Sampling stopped meanwhile: the source may be gone.
        if (!identical(sampler, _sampler)) return;
        if (l == null) continue;
        final next = foregroundBrightnessFor(l, current: shown);
        // A flip needs two samples in a row: content scrolling past would
        // otherwise flip the labels back and forth.
        if (next == _sampled) {
          _pending = null;
        } else if (_pending != next) {
          _pending = _sampled == null ? null : next;
          if (_sampled == null && mounted) setState(() => _sampled = next);
        } else if (mounted) {
          _pending = null;
          setState(() => _sampled = next);
        }
        break;
      }
    } finally {
      _sampling = false;
    }
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    final scrollable = Scrollable.maybeOf(context);
    if (!identical(scrollable, _scrollable)) {
      // Moved out of its scroll view, or into another.
      _scrollable = scrollable;
      _forgetKeepOut();
    }
    _subscribeMotion();
  }

  /// Repaint when an ancestor scrolls or the route animates: the shader
  /// samples screen-space pixels, and those ancestors move us without
  /// repainting us.
  void _subscribeMotion() {
    for (final l in _motion) {
      l.removeListener(_registry.markNeedsPaint);
    }
    _motion
      ..clear()
      ..addAll(enclosingScrollPositions(context));
    final route = ModalRoute.of(context);
    if (route != null) {
      final a = route.animation;
      final s = route.secondaryAnimation;
      if (a != null) _motion.add(a);
      if (s != null) _motion.add(s);
    }
    for (final l in _motion) {
      l.addListener(_registry.markNeedsPaint);
    }
  }

  @override
  void dispose() {
    for (final l in _motion) {
      l.removeListener(_registry.markNeedsPaint);
    }
    GlassPlatform.instance.environment.removeListener(_onEnvironment);
    GlassBackdropSources.instance.revision.removeListener(_onSources);
    ShaderGlassKeepOut.instance.removeListener(_onKeepOut);
    _sampler?.cancel();
    _budgetTicket?.release();
    _snapshot.dispose();
    _morph.dispose();
    _registry.dispose();
    super.dispose();
  }

  GlassMemberRendering _releaseBudget(GlassMemberRendering rendering) {
    _budgetTicket?.release();
    _budgetTicket = null;
    return rendering;
  }

  /// On Android, shader glass past the theme's `androidShaderBudget` draws
  /// the frosted fallback (see [ShaderGlassBudget]).
  GlassMemberRendering _withinBudget(
    GlassMemberRendering rendering,
    TargetPlatform platform,
    LiquidGlassThemeData theme,
  ) {
    if (rendering != GlassMemberRendering.backdrop ||
        platform != TargetPlatform.android) {
      _budgetTicket?.release();
      _budgetTicket = null;
      return rendering;
    }
    final budget = ShaderGlassBudget.of(context);
    if (_budgetTicket?.budget != budget) {
      _budgetTicket?.release();
      _budgetTicket = budget.register(() {
        if (mounted && _active) setState(() {});
      });
    }
    final granted = _budgetTicket!.resolve(
      limit: theme.androidShaderBudget,
      priority: ShaderBudgetPriority.of(context),
      active: TickerMode.valuesOf(context).enabled,
    );
    return granted ? rendering : GlassMemberRendering.degraded;
  }

  @override
  Widget build(BuildContext context) {
    final theme = LiquidGlassTheme.of(context);
    final environment = GlassPlatform.instance.environment.value;
    final constants = GlassIos27.resolve(
      NavBarGlassScope.resolve(context, theme.constants),
      environment.iosMajorVersion,
    );
    final mode = resolveGlassMode(
      requested: widget.mode ?? theme.defaultMode,
      environment: environment,
      highContrast: MediaQuery.highContrastOf(context),
      supportLiquidGlassOnAndroid: theme.supportLiquidGlassOnAndroid,
    );
    // The theme's appearance, which Cupertino colours resolve against, so
    // the glass and the content on it always agree (see glassBrightnessOf).
    final brightness = glassBrightnessOf(context);
    final opaque = mode == EffectiveGlassMode.opaque
        ? opaqueGlassColor(brightness!)
        : null;
    var rendering = switch (mode) {
      EffectiveGlassMode.material => GlassMemberRendering.material,
      EffectiveGlassMode.degraded => GlassMemberRendering.degraded,
      EffectiveGlassMode.opaque =>
        environment.shaderSupported
            ? GlassMemberRendering.backdrop
            : GlassMemberRendering.degraded,
      EffectiveGlassMode.shader => GlassMemberRendering.backdrop,
      EffectiveGlassMode.native => GlassMemberRendering.native,
    };
    // A native view over another group's shader glass greys it: that group
    // draws shader glass too, which composites with its neighbour.
    final wantsNative = rendering == GlassMemberRendering.native;
    // Measured while other glass was native or not, as the mode had it.
    if (wantsNative && !_wantsNative) _forgetKeepOut();
    _wantsNative = wantsNative;
    if (wantsNative && !_underFloating) _scheduleKeepOut();
    if (rendering == GlassMemberRendering.native && _covers) {
      rendering = environment.shaderSupported
          ? GlassMemberRendering.backdrop
          : GlassMemberRendering.degraded;
    }
    // Shader glass in a route draws through the route's shared layer
    // (one pass for many groups), which needs no budget.
    final shared = rendering == GlassMemberRendering.backdrop
        ? sharedGlassLayerOf(context, environment.platform, snapshot: _snapshot)
        : null;
    rendering = shared != null
        ? _releaseBudget(rendering)
        : _withinBudget(rendering, environment.platform, theme);

    _updateSampler(rendering);
    // Only the shader path needs the program; the Material, degraded and
    // native paths never load it. Load on entering that path, not on every
    // build, so a failed load is not retried (and reported) per rebuild.
    if (rendering == GlassMemberRendering.backdrop &&
        _rendering != GlassMemberRendering.backdrop) {
      GlassProgram.instance.load();
    }
    _rendering = rendering;

    final content = SampledForeground(
      key: _contentKey,
      brightness: _sampled ?? SampledForeground.maybeOf(context),
      child: widget.child,
    );
    GlassGroupScope scoped({required Widget child}) => GlassGroupScope(
      registry: _registry,
      rendering: rendering,
      constants: constants,
      opaqueColor: opaque,
      brightness: brightness,
      settled: _settled,
      requestedMode: widget.mode,
      scrollable: Scrollable.maybeOf(context),
      child: child,
    );
    // The scope sits above the native layer so the layer reads the group's
    // resolved brightness like every other path.
    if (rendering == GlassMemberRendering.native) {
      return scoped(
        child: NativeGlassLayer(
          registry: _registry,
          spacing: widget.spacing,
          batchable: ImplicitGlassGroup.marks(context, widget),
          ready: _measured || Scrollable.maybeOf(context) == null,
          child: content,
        ),
      );
    }
    if (rendering != GlassMemberRendering.backdrop) {
      return scoped(child: content);
    }

    // The view does not notify of a new size (config.screen); this does.
    MediaQuery.maybeSizeOf(context);

    // The content is a repaint boundary either way, so the shared layer can
    // composite it elsewhere and switching paths never remounts it.
    return GlassLayerAnchor(
      layer: shared,
      child: GlassBackdrop(
        registry: _registry,
        sharedLayer: shared,
        backdropKey: BackdropGroup.of(context)?.backdropKey,
        config: GlassBackdropConfig(
          spacing: widget.spacing,
          lightAngle: GlassIos27.resolveLight(
            theme.lightAngle,
            const LiquidGlassThemeData().lightAngle,
            environment.iosMajorVersion,
          ),
          devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
          constants: constants,
          brightness: brightness!,
          highContrast: MediaQuery.highContrastOf(context),
          opaqueColor: opaque,
          screen: View.of(context).physicalSize,
        ),
        child: RepaintBoundary(child: scoped(child: content)),
      ),
    );
  }
}
