import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/scheduler.dart' show SchedulerBinding;
import 'package:material_ui/material_ui.dart' show Material, Theme;

import '../core/effective_glass_mode.dart';
import '../core/glass_colors.dart';
import '../core/glass_mode_builder.dart';
import '../core/glass_render_mode.dart';
import '../core/ios_page_text.dart';
import '../popover/anchor_tracker.dart';
import 'glass_tip.dart';
import 'glass_tip_controller.dart';
import 'tip_body.dart';
import 'tip_metrics.dart';

/// A tip that points at [child], like TipKit's `.popoverTip`: once [child]
/// is laid out, a bubble with an arrow opens above it (below when there is
/// no room), unless the [controller] is dismissed.
///
/// ```dart
/// GlassPopoverTip(
///   tip: favoriteTip,
///   controller: favoriteTipController,
///   child: GlassButton.icon(icon: CupertinoIcons.star, onPressed: save),
/// )
/// ```
///
/// The close button and a tap outside dismiss the [controller] with
/// [GlassTipDismissReason.closed]; dismissing it elsewhere (say, from an
/// action) closes the bubble, and resetting it opens the bubble again.
/// Removing this widget closes the bubble without dismissing. Like
/// TipKit's, the bubble is opaque, not glass. On the Material path it is
/// a Material 3 card without an arrow.
class GlassPopoverTip extends StatefulWidget {
  /// Creates a popover tip anchored to [child].
  const GlassPopoverTip({
    super.key,
    required this.tip,
    this.controller,
    this.closeLabel = 'Close',
    this.mode,
    required this.child,
  });

  /// What the tip says.
  final GlassTip tip;

  /// Whether the tip shows; persist it through
  /// [GlassTipController.onDismissed].
  final GlassTipController? controller;

  /// The close button's accessibility label; pass your localised "Close".
  final String closeLabel;

  /// The rendering path; see [GlassRenderMode].
  final GlassRenderMode? mode;

  /// The widget the tip points at.
  final Widget child;

  @override
  State<GlassPopoverTip> createState() => _GlassPopoverTipState();
}

class _GlassPopoverTipState extends State<GlassPopoverTip> {
  GlassTipController? _local;
  _TipRoute? _route;
  bool _opening = false;

  GlassTipController get _controller =>
      widget.controller ?? (_local ??= GlassTipController());

  @override
  void initState() {
    super.initState();
    _controller.addListener(_changed);
    _scheduleOpen();
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    // A waiting tip is tried again when its page comes back on top, or
    // stops being hidden.
    ModalRoute.isCurrentOf(context);
    Visibility.of(context);
    TickerMode.valuesOf(context);
    _scheduleOpen();
  }

  @override
  void didUpdateWidget(GlassPopoverTip oldWidget) {
    super.didUpdateWidget(oldWidget);
    _update();
    final old = oldWidget.controller ?? _local;
    if (!identical(old, _controller)) {
      old?.removeListener(_changed);
      _controller.addListener(_changed);
      _changed();
    }
  }

  /// Hands the open bubble the widget's new content.
  void _update() {
    final route = _route;
    if (route == null ||
        (identical(route.tip, widget.tip) &&
            route.closeLabel == widget.closeLabel &&
            route.mode == widget.mode)) {
      return;
    }
    // After the frame: the route cannot be rebuilt during this build.
    WidgetsBinding.instance.addPostFrameCallback((_) {
      if (!mounted || !identical(_route, route) || !route.isActive) return;
      route
        ..tip = widget.tip
        ..closeLabel = widget.closeLabel
        ..mode = widget.mode
        ..changedExternalState();
    });
  }

  @override
  void dispose() {
    _controller.removeListener(_changed);
    // The tree is locked while a widget goes: popping rebuilds the page.
    if (_route != null) {
      SchedulerBinding.instance.addPostFrameCallback((_) => _close());
    }
    _local?.dispose();
    super.dispose();
  }

  void _changed() {
    if (_controller.isDismissed) {
      _close();
    } else {
      _scheduleOpen();
    }
  }

  void _scheduleOpen() {
    if (_opening || _route != null || _controller.isDismissed) return;
    _opening = true;
    WidgetsBinding.instance.addPostFrameCallback((_) {
      _opening = false;
      if (mounted) _open();
    });
    WidgetsBinding.instance.ensureVisualUpdate();
  }

  /// Where [GlassPopoverTip.child] is in [navigator]'s overlay.
  Rect? _anchor(NavigatorState navigator) {
    if (!mounted || !navigator.mounted) return null;
    final box = context.findRenderObject() as RenderBox?;
    if (box == null || !box.hasSize) return null;
    return MatrixUtils.transformRect(
      box.getTransformTo(navigator.overlay?.context.findRenderObject()),
      Offset.zero & box.size,
    );
  }

  void _open() {
    if (_route != null || _controller.isDismissed) return;
    // One tip at a time, none over another page, none from a hidden one.
    // Asked of the route itself: a tip pushed in this very frame counts.
    if (!(ModalRoute.of(context)?.isCurrent ?? true) ||
        !Visibility.of(context) ||
        !TickerMode.valuesOf(context).enabled) {
      return;
    }
    final navigator = Navigator.maybeOf(context);
    if (navigator == null) return;
    final anchor = _anchor(navigator);
    if (anchor == null) return;
    final route = _TipRoute(
      anchor: anchor,
      measureAnchor: () => _anchor(navigator),
      tip: widget.tip,
      closeLabel: widget.closeLabel,
      mode: widget.mode,
      // Not the controller of now: the widget may be given another.
      onClose: () => _controller.dismiss(),
      textDirection: Directionality.of(context),
      capturedThemes: InheritedTheme.capture(
        from: context,
        to: navigator.context,
      ),
    );
    _route = route;
    navigator.push(route).then((_) {
      if (identical(_route, route)) _route = null;
      // A tap outside pops the route; that dismisses, as TipKit's does.
      // A route removed with its page (a sign-out) was not popped.
      if (!route.closedByOwner && route.wasPopped) _controller.dismiss();
    });
  }

  void _close() {
    final route = _route;
    if (route == null) return;
    _route = null;
    route.closedByOwner = true;
    final navigator = route.navigator;
    if (navigator == null || !route.isActive) return;
    if (route.isCurrent) {
      navigator.pop();
    } else {
      navigator.removeRoute(route);
    }
  }

  @override
  Widget build(BuildContext context) => widget.child;
}

/// The popover route: an undimmed, tap-outside-to-dismiss layer with the
/// bubble beside the anchor.
class _TipRoute extends PopupRoute<void> {
  _TipRoute({
    required this.anchor,
    required this.measureAnchor,
    required this.tip,
    required this.closeLabel,
    required this.mode,
    required this.onClose,
    required this.textDirection,
    required this.capturedThemes,
  });

  Rect anchor;
  final Rect? Function() measureAnchor;
  GlassTip tip;
  String closeLabel;
  GlassRenderMode? mode;
  final VoidCallback onClose;
  final TextDirection textDirection;
  final CapturedThemes capturedThemes;

  /// Whether the owning widget closed it (no dismissal follows).
  bool closedByOwner = false;

  /// Whether it was popped: a tap outside, the close button or going back.
  bool wasPopped = false;

  @override
  bool didPop(void result) {
    wasPopped = true;
    return super.didPop(result);
  }

  @override
  bool get barrierDismissible => true;

  @override
  Color get barrierColor => GlassColors.transparent;

  @override
  String? get barrierLabel => closeLabel;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 250);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) => capturedThemes.wrap(
    // The anchor's direction, which a route under the navigator may not
    // inherit.
    Directionality(
      textDirection: textDirection,
      child: iosPageText(
        GlassModeBuilder(
          mode: mode,
          builder: (context, effective) => AnchorTracker(
            measure: () => anchor = measureAnchor() ?? anchor,
            builder: (context) => _TipBubble(
              anchor: anchor,
              animation: animation,
              material: effective == EffectiveGlassMode.material,
              child: TipBody(
                tip: tip,
                onClose: onClose,
                closeLabel: closeLabel,
                material: effective == EffectiveGlassMode.material,
              ),
            ),
          ),
        ),
      ),
    ),
  );
}

/// The bubble, placed beside [anchor] and animated in from its arrow.
class _TipBubble extends StatelessWidget {
  const _TipBubble({
    required this.anchor,
    required this.animation,
    required this.material,
    required this.child,
  });

  final Rect anchor;
  final Animation<double> animation;
  final bool material;
  final Widget child;

  // Laid out in the navigator's size, which a nested one does not share
  // with the screen.
  @override
  Widget build(BuildContext context) => LayoutBuilder(
    builder: (context, constraints) => _place(context, constraints.biggest),
  );

  Widget _place(BuildContext context, Size screen) {
    final padding = MediaQuery.paddingOf(context);
    const margin = TipMetrics.popoverScreenMargin;
    final width = math.min(
      screen.width - 2 * margin,
      TipMetrics.popoverMaxWidth,
    );
    final left = (anchor.center.dx - width / 2)
        .clamp(margin, math.max(margin, screen.width - margin - width))
        .toDouble();
    // Above when a tip fits there (larger text needs more room), or when
    // there is more room above than below.
    final textScale = MediaQuery.textScalerOf(context).scale(100) / 100;
    final roomAbove = anchor.top - padding.top;
    final above =
        roomAbove >= TipMetrics.popoverAboveRoom * math.max(1, textScale) ||
        roomAbove >= screen.height - padding.bottom - anchor.bottom;
    final arrowHeight = material ? 0.0 : TipMetrics.arrowHeight;
    final gap = material ? 8.0 : TipMetrics.arrowGap;
    final arrowX = (anchor.center.dx - left)
        .clamp(
          TipMetrics.cornerRadius + TipMetrics.arrowWidth / 2,
          width - TipMetrics.cornerRadius - TipMetrics.arrowWidth / 2,
        )
        .toDouble();

    // Each side keeps room for a tip, even for an anchor off the screen.
    double edge(double wanted, double opposite) => wanted.clamp(
      0.0,
      math.max(0.0, screen.height - opposite - TipMetrics.popoverAboveRoom),
    );
    final top = above
        ? padding.top + margin
        : edge(anchor.bottom + gap, padding.bottom + margin);
    final bottom = above
        ? edge(screen.height - anchor.top + gap, padding.top + margin)
        : padding.bottom + margin;

    final Widget bubble;
    if (material) {
      final scheme = Theme.of(context).colorScheme;
      bubble = Material(
        color: scheme.surfaceContainerHigh,
        elevation: 3,
        borderRadius: BorderRadius.circular(12),
        clipBehavior: Clip.antiAlias,
        child: SingleChildScrollView(primary: false, child: child),
      );
    } else {
      bubble = DecoratedBox(
        decoration: ShapeDecoration(
          color: CupertinoDynamicColor.resolve(
            TipMetrics.popoverBackground,
            context,
          ),
          shadows: const [
            BoxShadow(
              color: TipMetrics.popoverShadow,
              blurRadius: 40,
              offset: Offset(0, 8),
            ),
          ],
          shape: _BubbleBorder(arrowX: arrowX, above: above),
        ),
        child: Padding(
          padding: EdgeInsets.only(
            top: above ? 0 : arrowHeight,
            bottom: above ? arrowHeight : 0,
          ),
          child: SingleChildScrollView(primary: false, child: child),
        ),
      );
    }

    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    final curved = CurvedAnimation(parent: animation, curve: Curves.easeOut);
    Widget animated = FadeTransition(opacity: curved, child: bubble);
    if (!reduceMotion) {
      animated = ScaleTransition(
        scale: Tween(begin: 0.6, end: 1.0).animate(curved),
        alignment: Alignment(arrowX / width * 2 - 1, above ? 1 : -1),
        child: animated,
      );
    }
    final content = Semantics(
      scopesRoute: true,
      explicitChildNodes: true,
      child: animated,
    );
    return Stack(
      children: [
        // Bounded by the safe area: a tip taller than its side scrolls.
        Positioned(
          left: left,
          width: width,
          top: top,
          bottom: bottom,
          child: Align(
            alignment: above ? Alignment.bottomCenter : Alignment.topCenter,
            child: content,
          ),
        ),
      ],
    );
  }
}

/// A rounded rectangle with an arrow on its top or bottom edge at [arrowX].
class _BubbleBorder extends ShapeBorder {
  const _BubbleBorder({required this.arrowX, required this.above});

  final double arrowX;
  final bool above;

  @override
  EdgeInsetsGeometry get dimensions => EdgeInsets.zero;

  @override
  Path getInnerPath(Rect rect, {TextDirection? textDirection}) =>
      getOuterPath(rect, textDirection: textDirection);

  @override
  Path getOuterPath(Rect rect, {TextDirection? textDirection}) {
    const h = TipMetrics.arrowHeight;
    const half = TipMetrics.arrowWidth / 2;
    final body = above
        ? Rect.fromLTRB(rect.left, rect.top, rect.right, rect.bottom - h)
        : Rect.fromLTRB(rect.left, rect.top + h, rect.right, rect.bottom);
    final x = rect.left + arrowX;
    final baseY = above ? body.bottom : body.top;
    final tipY = above ? rect.bottom : rect.top;
    // A softened triangle: straight flanks, a rounded point.
    const round = 0.18;
    final arrow = Path()
      ..moveTo(x - half, baseY)
      ..lineTo(x - half * round, tipY + (baseY - tipY) * round)
      ..quadraticBezierTo(
        x,
        tipY,
        x + half * round,
        tipY + (baseY - tipY) * round,
      )
      ..lineTo(x + half, baseY)
      ..close();
    return Path.combine(
      PathOperation.union,
      Path()..addRRect(
        RRect.fromRectAndRadius(
          body,
          const Radius.circular(TipMetrics.cornerRadius),
        ),
      ),
      arrow,
    );
  }

  @override
  void paint(Canvas canvas, Rect rect, {TextDirection? textDirection}) {}

  @override
  ShapeBorder scale(double t) => this;

  @override
  bool operator ==(Object other) =>
      other is _BubbleBorder && other.arrowX == arrowX && other.above == above;

  @override
  int get hashCode => Object.hash(arrowX, above);
}
