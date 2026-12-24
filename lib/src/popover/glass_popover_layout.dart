import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import 'popover_metrics.dart';

/// Places a popover bubble: centred on [anchor], its top [overlap] below
/// the anchor's top (or, without room
/// below, its bottom that far above the anchor's bottom), kept
/// [PopoverMetrics.margin] inside the screen.
class GlassPopoverLayout extends SingleChildLayoutDelegate {
  /// Lays out a popover for [anchor] (global coordinates) inside
  /// [padding] (the screen's safe area).
  GlassPopoverLayout({
    required this.anchor,
    required this.padding,
    this.overlap = PopoverMetrics.overlap,
  });

  /// How far below the anchor's top the bubble starts.
  final double overlap;

  /// The anchor's rectangle.
  final Rect anchor;

  /// The screen's safe area.
  final EdgeInsets padding;

  @override
  BoxConstraints getConstraintsForChild(BoxConstraints constraints) {
    const margins = PopoverMetrics.margin * 2;
    return BoxConstraints.loose(
      Size(
        math.max(0, constraints.maxWidth - margins),
        // A keyboard can leave no room at all on a phone on its side: the
        // bubble then goes behind it rather than vanish.
        math.max(
          math.min(PopoverMetrics.minHeight, constraints.maxHeight),
          constraints.maxHeight - padding.vertical - margins,
        ),
      ),
    );
  }

  @override
  Offset getPositionForChild(Size size, Size childSize) {
    final m = PopoverMetrics.margin;
    final x = (anchor.center.dx - childSize.width / 2).clamp(
      m,
      size.width - m - childSize.width,
    );
    final below = anchor.top + overlap;
    final fitsBelow =
        below + childSize.height <= size.height - padding.bottom - m;
    final y = fitsBelow
        ? below
        // Never under the bottom inset: the anchor itself may be behind
        // the keyboard.
        : math
              .min(
                anchor.bottom - overlap - childSize.height,
                size.height - padding.bottom - m - childSize.height,
              )
              .clamp(padding.top + m, size.height);
    return Offset(x, y);
  }

  @override
  bool shouldRelayout(GlassPopoverLayout old) =>
      old.anchor != anchor || old.padding != padding || old.overlap != overlap;
}
