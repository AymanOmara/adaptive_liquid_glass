import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../core/glass_colors.dart';
import '../group/glass_group_scope.dart';
import '../shader/capsule_ease.dart';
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
    this.outlineSoft = 0,
    this.outlineSoftEnds = 0,
    this.endsFalloff = 2,
    this.eased = false,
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
      outlineSoft: dark ? 0 : TabBarIos27.outlineSoft,
      outlineSoftEnds: dark
          ? TabBarIos27.outlineSoftEndsDark
          : TabBarIos27.outlineSoftEnds,
      endsFalloff: TabBarIos27.outlineEndsFalloff,
      eased: true,
    );
  }

  /// The held lens's shadow and, with [ios27], its dark outline. iOS 27's
  /// both come with the [lift] of the lens (0-1).
  factory BarShadow.lens({
    required bool dark,
    required bool ios27,
    double lift = 1,
  }) => BarShadow(
    // Only the light lens casts a shadow.
    opacity: dark
        ? 0
        : ios27
        ? TabBarIos27.lensShadowOpacity * lift
        : TabBarMetrics.lensShadowOpacity,
    offset: TabBarMetrics.lensShadowOffset,
    sigma: TabBarMetrics.lensShadowSigma,
    outline: !ios27
        ? 0
        : dark
        ? TabBarIos27.lensOutlineDark * lift
        : TabBarIos27.lensOutline * lift,
    outlineEnds: ios27 && !dark ? TabBarIos27.lensOutlineEnds * lift : 0,
    eased: ios27,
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

  /// [outline] again, in soft light: it darkens the page's mid tones and
  /// leaves black and white as they are.
  final double outlineSoft;

  /// What the round ends add to [outlineSoft].
  final double outlineSoftEnds;

  /// How fast the ends' share fades from their tips: the power of the way
  /// along them.
  final double endsFalloff;

  /// Whether the glass has iOS 27's capsule outline ([CapsuleEase]).
  final bool eased;

  bool get _outlined =>
      outline > 0 || outlineEnds > 0 || outlineSoft > 0 || outlineSoftEnds > 0;

  @override
  void paint(Canvas canvas, Size size) {
    if (opacity <= 0 && !_outlined) return;
    final rect = Offset.zero & size;
    final stadium = RRect.fromRectAndRadius(
      rect,
      Radius.circular(size.shortestSide / 2),
    );
    final glass = eased ? CapsuleEase.path(rect) : (Path()..addRRect(stadium));
    // The glass is translucent: the shadow is painted only outside it,
    // so the bar itself is not darkened.
    canvas.save();
    canvas.clipPath(
      Path.combine(
        PathOperation.difference,
        Path()..addRect(rect.inflate(sigma * 3 + offset.distance)),
        glass,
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
    if (outline > 0 || outlineEnds > 0) {
      _paintOutline(canvas, rect, glass, outline, outlineEnds);
    }
    if (outlineSoft > 0 || outlineSoftEnds > 0) {
      _paintOutline(
        canvas,
        rect,
        glass,
        outlineSoft,
        outlineSoftEnds,
        BlendMode.softLight,
      );
    }
    canvas.restore();
  }

  // Two lines, each 1/3 pt: the inner at full strength, the outer at half.
  // Only the half of a stroke outside the glass is left by the clip.
  void _paintOutline(
    Canvas canvas,
    Rect rect,
    Path glass,
    double flat,
    double ends, [
    BlendMode blend = BlendMode.srcOver,
  ]) {
    final end = rect.shortestSide / 2 / rect.width;
    // How far along the cap a point is, 1 at the tip and 0 at the flat edge.
    const steps = [1.0, 0.75, 0.5, 0.25, 0.0];
    void line(double width, double strength) {
      final colors = [
        for (final n in steps)
          GlassColors.tabBarShadow.withValues(
            alpha: strength * (flat + ends * math.pow(n, endsFalloff)),
          ),
      ];
      canvas.drawPath(
        glass,
        Paint()
          ..blendMode = blend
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
      old.outlineEnds != outlineEnds ||
      old.outlineSoft != outlineSoft ||
      old.outlineSoftEnds != outlineSoftEnds ||
      old.endsFalloff != endsFalloff ||
      old.eased != eased;
}
