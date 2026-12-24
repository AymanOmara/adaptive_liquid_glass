import 'dart:math' as math;

import 'package:flutter/rendering.dart';
import 'package:flutter/widgets.dart';

import 'menu_metrics.dart';

/// The span of screen a menu around [context] may take, top to bottom: the
/// overlay's safe area, clear of the keyboard, and never closer to an edge
/// than [MenuMetrics.edgeMargin]; [within] is the overlay's own rectangle
/// (see [overlayRect]), for one that does not fill the screen.
///
/// Read from the overlay, since a `SafeArea` around the opener hides the
/// insets from [context].
({double top, double bottom}) menuSpan(BuildContext context, [Rect? within]) {
  final media = MediaQuery.of(Overlay.maybeOf(context)?.context ?? context);
  final below = math.max(media.padding.bottom, media.viewInsets.bottom);
  var top = math.max(media.padding.top, MenuMetrics.edgeMargin);
  var bottom = media.size.height - math.max(below, MenuMetrics.edgeMargin);
  if (within != null) {
    top = math.max(top, within.top + MenuMetrics.edgeMargin);
    bottom = math.min(bottom, within.bottom - MenuMetrics.edgeMargin);
  }
  return (top: top, bottom: math.max(top, bottom));
}

/// The rectangle on screen of the overlay around [context], which clips
/// its menus: a nested navigator's may be only part of the screen. Read it
/// outside layout.
Rect? overlayRect(BuildContext context) {
  final box = Overlay.maybeOf(context)?.context.findRenderObject();
  return box is RenderBox && box.hasSize
      ? box.localToGlobal(Offset.zero) & box.size
      : null;
}

/// Keeps a menu between [top] and [bottom], shifting it up or down by as
/// little as that takes; a menu taller than the span gets the span's height.
class MenuFit extends SingleChildRenderObjectWidget {
  /// Places [child], whose edge at [alignmentY] (-1 top, 1 bottom) hangs at
  /// [anchor], between [top] and [bottom]; all in the same coordinates.
  const MenuFit({
    super.key,
    required this.top,
    required this.bottom,
    required this.anchor,
    required this.alignmentY,
    super.child,
  });

  /// The highest the menu may reach.
  final double top;

  /// The lowest the menu may reach.
  final double bottom;

  /// Where the menu hangs from.
  final double anchor;

  /// The menu's edge at [anchor]: -1 its top, 1 its bottom.
  final double alignmentY;

  @override
  RenderObject createRenderObject(BuildContext context) =>
      _RenderMenuFit(top, bottom, anchor, alignmentY);

  @override
  void updateRenderObject(BuildContext context, RenderObject renderObject) =>
      (renderObject as _RenderMenuFit).update(top, bottom, anchor, alignmentY);
}

class _RenderMenuFit extends RenderShiftedBox {
  _RenderMenuFit(this._top, this._bottom, this._anchor, this._alignmentY)
    : super(null);

  double _top, _bottom, _anchor, _alignmentY;

  void update(double top, double bottom, double anchor, double alignmentY) {
    if ((top, bottom, anchor, alignmentY) ==
        (_top, _bottom, _anchor, _alignmentY)) {
      return;
    }
    _top = top;
    _bottom = bottom;
    _anchor = anchor;
    _alignmentY = alignmentY;
    markNeedsLayout();
  }

  BoxConstraints _inner(BoxConstraints c) => c.copyWith(
    minHeight: 0,
    maxHeight: math.min(c.maxHeight, _bottom - _top),
  );

  @override
  Size computeDryLayout(BoxConstraints constraints) =>
      child?.getDryLayout(_inner(constraints)) ?? constraints.smallest;

  @override
  void performLayout() {
    final child = this.child;
    if (child == null) {
      size = constraints.smallest;
      return;
    }
    child.layout(_inner(constraints), parentUsesSize: true);
    size = constraints.constrain(child.size);
    final height = child.size.height;
    final at = _anchor - height * (_alignmentY + 1) / 2;
    final fitted = at.clamp(_top, math.max(_top, _bottom - height));
    (child.parentData! as BoxParentData).offset = Offset(0, fitted - at);
  }

  // The shifted menu reaches past this box.
  @override
  bool hitTest(BoxHitTestResult result, {required Offset position}) =>
      hitTestChildren(result, position: position);
}
