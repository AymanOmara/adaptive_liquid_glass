import 'dart:ui' as ui;

import 'package:flutter/widgets.dart';

import '../shader/reused_shader.dart';
import 'tab_lens.dart';
import 'tab_lens_program.dart';
import 'vibrancy_kind.dart';
import 'vibrant_blend.dart';

/// The tab lens's content: [child] (the tinted tabs, unclipped) refracted
/// with the lens's displacement and clipped to [lens], drawn over the lens
/// glass. iOS lays the tinted tabs over the lens's brightened backdrop, so
/// they keep their colour while the backdrop lightens. Shows [fallback]
/// until the shader is loaded.
class TabLensContent extends StatefulWidget {
  /// Creates the lens content for a [box]-sized [child].
  const TabLensContent({
    super.key,
    required this.box,
    required this.lens,
    this.dispersion = tabLensContentDispersion,
    this.motion = 0,
    this.vibrant = false,
    this.dark = false,
    required this.fallback,
    required this.child,
  });

  /// Size of [child] (logical px).
  final Size box;

  /// The lens in [child]'s coordinates.
  final Rect lens;

  /// Colour split of the tabs (negative: red against green and blue, so
  /// blue tabs fringe in shades of blue).
  final double dispersion;

  /// Horizontal motion blur length (logical px): the lens's travel over
  /// a frame's exposure.
  final double motion;

  /// Whether the tabs' tint follows the lens glass behind it, as the
  /// selected tab's does at rest on iOS 27 (see [VibrantBlend]).
  final bool vibrant;

  /// Whether that glass is dark.
  final bool dark;

  /// Shown until the shader is available.
  final Widget fallback;

  /// The tinted tabs.
  final Widget child;

  @override
  State<TabLensContent> createState() => _TabLensContentState();
}

class _TabLensContentState extends State<TabLensContent> {
  // The vibrant path reuses one shader while the lens is up (one frame
  // after another), instead of one per frame kept alive until the garbage
  // collector finalised it. Each frame still wraps it in a new filter,
  // which copies its uniforms when the frame is composited, and
  // VibrantBlend repaints for each new filter. `ImageFiltered` compares
  // filters by their shader, so it keeps a new shader per build.
  final _shader = reusedFragmentShader();

  @override
  void dispose() {
    _shader.clear();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      ValueListenableBuilder<ui.FragmentProgram?>(
        valueListenable: TabLensProgram.instance.program,
        builder: (context, program, _) {
          final w = widget;
          final box = w.box;
          final lens = w.lens;
          if (program == null) return w.fallback;
          final shader =
              (w.vibrant ? _shader.of(program) : program.fragmentShader())
                ..setFloat(2, box.width)
                ..setFloat(3, box.height)
                ..setFloat(4, lens.center.dx)
                ..setFloat(5, lens.center.dy)
                ..setFloat(6, lens.width / 2)
                ..setFloat(7, lens.height / 2)
                ..setFloat(8, tabLensContentDecay)
                ..setFloat(9, tabLensContentBand)
                ..setFloat(10, tabLensContentStrength)
                ..setFloat(11, w.dispersion)
                // The tabs bend only at the lens's round ends: iOS's outward
                // push along the long sides moves the backdrop, not the tabs.
                ..setFloat(12, 0)
                ..setFloat(13, 1)
                ..setFloat(14, 1)
                ..setFloat(15, tabLensContentBlur)
                ..setFloat(16, w.motion);
          // The shader takes its input for [box], but the engine hands it
          // the content's drawn bounds: a label whose font reports more
          // than its line (Arabic ones) stretched the lens off its glass.
          final content = ClipRect(
            clipBehavior: Clip.hardEdge,
            child: SizedBox.fromSize(size: box, child: w.child),
          );
          return IgnorePointer(
            child: w.vibrant
                ? VibrantBlend(
                    kind: VibrancyKind.tint,
                    dark: w.dark,
                    filter: ui.ImageFilter.shader(shader),
                    child: content,
                  )
                : ImageFiltered(
                    imageFilter: ui.ImageFilter.shader(shader),
                    child: content,
                  ),
          );
        },
      );
}
