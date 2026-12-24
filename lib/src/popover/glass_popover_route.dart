import 'dart:math' as math;

import 'package:flutter/widgets.dart';

import '../core/glass_colors.dart';
import '../core/glass_render_mode.dart';
import '../core/glass_shape.dart';
import '../core/ios_page_text.dart';
import '../group/glass_group.dart';
import '../liquid_glass.dart';
import 'anchor_tracker.dart';
import 'glass_popover_layout.dart';
import 'popover_metrics.dart';

/// The route [showGlassPopover] pushes: a glass bubble over its anchor;
/// a tap outside closes it.
class GlassPopoverRoute<T> extends PopupRoute<T> {
  /// Creates the route.
  GlassPopoverRoute({
    required this.anchor,
    required this.builder,
    this.measureAnchor,
    this.overlap = PopoverMetrics.overlap,
    this.mode,
    this.capturedThemes,
    this.barrierLabel,
    this.semanticLabel,
  });

  /// How far below the anchor's top the bubble starts.
  final double overlap;

  /// The anchor's rectangle in global coordinates.
  Rect anchor;

  /// Finds [anchor] again after the window changes; null, or returning
  /// null (the anchor has gone), keeps the last one.
  final Rect? Function()? measureAnchor;

  /// Builds the popover's content.
  final WidgetBuilder builder;

  /// The rendering path.
  final GlassRenderMode? mode;

  /// Themes captured from the presenting context, wrapped around the page
  /// so it draws in the caller's appearance; null uses the navigator's.
  final CapturedThemes? capturedThemes;

  @override
  final String? barrierLabel;

  /// What assistive tech reads for the popover; it names the route.
  final String? semanticLabel;

  @override
  bool get barrierDismissible => true;

  /// SwiftUI leaves the page undimmed behind a popover.
  @override
  Color get barrierColor => GlassColors.transparent;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 250);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final page = AnchorTracker(
      measure: () => anchor = measureAnchor?.call() ?? anchor,
      builder: _page,
    );
    return capturedThemes?.wrap(page) ?? page;
  }

  Widget _page(BuildContext context) {
    final padding = MediaQuery.paddingOf(context);
    final keyboard = MediaQuery.viewInsetsOf(context).bottom;
    return iosPageText(
      CustomSingleChildLayout(
        delegate: GlassPopoverLayout(
          anchor: anchor,
          padding: padding.copyWith(bottom: math.max(padding.bottom, keyboard)),
          overlap: overlap,
        ),
        // Its own route scope, so screen readers start inside it.
        child: Semantics(
          scopesRoute: true,
          explicitChildNodes: true,
          namesRoute: semanticLabel != null ? true : null,
          label: semanticLabel,
          child: GlassGroup(
            mode: mode,
            child: LiquidGlass(
              mode: mode,
              shape: const GlassShape.rect(PopoverMetrics.cornerRadius),
              // SwiftUI's popover text is the plain label colour.
              adaptiveForeground: false,
              padding: const EdgeInsets.symmetric(
                vertical: PopoverMetrics.verticalInset,
              ),
              // SwiftUI's iPhone popover sets its plain text semibold
              // (measured from the popover-iphone-swiftui capture).
              child: DefaultTextStyle.merge(
                style: const TextStyle(fontWeight: PopoverMetrics.textWeight),
                child: Builder(builder: builder),
              ),
            ),
          ),
        ),
      ),
    );
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    // Reduce Motion: fade without scaling.
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return FadeTransition(opacity: animation, child: child);
    }
    final curve = CurvedAnimation(parent: animation, curve: Curves.easeOut);
    return FadeTransition(
      opacity: curve,
      child: ScaleTransition(
        scale: Tween(begin: 0.6, end: 1.0).animate(curve),
        alignment: Alignment.topCenter,
        child: child,
      ),
    );
  }
}
