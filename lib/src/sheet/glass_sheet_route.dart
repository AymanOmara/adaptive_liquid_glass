import 'package:cupertino_ui/cupertino_ui.dart';

import '../core/glass.dart';
import '../core/glass_colors.dart';
import '../core/glass_render_mode.dart';
import '../core/ios_page_text.dart';
import 'glass_sheet_detent.dart';
import 'glass_sheet_frame.dart';

/// The modal route [showGlassSheet] pushes: a dimmed page and a
/// [GlassSheetFrame] sliding up from the bottom. Needs no Material.
class GlassSheetRoute<T> extends PopupRoute<T> {
  /// Creates the route.
  GlassSheetRoute({
    required this.builder,
    required this.detents,
    required this.initialDetent,
    required this.showGrabber,
    required this.isDismissible,
    this.enableDrag = true,
    this.maxHeightFactor,
    this.cornerRadius,
    this.grabberSize,
    this.glass,
    this.mode,
    this.contentSurface,
    this.capturedThemes,
    this.barrierLabel,
    this.scrollable = false,
    super.settings,
  });

  /// Builds the sheet's content.
  final WidgetBuilder builder;

  /// See [GlassSheetFrame.scrollable].
  final bool scrollable;

  /// See [GlassSheetFrame.detents].
  final List<GlassSheetDetent> detents;

  /// See [GlassSheetFrame.initialDetent].
  final int initialDetent;

  /// See [GlassSheetFrame.showGrabber].
  final bool showGrabber;

  /// Whether a tap outside or a drag down dismisses the sheet.
  final bool isDismissible;

  /// See [GlassSheetFrame.enableDrag].
  final bool enableDrag;

  /// See [GlassSheetFrame.maxHeightFactor].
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

  /// Themes captured from the presenting context, wrapped around the page
  /// so it draws in the caller's appearance; null uses the navigator's.
  final CapturedThemes? capturedThemes;

  @override
  final String? barrierLabel;

  @override
  bool get barrierDismissible => isDismissible;

  @override
  Color get barrierColor => GlassColors.sheetBarrier;

  @override
  Duration get transitionDuration => const Duration(milliseconds: 400);

  @override
  Duration get reverseTransitionDuration => const Duration(milliseconds: 300);

  @override
  Widget buildPage(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
  ) {
    final page = iosPageText(
      GlassSheetFrame(
        detents: detents,
        initialDetent: initialDetent,
        showGrabber: showGrabber,
        isDismissible: isDismissible,
        enableDrag: enableDrag,
        maxHeightFactor: maxHeightFactor,
        cornerRadius: cornerRadius,
        grabberSize: grabberSize,
        glass: glass,
        mode: mode,
        contentSurface: contentSurface,
        scrollable: scrollable,
        onDismiss: () {
          // A drag can end after the app closed the sheet, or pushed
          // something over it: never pop another route.
          if (isCurrent) {
            navigator?.pop();
          } else if (isActive) {
            navigator?.removeRoute(this);
          }
        },
        child: Builder(builder: builder),
      ),
    );
    return capturedThemes?.wrap(page) ?? page;
  }

  @override
  Widget buildTransitions(
    BuildContext context,
    Animation<double> animation,
    Animation<double> secondaryAnimation,
    Widget child,
  ) {
    final curve = CurvedAnimation(
      parent: animation,
      curve: Curves.easeOutCubic,
      reverseCurve: Curves.easeInCubic,
    );
    // iOS cross-fades under Reduce Motion instead of sliding.
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      return FadeTransition(opacity: curve, child: child);
    }
    return SlideTransition(
      position: Tween(
        begin: const Offset(0, 1),
        end: Offset.zero,
      ).animate(curve),
      child: child,
    );
  }
}
