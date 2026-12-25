import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../group/scroll_chain.dart';
import 'render_vibrant_blend.dart';
import 'tab_vibrancy_program.dart';
import 'vibrancy_kind.dart';

/// Paints [child] (tab glyphs, or the selected pill) vibrant, as iOS's tab
/// bar does: e.g. an untinted label pixel keeps the hue of the glass
/// behind it and takes the glyph's lightness (see [VibrancyKind]). [child] are rasterised and composited onto the
/// backdrop by `tab_vibrancy.frag`, so the glass must be Flutter's (shader
/// glass). Paints [child] normally when not [enabled], until the shader is
/// loaded, or when [child] needs compositing.
class VibrantBlend extends SingleChildRenderObjectWidget {
  /// Paints [child] vibrant when [enabled].
  const VibrantBlend({
    super.key,
    this.enabled = true,
    this.dark = false,
    this.kind = VibrancyKind.label,
    this.filter,
    super.child,
  });

  /// What [child] is: a label, the selected tint or the selected pill
  /// (whose alpha is the pill's coverage).
  final VibrancyKind kind;

  /// Whether to blend; false paints the child normally.
  final bool enabled;

  /// Whether the glass is dark (iOS's dark vibrancy).
  final bool dark;

  /// Applied to [child] before it is blended (or painted normally); [child]
  /// must hold all it draws within its own box. An `ImageFiltered` child
  /// would need compositing, and so not be blended.
  final ui.ImageFilter? filter;

  /// What moves the blend on screen without repainting it: the enclosing
  /// scroll positions and the route's animations.
  static List<Listenable> _motionOf(BuildContext context) {
    final route = ModalRoute.of(context);
    return [
      ...enclosingScrollPositions(context),
      ?route?.animation,
      ?route?.secondaryAnimation,
    ];
  }

  @override
  RenderVibrantBlend createRenderObject(BuildContext context) {
    if (enabled) TabVibrancyProgram.instance.load();
    return RenderVibrantBlend(
      enabled: enabled,
      dark: dark,
      kind: kind,
      filter: filter,
      devicePixelRatio: MediaQuery.devicePixelRatioOf(context),
    )..motion = _motionOf(context);
  }

  @override
  void updateRenderObject(
    BuildContext context,
    RenderVibrantBlend renderObject,
  ) {
    if (enabled) TabVibrancyProgram.instance.load();
    renderObject
      ..enabled = enabled
      ..motion = _motionOf(context)
      ..dark = dark
      ..kind = kind
      ..filter = filter
      ..devicePixelRatio = MediaQuery.devicePixelRatioOf(context);
  }
}
