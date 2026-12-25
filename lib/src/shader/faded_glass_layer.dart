import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

/// How the fades above a [FadedGlassLayer] composite it.
enum _Fade {
  /// No fade is running, or it fades a whole page with the glass on it.
  none,

  /// The glass and its content are all that fades.
  alone,

  /// Something else fades with the glass.
  shared,
}

/// One shader glass group and its content below an `Opacity` or
/// `FadeTransition`.
///
/// Flutter draws what a fade holds into a texture of its own, then fades
/// that. The shader cannot draw there: positions count from the texture's
/// corner instead of the screen's, and the page to blur is not in it. Flutter
/// does without the texture when the fade holds a single layer, so:
///
/// * glass alone in its fade composites as one layer, its content inside
///   the backdrop filter, and looks the same as unfaded;
/// * glass that shares its fade draws [flat], which needs no backdrop;
/// * otherwise the children are drawn as they are: the backdrop first, then
///   the content.
///
/// A fade changes its layer without repainting (or telling) what is below
/// it, so this looks when the scene is built.
class FadedGlassLayer extends ContainerLayer {
  /// How many of the fades above lack a page of their own beneath the glass
  /// (see `fadesWithoutPage`). 0 draws the children as they are.
  int fades = 0;

  /// How many of the first children draw the glass: its backdrop and, with a
  /// `PageBlend`, its passes. The rest are the content.
  int glassLayers = 1;

  /// The glass, as in the backdrop filter that is the first child.
  ui.ImageFilter? filter;

  /// What the glass and the content draw in.
  Rect bounds = Rect.zero;

  /// The glass without a backdrop.
  ui.Picture? get flat => _flat;
  ui.Picture? _flat;
  set flat(ui.Picture? value) {
    if (identical(value, _flat)) return;
    _flat?.dispose();
    _flat = value;
  }

  ui.ClipRectEngineLayer? _clip;
  ui.BackdropFilterEngineLayer? _backdrop;

  @override
  bool get alwaysNeedsAddToScene => true;

  _Fade get _fade {
    var fade = _Fade.none;
    var alone = true;
    var seen = 0;
    Layer child = this;
    for (var p = parent; p != null && seen < fades; p = p.parent) {
      alone = alone && _passesFade(p) && _holdsOnly(p, child);
      if (p is OpacityLayer) {
        seen++;
        if ((p.alpha ?? 255) < 255) {
          fade = alone ? _Fade.alone : _Fade.shared;
        }
      }
      child = p;
    }
    return fade;
  }

  /// Whether the engine hands a fade above [p] on to what [p] holds.
  static bool _passesFade(ContainerLayer p) => switch (p) {
    ClipRectLayer(:final clipBehavior) ||
    ClipRRectLayer(:final clipBehavior) ||
    ClipRSuperellipseLayer(:final clipBehavior) ||
    ClipPathLayer(
      :final clipBehavior,
    ) => clipBehavior != Clip.antiAliasWithSaveLayer,
    BackdropFilterLayer() ||
    ColorFilterLayer() ||
    ImageFilterLayer() ||
    ShaderMaskLayer() => false,
    _ => true,
  };

  static bool _holdsOnly(ContainerLayer p, Layer child) {
    for (var c = p.firstChild; c != null; c = c.nextSibling) {
      if (!identical(c, child) && c is! GlassSceneMarker) return false;
    }
    return true;
  }

  @override
  void addToScene(ui.SceneBuilder builder) {
    final fade = _fade;
    final filter = this.filter;
    final flat = _flat;
    if (fade == _Fade.none || filter == null || flat == null) {
      _releaseEngineLayers();
      addChildrenToScene(builder);
      return;
    }
    if (fade == _Fade.shared) {
      _releaseEngineLayers();
      builder.addPicture(Offset.zero, flat);
      _addContent(builder);
      return;
    }
    final clip = builder.pushClipRect(bounds, oldLayer: _clip);
    _clip?.dispose();
    _clip = clip;
    final backdrop = builder.pushBackdropFilter(filter, oldLayer: _backdrop);
    _backdrop?.dispose();
    _backdrop = backdrop;
    _addContent(builder);
    builder
      ..pop()
      ..pop();
  }

  /// Everything but the glass, the first [glassLayers] children.
  void _addContent(ui.SceneBuilder builder) {
    var skip = glassLayers;
    for (var c = firstChild; c != null; c = c.nextSibling) {
      if (skip > 0) {
        skip--;
      } else {
        c.addToScene(builder);
      }
    }
  }

  void _releaseEngineLayers() {
    _clip?.dispose();
    _clip = null;
    _backdrop?.dispose();
    _backdrop = null;
  }

  @override
  void dispose() {
    _releaseEngineLayers();
    flat = null;
    super.dispose();
  }
}

/// Draws nothing; says when the glass painted beside it enters or leaves
/// the scene.
class GlassSceneMarker extends Layer {
  /// Creates a marker that calls [onChange].
  GlassSceneMarker(this.onChange);

  /// Called when the marker enters or leaves the scene.
  final VoidCallback onChange;

  @override
  void attach(Object owner) {
    super.attach(owner);
    onChange();
  }

  @override
  void detach() {
    super.detach();
    onChange();
  }

  @override
  void addToScene(ui.SceneBuilder builder) {}
}
