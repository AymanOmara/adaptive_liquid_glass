import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show listEquals;
import 'package:flutter/gestures.dart' show VerticalDragGestureRecognizer;
import 'package:flutter/physics.dart';

import '../core/glass.dart';
import '../core/glass_render_mode.dart';
import 'glass_sheet.dart';
import 'glass_sheet_detent.dart';
import 'measure_height.dart';
import 'sheet_expansion.dart';
import 'sheet_metrics.dart';
import 'sheet_scroll.dart';

/// A presented sheet: rests at one of its [detents], follows a vertical
/// drag between them, and is dismissed by a drag (or fling) below the
/// lowest. Without detents it is as tall as its content and only drags
/// down to dismiss.
///
/// The sheet stays above the keyboard: it rises by the keyboard's height,
/// no higher than the large detent, its content is inset by it (so the
/// content's `MediaQuery.viewInsets.bottom` is zero), and it returns to
/// its detent when the keyboard goes. Dragging it down puts the keyboard
/// away.
class GlassSheetFrame extends StatefulWidget {
  /// Creates the frame.
  const GlassSheetFrame({
    super.key,
    required this.child,
    required this.detents,
    required this.initialDetent,
    required this.onDismiss,
    required this.showGrabber,
    required this.isDismissible,
    this.enableDrag = true,
    this.maxHeightFactor,
    this.cornerRadius,
    this.grabberSize,
    this.glass,
    this.mode,
    this.contentSurface,
    this.scrollable = false,
  });

  /// The sheet's content.
  final Widget child;

  /// The heights the sheet rests at, lowest first; empty sizes it to its
  /// content.
  final List<GlassSheetDetent> detents;

  /// The index into [detents] the sheet opens at.
  final int initialDetent;

  /// Called when a drag dismisses the sheet.
  final VoidCallback onDismiss;

  /// Whether the sheet has a grabber.
  final bool showGrabber;

  /// Whether a drag down may dismiss the sheet.
  final bool isDismissible;

  /// Whether the sheet follows a vertical drag at all: false keeps it at
  /// its detent, with no drag to dismiss.
  final bool enableDrag;

  /// Caps the whole sheet (grabber and bottom inset included) at this
  /// fraction of the screen's height; null caps it at the large detent.
  final double? maxHeightFactor;

  /// See [GlassSheet.cornerRadius].
  final double? cornerRadius;

  /// See [GlassSheet.grabberSize].
  final Size? grabberSize;

  /// The sheet's glass.
  final Glass? glass;

  /// See [GlassSheet.contentSurface].
  final Color? contentSurface;

  /// The rendering path.
  final GlassRenderMode? mode;

  /// Whether [child] can find a [SheetScrollController] (through
  /// [SheetScrollScope]) whose list hands drags to the sheet.
  final bool scrollable;

  @override
  State<GlassSheetFrame> createState() => _GlassSheetFrameState();
}

class _GlassSheetFrameState extends State<GlassSheetFrame>
    with SingleTickerProviderStateMixin
    implements SheetScrollTarget {
  /// The sheet's height above the screen's bottom, or (without detents)
  /// its drag offset below its resting place.
  late final AnimationController _height;

  /// The controller a scrollable sheet's list uses.
  late final SheetScrollController _scroll = SheetScrollController(this);

  bool _placed = false;
  List<double> _stops = const [];
  double _contentHeight = 0;

  /// The detent the sheet rests at or is on its way to, in [_stops]. Kept
  /// as an index: two detents can be equally tall in landscape.
  int _rest = 0;

  /// The keyboard's height, and the highest a sheet may rise over it.
  double _keyboard = 0;
  double _limit = 0;

  bool get _sized => widget.detents.isEmpty;

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  // Created here, not lazily: one first read in dispose would create
  // its ticker on a deactivated element.
  @override
  void initState() {
    super.initState();
    _height = AnimationController.unbounded(vsync: this);
  }

  @override
  void dispose() {
    _height.dispose();
    _scroll.dispose();
    super.dispose();
  }

  @override
  bool get sheetExpanded => _sized
      ? _height.value <= 0.5
      : _stops.isEmpty || _raised(_height.value) >= _raised(_stops.last) - 0.5;

  /// The height on screen of a sheet resting [height] tall: the keyboard
  /// pushes it up as far as the large detent.
  double _raised(double height) =>
      math.max(height, math.min(height + _keyboard, _limit));

  /// A drag down puts the keyboard away: the sheet cannot follow the
  /// finger while the keyboard holds it up.
  void _closeKeyboard() {
    final focus = FocusManager.instance.primaryFocus;
    if (_keyboard > 0 && focus is! FocusScopeNode) focus?.unfocus();
  }

  @override
  double sheetDragBy(double dy) {
    _height.stop();
    if (dy > 0) _closeKeyboard();
    if (_sized) {
      // The sheet is offset down by _height; it rises no higher than 0.
      final next = _height.value + dy;
      if (next < 0) {
        _height.value = 0;
        return next;
      }
      _height.value = next;
      return 0;
    }
    // How much further up the sheet can visibly go: less with the keyboard
    // holding it up, and then the rest of the drag is the list's.
    final top = _stops.last;
    final room = _raised(top) - _raised(_height.value);
    if (-dy > room) {
      _height.value = top;
      return dy + room;
    }
    _height.value -= dy;
    return 0;
  }

  @override
  void sheetRelease(double dyVelocity) => _end(
    DragEndDetails(
      velocity: Velocity(pixelsPerSecond: Offset(0, dyVelocity)),
      primaryVelocity: dyVelocity,
    ),
  );

  /// The content, inset by the keyboard. Its own `viewInsets` are cleared
  /// so that nothing inside makes room for the keyboard a second time.
  Widget _child(BuildContext context) => Padding(
    padding: EdgeInsets.only(bottom: _keyboard),
    child: MediaQuery.removeViewInsets(
      context: context,
      removeBottom: true,
      child: widget.scrollable
          ? SheetScrollScope(controller: _scroll, child: widget.child)
          : widget.child,
    ),
  );

  void _spring(double target, double velocity) {
    if (_reduceMotion) {
      _height.value = target;
      return;
    }
    _height
        .animateWith(
          SpringSimulation(
            SheetMetrics.spring,
            _height.value,
            target,
            velocity,
          ),
        )
        .whenComplete(() {
          if (mounted) _height.value = target;
        });
  }

  void _drag(DragUpdateDetails d) {
    _height.stop();
    if (d.delta.dy > 0) _closeKeyboard();
    if (_sized) {
      // Down only, with resistance upwards.
      final next = _height.value + d.delta.dy;
      _height.value = next < 0 ? next * 0.3 : next;
      return;
    }
    var next = _height.value - d.delta.dy;
    final top = _stops.last;
    if (next > top) next = top + (next - top) * 0.3;
    _height.value = next;
  }

  void _end(DragEndDetails d) {
    final v = d.velocity.pixelsPerSecond.dy;
    if (_sized) {
      final dismiss =
          widget.isDismissible &&
          (v > SheetMetrics.flingVelocity ||
              _height.value > _contentHeight * SheetMetrics.dismissFraction);
      return dismiss ? widget.onDismiss() : _spring(0, -v);
    }
    final h = _height.value;
    final lowest = _stops.first;
    if (widget.isDismissible &&
        (h < lowest * (1 - SheetMetrics.dismissFraction) ||
            (v > SheetMetrics.flingVelocity && h <= lowest + 1))) {
      return widget.onDismiss();
    }
    double target;
    if (v.abs() > SheetMetrics.flingVelocity) {
      // A fling goes to the next detent in its direction.
      target = v < 0
          ? _stops.firstWhere((s) => s > h + 1, orElse: () => _stops.last)
          : _stops.lastWhere((s) => s < h - 1, orElse: () => _stops.first);
    } else {
      target = _stops.reduce((a, b) => (a - h).abs() < (b - h).abs() ? a : b);
    }
    if (_stops[_rest] != target) _rest = _stops.indexOf(target);
    _spring(target, -v);
  }

  /// The screen changed size (a rotation, a resized window): stay at the
  /// same detent, which now has another height.
  void _follow() {
    final target = _stops[_rest];
    // After the frame: the controller's listeners cannot rebuild during it.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (mounted) _height.value = target;
    });
  }

  @override
  Widget build(BuildContext context) {
    final media = MediaQuery.of(context);
    final size = media.size;
    final top = media.padding.top;
    final factor = widget.maxHeightFactor;
    final cap = factor == null
        ? size.height
        : (factor * size.height).clamp(0.0, size.height);
    _keyboard = media.viewInsets.bottom;
    _limit = size.height - top;
    final gestures = <Type, GestureRecognizerFactory>{
      if (widget.enableDrag)
        VerticalDragGestureRecognizer:
            GestureRecognizerFactoryWithHandlers<VerticalDragGestureRecognizer>(
              VerticalDragGestureRecognizer.new,
              (r) => r
                ..onUpdate = _drag
                ..onEnd = _end,
            ),
    };
    if (_sized) {
      return AnimatedBuilder(
        animation: _height,
        builder: (context, child) =>
            Transform.translate(offset: Offset(0, _height.value), child: child),
        // Only the sheet takes the drag: taps around it reach the barrier.
        child: Align(
          alignment: Alignment.bottomCenter,
          child: ConstrainedBox(
            constraints: BoxConstraints(
              maxHeight: math.min(cap + _keyboard, _limit),
            ),
            child: RawGestureDetector(
              gestures: gestures,
              behavior: HitTestBehavior.opaque,
              child: MeasureHeight(
                onHeight: (h) => _contentHeight = h,
                child: GlassSheet(
                  showGrabber: widget.showGrabber,
                  cornerRadius: widget.cornerRadius,
                  grabberSize: widget.grabberSize,
                  glass: widget.glass,
                  mode: widget.mode,
                  contentSurface: widget.contentSurface,
                  child: _child(context),
                ),
              ),
            ),
          ),
        ),
      );
    }
    final chrome =
        SheetMetrics.inset +
        (widget.showGrabber
            ? SheetMetrics.grabberTop +
                  (widget.grabberSize?.height ?? SheetMetrics.grabberHeight)
            : 0);
    final heights = [
      for (final d in widget.detents)
        d.resolve(size, top, chrome: chrome).clamp(0.0, cap),
    ];
    final old = _stops;
    _stops = [...heights]..sort();
    if (!_placed) {
      // initialDetent counts in the order the detents were given.
      final initial = widget.initialDetent.clamp(0, heights.length - 1);
      _height.value = heights[initial];
      // Its place among the sorted ones, after any equally tall before it.
      for (var i = 0; i < heights.length; i++) {
        if (heights[i] < heights[initial] ||
            (heights[i] == heights[initial] && i < initial)) {
          _rest++;
        }
      }
      _placed = true;
    } else if (old.length == _stops.length && !listEquals(old, _stops)) {
      _follow();
    }
    final medium = GlassSheetDetent.medium.resolve(size, top);
    final large = GlassSheetDetent.large.resolve(size, top);
    return AnimatedBuilder(
      animation: _height,
      builder: (context, _) {
        final h = _height.value.clamp(0.0, cap);
        // Below its lowest detent the sheet slides down whole, as iOS's
        // does: shrinking it would squeeze its content.
        final shown = math.max(_raised(h), _raised(_stops.first));
        final sunk = shown - _raised(h);
        final expansion = sheetExpansion(
          h,
          _stops,
          medium: medium,
          large: large,
        );
        return Align(
          alignment: Alignment.bottomCenter,
          child: Transform.translate(
            offset: Offset(0, sunk),
            child: SizedBox(
              height: shown,
              width: size.width,
              child: RawGestureDetector(
                gestures: gestures,
                behavior: HitTestBehavior.opaque,
                child: GlassSheet(
                  showGrabber: widget.showGrabber,
                  cornerRadius: widget.cornerRadius,
                  grabberSize: widget.grabberSize,
                  expansion: expansion,
                  glass: widget.glass,
                  mode: widget.mode,
                  contentSurface: widget.contentSurface,
                  child: _child(this.context),
                ),
              ),
            ),
          ),
        );
      },
    );
  }
}
