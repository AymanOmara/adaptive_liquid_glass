import 'package:flutter/widgets.dart';

/// What a sheet offers the list inside it, so a drag on the list can move
/// the sheet first.
abstract interface class SheetScrollTarget {
  /// Whether the sheet is at its highest detent, so an upward drag
  /// scrolls the list rather than growing the sheet.
  bool get sheetExpanded;

  /// Moves the sheet by a finger movement of [dy] (down is positive) and
  /// returns what is left for the list: the part of an upward drag past
  /// the highest detent.
  double sheetDragBy(double dy);

  /// The finger lifted while the sheet was moving, at [dyVelocity] pixels
  /// a second (down is positive): settle on a detent or close.
  void sheetRelease(double dyVelocity);
}

/// A [ScrollController] whose list hands drags to its sheet: a drag down
/// with the list at its top shrinks (or closes) the sheet, and a drag up
/// grows the sheet to its highest detent before the list scrolls, as
/// UISheetPresentationController does with a scroll view.
class SheetScrollController extends ScrollController {
  /// A controller for a list inside the sheet [target].
  SheetScrollController(this.target, {super.debugLabel});

  /// The sheet the list hands drags to.
  final SheetScrollTarget target;

  @override
  ScrollPosition createScrollPosition(
    ScrollPhysics physics,
    ScrollContext context,
    ScrollPosition? oldPosition,
  ) => _SheetScrollPosition(
    physics: physics,
    context: context,
    oldPosition: oldPosition,
    target: target,
  );
}

class _SheetScrollPosition extends ScrollPositionWithSingleContext {
  _SheetScrollPosition({
    required super.physics,
    required super.context,
    super.oldPosition,
    required this.target,
  });

  final SheetScrollTarget target;

  /// Whether the drag under way has moved the sheet.
  bool _movingSheet = false;

  bool get _atTop => pixels <= minScrollExtent;

  @override
  void applyUserOffset(double delta) {
    // delta > 0: the finger moves down.
    final toSheet =
        _movingSheet ||
        (delta > 0 && _atTop) ||
        (delta < 0 && !target.sheetExpanded);
    if (!toSheet) return super.applyUserOffset(delta);
    _movingSheet = true;
    final rest = target.sheetDragBy(delta);
    if (rest != 0) super.applyUserOffset(rest);
  }

  @override
  void goBallistic(double velocity) {
    if (!_movingSheet) return super.goBallistic(velocity);
    _movingSheet = false;
    // A scroll velocity is positive toward the list's end, the finger
    // moving up.
    target.sheetRelease(-velocity);
    super.goBallistic(0);
  }
}

/// Puts a sheet's [SheetScrollController] where the sheet's content can
/// find it.
class SheetScrollScope extends InheritedWidget {
  /// Offers [controller] to [child].
  const SheetScrollScope({
    super.key,
    required this.controller,
    required super.child,
  });

  /// The sheet's controller.
  final ScrollController controller;

  /// The controller of the nearest enclosing sheet that offers one.
  static ScrollController? maybeOf(BuildContext context) => context
      .dependOnInheritedWidgetOfExactType<SheetScrollScope>()
      ?.controller;

  @override
  bool updateShouldNotify(SheetScrollScope oldWidget) =>
      controller != oldWidget.controller;
}
