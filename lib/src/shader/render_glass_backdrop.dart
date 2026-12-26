import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';

import '../group/glass_registry.dart';
import '../layer/glass_layer.dart';
import '../layer/paint_chain.dart';
import '../native/shader_glass_keep_out.dart';
import 'faded_glass_layer.dart';
import 'flat_glass.dart';
import 'glass_backdrop.dart';
import 'glass_backdrop_config.dart';
import 'glass_backdrop_debug_frame.dart';
import 'glass_frame_uniforms.dart';
import 'glass_group_frame.dart';
import 'glass_program.dart';
import 'page_blend.dart';
import 'reused_shader.dart';

/// See [GlassBackdrop].
class RenderGlassBackdrop extends RenderProxyBox {
  /// Creates the render object.
  RenderGlassBackdrop({
    required this._registry,
    required this._config,
    this._backdropKey,
    this._sharedLayer,
  });

  final LayerHandle<ClipRectLayer> _clip = LayerHandle<ClipRectLayer>();
  final LayerHandle<BackdropFilterLayer> _backdrop =
      LayerHandle<BackdropFilterLayer>();
  final LayerHandle<FadedGlassLayer> _faded = LayerHandle<FadedGlassLayer>();
  final _shader = reusedFragmentShader();
  final _blendShaders = [reusedFragmentShader(), reusedFragmentShader()];
  final LayerHandle<GlassSceneMarker> _marker = LayerHandle<GlassSceneMarker>();
  bool _markerCheckScheduled = false;

  /// Whether the glass left the scene while this stayed attached.
  bool _hidden = false;

  /// Where the glass was last painted here, in global coordinates.
  Rect? _keepOut;

  /// The same without its margins.
  Rect? _glassRect;

  /// The last computed frame (null when nothing was drawable).
  GlassBackdropDebugFrame? debugLastFrame;

  GlassRegistry _registry;

  /// Members to draw.
  GlassRegistry get registry => _registry;
  set registry(GlassRegistry value) {
    if (identical(value, _registry)) return;
    if (attached) _registry.removeListener(_onChange);
    _registry = value;
    if (attached) _registry.addListener(_onChange);
    _onChange();
  }

  GlassBackdropConfig _config;

  /// Drawing parameters.
  GlassBackdropConfig get config => _config;
  set config(GlassBackdropConfig value) {
    if (value == _config) return;
    _config = value;
    _onChange();
  }

  BackdropKey? _backdropKey;

  /// Lets the page blend read the same page as the glass when
  /// [backdropKey] is null.
  late final BackdropKey _ownKey = BackdropKey();

  /// Shared capture key.
  BackdropKey? get backdropKey => _backdropKey;
  set backdropKey(BackdropKey? value) {
    if (value == _backdropKey) return;
    _backdropKey = value;
    markNeedsPaint();
  }

  GlassLayer? _sharedLayer;

  /// The route's shared glass layer, which then draws this group's glass
  /// and composites its content (the child, a repaint boundary) after the
  /// route; null draws them here.
  GlassLayer? get sharedLayer => _sharedLayer;
  set sharedLayer(GlassLayer? value) {
    if (identical(value, _sharedLayer)) return;
    if (attached) _sharedLayer?.removeClient(this);
    _sharedLayer = value;
    if (attached) _sharedLayer?.addClient(this);
    sharedTransform = null;
    markNeedsPaint();
  }

  /// The global transform the shared layer last drew this group with; null
  /// when its last paint left this group out.
  Matrix4? sharedTransform;

  /// Repaints whoever draws the glass.
  void _onChange() {
    final layer = _sharedLayer;
    if (layer == null) {
      markNeedsPaint();
    } else {
      layer.markNeedsPaint();
    }
  }

  /// Marks this paint in the scene. An ancestor that stops painting us
  /// (`Offstage`, an inactive `IndexedStack` child, a covered route) tells
  /// us nothing, but takes our layers out of the scene.
  void _markInScene(PaintingContext context) =>
      context.addLayer(_marker.layer ??= GlassSceneMarker(_onMarker));

  // Repainting an ancestor takes the marker out and puts it back, so look
  // once the frame is done.
  void _onMarker() {
    if (_markerCheckScheduled) return;
    _markerCheckScheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _markerCheckScheduled = false;
      if (attached) _syncHidden();
    });
  }

  void _syncHidden() {
    final hidden = !(_marker.layer?.attached ?? false);
    if (hidden) {
      ShaderGlassKeepOut.instance.report(this, null);
    } else if (_sharedLayer == null) {
      // Back without a repaint, inside a retained repaint boundary.
      ShaderGlassKeepOut.instance.report(this, _keepOut, glass: _glassRect);
    }
    if (hidden == _hidden) return;
    _hidden = hidden;
    _sharedLayer?.markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing => true;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    _registry.addListener(_onChange);
    GlassProgram.instance.program.addListener(markNeedsPaint);
    _sharedLayer?.addClient(this);
  }

  @override
  void detach() {
    _sharedLayer?.removeClient(this);
    ShaderGlassKeepOut.instance.report(this, null);
    _registry.removeListener(_onChange);
    GlassProgram.instance.program.removeListener(markNeedsPaint);
    super.detach();
  }

  @override
  void dispose() {
    _clip.layer = null;
    _backdrop.layer = null;
    _faded.layer = null;
    _marker.layer = null;
    _clearFilter();
    super.dispose();
  }

  /// The filter of the last paint and what it was made from. A repaint that
  /// changes none of it (something beside the glass did) keeps the filter.
  ui.ImageFilter? _filter;
  ui.FragmentShader? _filterShader;
  List<double>? _filterFloats;
  double _filterSigma = 0;
  double _filterAspect = 1;

  void _clearFilter() {
    _shader.clear();
    for (final s in _blendShaders) {
      s.clear();
    }
    _filter = null;
    _filterShader = null;
    _filterFloats = null;
  }

  ui.ImageFilter _filterFor(
    ui.FragmentProgram program,
    GlassBackdropDebugFrame frame,
  ) {
    final shader = _shader.of(program);
    final floats = packGlassUniforms(frame.uniforms);
    final sigma = frame.blurSigma;
    final last = _filter;
    if (last != null &&
        identical(shader, _filterShader) &&
        sigma == _filterSigma &&
        frame.blurAspect == _filterAspect &&
        listEquals(floats, _filterFloats)) {
      return last;
    }
    for (var i = 0; i < floats.length; i++) {
      shader.setFloat(kFirstUserFloat + i, floats[i]);
    }
    _filterShader = shader;
    _filterFloats = floats;
    _filterSigma = sigma;
    _filterAspect = frame.blurAspect;
    // The frost blur runs before the shader. The blur's sigma is in logical
    // px (the layer sits under the root dpr transform). Composing it keeps
    // FlutterFragCoord screen-global; uSize becomes the blurred input's size
    // (the screen grown right/bottom), so `px / uSize` still samples the
    // pixel under `px` (probe_test.dart). The shader returns premultiplied
    // colour that is transparent outside the shape except for the shadow,
    // and srcOver keeps the sharp backdrop there.
    final shaderFilter = ui.ImageFilter.shader(shader);
    return _filter = sigma > 0
        ? ui.ImageFilter.compose(
            outer: shaderFilter,
            inner: ui.ImageFilter.blur(
              sigmaX: sigma * frame.blurAspect,
              sigmaY: sigma / frame.blurAspect,
              tileMode: TileMode.clamp,
            ),
          )
        : shaderFilter;
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final layer = _sharedLayer;
    if (layer != null) {
      _markInScene(context);
      // The layer paints our glass and composites our content after the
      // route. Moved without a registry change (an ancestor re-laid us
      // out), or painted for the first time since the layer last left us
      // out (we were offstage or faded to nothing when it painted, as
      // behind a launch screen): refresh the layer one frame late, as
      // RenderGlassMember does. Nothing else tells the layer that an
      // ancestor started painting us.
      _clip.layer = null;
      // A group returning from a route snapshot must release its old
      // per-group filter as soon as the shared layer takes over again.
      _backdrop.layer = null;
      _faded.layer = null;
      _clearFilter();
      assert(child == null || child!.isRepaintBoundary);
      final t = getTransformTo(null);
      if (sharedTransform != t) {
        layer.markNeedsPaintAfterFrame();
      }
      return;
    }
    final toGlobal = getTransformTo(null);
    final frame = computeGroupFrame(
      registry: _registry,
      config: _config,
      toGlobal: toGlobal,
    );
    debugLastFrame = frame;
    _keepOut = frame == null
        ? null
        : MatrixUtils.transformRect(toGlobal, frame.localBounds);
    _glassRect = frame == null
        ? null
        : MatrixUtils.transformRect(toGlobal, frame.glassBounds);
    ShaderGlassKeepOut.instance.report(this, _keepOut, glass: _glassRect);
    if (frame != null) _markInScene(context);
    final program = GlassProgram.instance.program.value;
    if (frame == null ||
        program == null ||
        !ui.ImageFilter.isShaderFilterSupported) {
      _clip.layer = null;
      _backdrop.layer = null;
      _faded.layer = null;
      _clearFilter();
      super.paint(context, offset);
      return;
    }

    final blends = PageBlend.of(frame.uniforms);
    final key = _backdropKey ?? (blends.isEmpty ? null : _ownKey);
    final backdrop = _backdrop.layer ??= BackdropFilterLayer();
    backdrop
      ..filter = _filterFor(program, frame)
      ..blendMode = BlendMode.srcOver
      ..backdropKey = key;
    void glassAndContent(PaintingContext context, Offset offset) {
      _clip.layer = context.pushClipRect(
        needsCompositing,
        offset,
        frame.localBounds,
        (ctx, o) => ctx.pushLayer(backdrop, (_, _) {}, o),
        oldLayer: _clip.layer,
      );
      for (final (i, blend) in blends.indexed) {
        blend.paint(
          context,
          offset,
          frame.localBounds,
          _blendShaders[i].of(program),
          key!,
        );
      }
      super.paint(context, offset);
    }

    final fades = fadesWithoutPage(this);
    final fromGlobal = fades == 0 ? null : Matrix4.tryInvert(toGlobal);
    if (fromGlobal == null) {
      _faded.layer = null;
      glassAndContent(context, offset);
      return;
    }
    final faded = _faded.layer ??= FadedGlassLayer();
    final fromPixels = 1 / frame.uniforms.devicePixelRatio;
    faded
      ..fades = fades
      ..glassLayers = 1 + blends.length
      ..filter = backdrop.filter
      ..bounds = frame.localBounds
          .expandToInclude(Offset.zero & size)
          .shift(offset)
      ..flat = recordFlatGlass(
        frame.uniforms,
        Matrix4.translationValues(offset.dx, offset.dy, 0)
          ..multiply(fromGlobal)
          ..scaleByDouble(fromPixels, fromPixels, 1, 1),
      );
    context.pushLayer(faded, glassAndContent, offset);
  }
}
