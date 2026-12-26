import 'dart:ui' as ui;

import 'package:flutter/foundation.dart';
import 'package:flutter/rendering.dart';

import '../shader/raster_snapshot_gate.dart';
import '../shader/reused_shader.dart';
import 'tab_vibrancy_program.dart';
import 'vibrancy_kind.dart';
import 'vibrancy_tone.dart';
import 'vibrant_blend.dart';

/// See [VibrantBlend].
class RenderVibrantBlend extends RenderProxyBox {
  /// Creates the render object.
  RenderVibrantBlend({
    required this._enabled,
    required this._dark,
    required this._kind,
    required this._devicePixelRatio,
    this._filter,
  });

  bool _enabled;

  /// See [VibrantBlend.enabled].
  bool get enabled => _enabled;
  set enabled(bool value) {
    if (value == _enabled) return;
    _enabled = value;
    markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  bool _dark;

  /// See [VibrantBlend.dark].
  bool get dark => _dark;
  set dark(bool value) {
    if (value == _dark) return;
    _dark = value;
    markNeedsPaint();
  }

  VibrancyKind _kind;

  /// See [VibrantBlend.kind].
  VibrancyKind get kind => _kind;
  set kind(VibrancyKind value) {
    if (value == _kind) return;
    _kind = value;
    markNeedsPaint();
  }

  ui.ImageFilter? _filter;

  /// See [VibrantBlend.filter].
  ui.ImageFilter? get filter => _filter;
  set filter(ui.ImageFilter? value) {
    // By identity: a shader filter equals another of the same shader, and
    // the tab lens reuses one shader with new uniforms each frame (each new
    // filter copies them when it is composited).
    if (identical(value, _filter)) return;
    if ((value == null) != (_filter == null)) markNeedsCompositingBitsUpdate();
    _filter = value;
    markNeedsPaint();
  }

  double _devicePixelRatio;

  /// The screen's pixel ratio, for the glyph image.
  double get devicePixelRatio => _devicePixelRatio;
  set devicePixelRatio(double value) {
    if (value == _devicePixelRatio) return;
    _devicePixelRatio = value;
    _stale = true;
    markNeedsPaint();
  }

  List<Listenable> _motion = const [];

  /// What moves this box on screen without repainting it (scroll
  /// positions, route animations). The shader finds the glyphs at a screen
  /// position fixed at paint time, so each change repaints the blend, with
  /// the same glyph image.
  List<Listenable> get motion => _motion;
  set motion(List<Listenable> value) {
    if (listEquals(value, _motion)) return;
    if (attached) {
      for (final l in _motion) {
        l.removeListener(_moved);
      }
      for (final l in value) {
        l.addListener(_moved);
      }
    }
    _motion = value;
  }

  // A plain repaint: the glyphs did not change, only where they are.
  void _moved() => super.markNeedsPaint();

  final LayerHandle<OpacityLayer> _hidden = LayerHandle<OpacityLayer>();
  final LayerHandle<OffsetLayer> _glyphs = LayerHandle<OffsetLayer>();
  final LayerHandle<ClipRectLayer> _clip = LayerHandle<ClipRectLayer>();
  final LayerHandle<BackdropFilterLayer> _backdrop =
      LayerHandle<BackdropFilterLayer>();
  ui.Image? _image;
  // One shader, re-pointed at each new glyph image: a shader per paint
  // kept every replaced glyph image alive until garbage collection.
  final _shader = reusedFragmentShader();

  // Whether [_image] must be rasterised again: the glyphs are reused while
  // only the backdrop or this box's position changes (a lens or the bar
  // moving over them), as rasterising every frame drops frames.
  bool _stale = true;
  Size? _imageSize;

  @override
  void markNeedsPaint() {
    // A repaint of the child reaches here (it is no repaint boundary).
    _stale = true;
    super.markNeedsPaint();
  }

  ui.FragmentProgram? get _program => TabVibrancyProgram.instance.program.value;

  @override
  void attach(PipelineOwner owner) {
    super.attach(owner);
    TabVibrancyProgram.instance.program.addListener(_programChanged);
    RasterSnapshotGate.instance.addListener(markNeedsPaint);
    for (final l in _motion) {
      l.addListener(_moved);
    }
  }

  @override
  void detach() {
    for (final l in _motion) {
      l.removeListener(_moved);
    }
    TabVibrancyProgram.instance.program.removeListener(_programChanged);
    RasterSnapshotGate.instance.removeListener(markNeedsPaint);
    super.detach();
  }

  void _programChanged() {
    markNeedsCompositingBitsUpdate();
    markNeedsPaint();
  }

  @override
  bool get alwaysNeedsCompositing =>
      _filter != null || (_enabled && _program != null);

  @override
  void dispose() {
    _hidden.layer = null;
    _clip.layer = null;
    _backdrop.layer = null;
    _shader.clear();
    _image?.dispose();
    _image = null;
    _glyphs.layer = null;
    super.dispose();
  }

  void _plain(PaintingContext context, Offset offset) {
    _stale = true;
    _hidden.layer = null;
    _clip.layer = null;
    _backdrop.layer = null;
    final filter = _filter;
    if (filter == null) {
      super.paint(context, offset);
    } else {
      context.pushLayer(
        ImageFilterLayer(imageFilter: filter),
        super.paint,
        offset,
      );
    }
  }

  // Glyphs overhang their slots (the icon, the label's descenders). A
  // filter's child has that room already: the filter reads its box.
  double get _pad => _filter == null ? size.shortestSide : 0;

  /// Where the glyph image lies on screen, in physical pixels: scaled with
  /// this box, as the held bar grows its tabs.
  @visibleForTesting
  Rect get glyphBoxOnScreen {
    final box = (Offset.zero & size).inflate(_pad);
    return Rect.fromPoints(
      localToGlobal(box.topLeft) * _devicePixelRatio,
      localToGlobal(box.bottomRight) * _devicePixelRatio,
    );
  }

  @override
  void paint(PaintingContext context, Offset offset) {
    final child = this.child;
    final program = _program;
    if (child == null) return;
    // The glyph image is a raster snapshot: none before the first frame
    // reaches the screen or in the background (see RasterSnapshotGate).
    if (!_enabled ||
        program == null ||
        child.needsCompositing ||
        !RasterSnapshotGate.instance.isOpen) {
      _plain(context, offset);
      return;
    }
    final pad = _pad;
    final bounds = (offset & size).inflate(pad);
    final dpr = _devicePixelRatio;
    // The glyphs, painted into a hidden layer and rasterised.
    var image = _image;
    if (image == null || _stale || _imageSize != size) {
      final filter = _filter;
      final glyphs = _glyphs.layer = filter == null
          ? OffsetLayer()
          : ImageFilterLayer(imageFilter: filter);
      _hidden.layer = context.pushOpacity(offset, 0, (context, offset) {
        context.pushLayer(
          glyphs,
          (context, offset) => context.paintChild(child, offset),
          offset,
        );
      }, oldLayer: _hidden.layer);
      // The opacity layer sits at [offset]: the glyphs lie at its origin.
      image = glyphs.toImageSync(
        (Offset.zero & size).inflate(pad),
        pixelRatio: dpr,
      );
      _image?.dispose();
      _image = image;
      _imageSize = size;
      _stale = false;
    }
    final box = glyphBoxOnScreen;
    final (a, b, c, kind) = vibrancyTone(_kind, dark: _dark);
    final shader = _shader.of(program)
      ..setFloat(2, box.left)
      ..setFloat(3, box.top)
      ..setFloat(4, box.width)
      ..setFloat(5, box.height)
      ..setFloat(6, a)
      ..setFloat(7, b)
      ..setFloat(8, c)
      ..setFloat(9, kind)
      // Scaled glyphs are smoothed, not rasterised again: the bar grows
      // over many frames.
      ..setImageSampler(
        1,
        image,
        filterQuality: (box.width - bounds.width * dpr).abs() < 0.5
            ? FilterQuality.none
            : FilterQuality.low,
      );
    final backdrop = _backdrop.layer ??= BackdropFilterLayer();
    backdrop.filter = ui.ImageFilter.shader(shader);
    _clip.layer = context.pushClipRect(
      true,
      Offset.zero,
      bounds,
      (context, _) => context.pushLayer(backdrop, (_, _) {}, Offset.zero),
      oldLayer: _clip.layer,
    );
  }
}
