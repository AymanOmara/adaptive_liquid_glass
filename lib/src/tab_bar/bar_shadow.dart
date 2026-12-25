import 'package:flutter/widgets.dart';

import '../core/glass_colors.dart';
import '../group/glass_group_scope.dart';
import 'tab_bar_ios27.dart';
import 'tab_bar_metrics.dart';

/// The shadow under the bar's glass in shader mode: iOS's tab bar casts
/// a soft shadow below the bar (measured from SwiftUI `TabView`, iOS
/// 26.4, over white: offset 8 pt down, sigma 16.9 pt, about 7 % black),
/// where the shader's own shadow is centred on the glass.
class BarShadow extends CustomPainter {
  /// A shadow at [offset], blurred by [sigma], black at [opacity].
  const BarShadow({
    this.opacity = TabBarMetrics.shadowOpacity,
    this.offset = TabBarMetrics.shadowOffset,
    this.sigma = TabBarMetrics.shadowSigma,
    this.outline = 0,
    this.outlineEnds = 0,
  });

  /// The bar's shadow for this device's iOS and [context]'s appearance.
  factory BarShadow.of(BuildContext context) {
    if (!TabBarIos27.active) return const BarShadow();
    final dark = GlassGroupScope.brightnessOf(context) == Brightness.dark;
    return BarShadow(
      opacity: TabBarIos27.shadowOpacity,
      sigma: TabBarIos27.shadowSigma,
      outline: dark ? TabBarIos27.outlineDark : TabBarIos27.outline,
      outlineEnds: dark ? TabBarIos27.outlineEndsDark : TabBarIos27.outlineEnds,
    );
  }

  /// The held lens's shadow and, with [ios27], its dark outline.
  factory BarShadow.lens({required bool dark, required bool ios27}) =>
      BarShadow(
        // Only the light lens casts a shadow.
        opacity: dark
            ? 0
            : ios27
            ? TabBarIos27.lensShadowOpacity
            : TabBarMetrics.lensShadowOpacity,
        offset: TabBarMetrics.lensShadowOffset,
        sigma: TabBarMetrics.lensShadowSigma,
        outline: !ios27
            ? 0
            : dark
            ? TabBarIos27.lensOutlineDark
            : TabBarIos27.lensOutline,
        outlineEnds: ios27 && !dark ? TabBarIos27.lensOutlineEnds : 0,
      );

  /// The shadow's strength; 0 draws none.
  final double opacity;

  /// The shadow's shift from the glass, downwards.
  final Offset offset;

  /// Gaussian falloff (logical px).
  final double sigma;

  /// How black the line just outside the glass is along its flat edges
  /// (iOS 27); 0 with [outlineEnds] 0 draws none.
  final double outline;

  /// What the round ends add to [outline], most at their tips.
  final double outlineEnds;

  @override
  void paint(Canvas canvas, Size size) {
    final outlined = outline > 0 || outlineEnds > 0;
    if (opacity <= 0 && !outlined) return;
    final stadium = RRect.fromRectAndRadius(
      Offset.zero & size,
      Radius.circular(size.shortestSide / 2),
    );
    // The glass is translucent: the shadow is painted only outside it,
    // so the bar itself is not darkened.
    canvas.save();
    canvas.clipPath(
      Path.combine(
        PathOperation.difference,
        Path()
          ..addRect((Offset.zero & size).inflate(sigma * 3 + offset.distance)),
        Path()..addRRect(stadium),
      ),
    );
    if (opacity > 0) {
      canvas.drawRRect(
        stadium.shift(offset),
        Paint()
          ..color = GlassColors.tabBarShadow.withValues(alpha: opacity)
          ..maskFilter = MaskFilter.blur(BlurStyle.normal, sigma),
      );
    }
    if (outlined) _paintOutline(canvas, stadium);
    canvas.restore();
  }

  // Two lines, each 1/3 pt: the inner at full strength, the outer at half.
  // Only the half of a stroke outside the glass is left by the clip.
  void _paintOutline(Canvas canvas, RRect stadium) {
    final rect = stadium.outerRect;
    final end = rect.shortestSide / 2 / rect.width;
    // How far along the cap a point is, 1 at the tip and 0 at the flat edge.
    const steps = [1.0, 0.75, 0.5, 0.25, 0.0];
    void line(double width, double strength) {
      final colors = [
        for (final n in steps)
          GlassColors.tabBarShadow.withValues(
            alpha: strength * (outline + outlineEnds * n * n),
          ),
      ];
      canvas.drawRRect(
        stadium,
        Paint()
          ..style = PaintingStyle.stroke
          ..strokeWidth = width * 2
          ..shader = LinearGradient(
            colors: [...colors, ...colors.reversed],
            stops: [
              for (final n in steps) (1 - n) * end,
              for (final n in steps.reversed) 1 - (1 - n) * end,
            ],
          ).createShader(rect),
      );
    }

    line(2 / 3, 0.5);
    line(1 / 3, 0.5);
  }

  @override
  bool shouldRepaint(BarShadow old) =>
      old.opacity != opacity ||
      old.offset != offset ||
      old.sigma != sigma ||
      old.outline != outline ||
      old.outlineEnds != outlineEnds;
}
