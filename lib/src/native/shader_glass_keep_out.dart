import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'native_glass_layer.dart' show kNativeOverhang;

/// Global rects (logical px) where shader glass samples its backdrop.
///
/// On iOS, Flutter content overlapping a platform view is moved into an
/// overlay surface, where a BackdropFilter sees no backdrop and renders
/// grey. Native glass views trim their overhang so they never cover one of
/// these rects.
class ShaderGlassKeepOut extends ChangeNotifier {
  ShaderGlassKeepOut._();

  /// The shared registry.
  static final ShaderGlassKeepOut instance = ShaderGlassKeepOut._();

  final Map<Object, Rect> _rects = {};
  bool _pending = false;

  /// The current keep-out rects.
  Iterable<Rect> get rects => _rects.values;

  /// The current rects with the render object that reported each.
  Iterable<MapEntry<Object, Rect>> get entries => _rects.entries;

  /// Sets (or with null, clears) [owner]'s rect. Listeners hear after the
  /// frame, so this is safe to call during paint.
  void report(Object owner, Rect? rect) {
    if (_rects[owner] == rect) return;
    if (rect == null) {
      _rects.remove(owner);
    } else {
      _rects[owner] = rect;
    }
    if (_pending) return;
    _pending = true;
    SchedulerBinding.instance
      ..addPostFrameCallback((_) {
        _pending = false;
        notifyListeners();
      })
      ..ensureVisualUpdate();
  }
}

/// The overhang a native view around [group] may take on each side without
/// covering any [keepOut] rect that does not already overlap the group.
EdgeInsets nativeOverhangFor(
  Rect group,
  Iterable<Rect> keepOut, {
  double max = kNativeOverhang,
}) {
  var l = max, t = max, r = max, b = max;
  for (final k in keepOut) {
    if (group.overlaps(k)) continue; // unavoidable
    final grown = Rect.fromLTRB(
      group.left - l,
      group.top - t,
      group.right + r,
      group.bottom + b,
    );
    if (!grown.overlaps(k)) continue;
    // Overhang left on each side if that side alone is trimmed; -1 when
    // trimming that side cannot clear k.
    final cuts = [
      k.right <= group.left ? group.left - k.right : -1.0,
      k.bottom <= group.top ? group.top - k.bottom : -1.0,
      k.left >= group.right ? k.left - group.right : -1.0,
      k.top >= group.bottom ? k.top - group.bottom : -1.0,
    ];
    var best = 0;
    for (var i = 1; i < 4; i++) {
      if (cuts[i] > cuts[best]) best = i;
    }
    final v = cuts[best].clamp(0.0, max);
    switch (best) {
      case 0:
        if (v < l) l = v;
      case 1:
        if (v < t) t = v;
      case 2:
        if (v < r) r = v;
      default:
        if (v < b) b = v;
    }
  }
  return EdgeInsets.fromLTRB(l, t, r, b);
}

/// Whether a native glass view for the group rendered by [box] would cover
/// shader glass that is not its own.
///
/// Trimming the overhang ([nativeOverhangFor]) clears a neighbour the group
/// itself does not reach, but not one it overlaps: a floating glass button
/// lifted over a shader tab bar covers it whatever the overhang. iOS then
/// moves the covered Flutter content into an overlay with no backdrop,
/// where the bar's glass renders as a flat grey rectangle. Such a group
/// draws shader glass instead, which composites with its neighbour.
///
/// Shader glass inside the group ([box]'s own descendants) is its own and
/// never blocks it, unless [descendants] is set. With [context] (the
/// group's), glass on a page below the group's own (the tab bar under a
/// sheet) does not block it either: iOS only moves what is painted after
/// the native view.
bool nativeGlassWouldCover(
  RenderBox? box, {
  BuildContext? context,
  bool descendants = false,
}) {
  if (box == null || !box.attached || !box.hasSize) return false;
  final entries = ShaderGlassKeepOut.instance.entries;
  if (entries.isEmpty) return false;
  final self = MatrixUtils.transformRect(
    box.getTransformTo(null),
    Offset.zero & box.size,
  );
  for (final MapEntry(key: owner, value: rect) in entries) {
    if (!self.overlaps(rect)) continue;
    if (!descendants && _isWithin(owner, box)) continue;
    if (context != null && _pageOf(owner, box, context) == _Page.below) {
      continue;
    }
    return true;
  }
  return false;
}

/// Whether shader glass floats over a scroll view around [context], as a
/// shader tab bar over the page it belongs to.
///
/// Whatever the scroll view holds can pass under that glass. Deciding for
/// the whole scroll view, instead of as each group gets there, keeps the
/// bar from turning grey on the way, keeps native views from being created
/// and dropped while scrolling, and spares the groups a chain of switches
/// (one group's shader glass would cover its native neighbours, and so on).
///
/// Glass inside the scroll view moves with the content and doesn't count,
/// nor does glass on another page (a sheet's, or a page sliding past).
bool shaderGlassFloatsOverScroll(BuildContext context) {
  final entries = ShaderGlassKeepOut.instance.entries;
  if (entries.isEmpty) return false;
  final self = context.findRenderObject();
  if (self == null) return false;
  var scrollable = context.findAncestorStateOfType<ScrollableState>();
  while (scrollable != null) {
    final view = scrollable.context.findRenderObject();
    // An overlay opened from a scroll view (a menu) is not in it.
    if (view is RenderBox &&
        view.attached &&
        view.hasSize &&
        _isWithin(self, view)) {
      final viewport = MatrixUtils.transformRect(
        view.getTransformTo(null),
        Offset.zero & view.size,
      );
      for (final MapEntry(key: owner, value: rect) in entries) {
        if (viewport.overlaps(rect) &&
            !_isWithin(owner, view) &&
            _pageOf(owner, view, context) == _Page.same) {
          return true;
        }
      }
    }
    scrollable = scrollable.context.findAncestorStateOfType<ScrollableState>();
  }
  return false;
}

/// Whether [owner] is [ancestor] or one of its descendants.
bool _isWithin(Object owner, RenderObject ancestor) {
  if (owner is! RenderObject) return false;
  for (RenderObject? n = owner; n != null; n = n.parent) {
    if (identical(n, ancestor)) return true;
  }
  return false;
}

/// Where some glass is relative to a box: on its page, or on an [Overlay]
/// entry (a route, a sheet, a menu) painted before or after the box's.
enum _Page { same, below, above }

/// [owner]'s page relative to [box], which is at or around [context].
_Page _pageOf(Object owner, RenderObject box, BuildContext context) {
  if (owner is! RenderObject) return _Page.same;
  // The child leading to [box], for each of its ancestors.
  final toBox = Map<RenderObject, RenderObject>.identity();
  for (RenderObject n = box; n.parent != null; n = n.parent!) {
    toBox[n.parent!] = n;
  }
  for (RenderObject n = owner; n.parent != null; n = n.parent!) {
    final parent = n.parent!;
    final mine = toBox[parent];
    if (mine == null) continue;
    // [parent] is the nearest common ancestor.
    if (identical(mine, n) || !_isOverlay(parent, context)) return _Page.same;
    var below = false;
    var found = false;
    parent.visitChildren((c) {
      if (found) return;
      if (identical(c, n)) below = found = true;
      if (identical(c, mine)) found = true;
    });
    return below ? _Page.below : _Page.above;
  }
  return _Page.same;
}

/// Whether [box] renders an [Overlay] around [context].
bool _isOverlay(RenderObject box, BuildContext context) {
  var overlay = context.findAncestorStateOfType<OverlayState>();
  while (overlay != null) {
    if (identical(overlay.context.findRenderObject(), box)) return true;
    overlay = overlay.context.findAncestorStateOfType<OverlayState>();
  }
  return false;
}

/// A Stack child placing [child] past its Stack on each side by the
/// overhang [nativeOverhangFor] allows.
class NativeOverhangSlot extends StatefulWidget {
  /// Creates the slot; must be a direct child of a Stack.
  const NativeOverhangSlot({super.key, required this.child});

  /// The native view.
  final Widget child;

  @override
  State<NativeOverhangSlot> createState() => _NativeOverhangSlotState();
}

class _NativeOverhangSlotState extends State<NativeOverhangSlot> {
  EdgeInsets _overhang = const EdgeInsets.all(kNativeOverhang);
  bool _scheduled = false;

  @override
  void initState() {
    super.initState();
    ShaderGlassKeepOut.instance.addListener(_check);
  }

  @override
  void dispose() {
    ShaderGlassKeepOut.instance.removeListener(_check);
    super.dispose();
  }

  void _check() {
    if (!mounted) return;
    final probe = context.findRenderObject();
    final stack = probe?.parent;
    if (stack is! RenderBox || !stack.attached || !stack.hasSize) return;
    final group = MatrixUtils.transformRect(
      stack.getTransformTo(null),
      Offset.zero & stack.size,
    );
    final next = nativeOverhangFor(group, ShaderGlassKeepOut.instance.rects);
    if (next != _overhang) setState(() => _overhang = next);
  }

  void _onPaint() {
    if (_scheduled) return;
    _scheduled = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _scheduled = false;
      _check();
    });
  }

  @override
  Widget build(BuildContext context) => Positioned(
    left: -_overhang.left,
    top: -_overhang.top,
    right: -_overhang.right,
    bottom: -_overhang.bottom,
    child: _PaintProbe(onPaint: _onPaint, child: widget.child),
  );
}

class _PaintProbe extends SingleChildRenderObjectWidget {
  const _PaintProbe({required this.onPaint, super.child});

  final VoidCallback onPaint;

  @override
  _RenderPaintProbe createRenderObject(BuildContext context) =>
      _RenderPaintProbe(onPaint);

  @override
  void updateRenderObject(BuildContext context, _RenderPaintProbe r) =>
      r.onPaint = onPaint;
}

class _RenderPaintProbe extends RenderProxyBox {
  _RenderPaintProbe(this.onPaint);

  VoidCallback onPaint;

  @override
  void paint(PaintingContext context, Offset offset) {
    onPaint();
    super.paint(context, offset);
  }
}
