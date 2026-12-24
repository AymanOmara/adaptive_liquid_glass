import 'package:material_ui/material_ui.dart';

import '../core/cupertino_l10n.dart';
import '../core/effective_glass_mode.dart';
import '../core/glass_render_mode.dart';
import '../core/legacy_surface.dart';
import '../core/liquid_glass_theme.dart';
import '../core/render_mode_resolver.dart';
import '../platform/glass_platform.dart';
import 'glass_sheet_detent.dart';
import 'glass_sheet_route.dart';
import 'sheet_scroll.dart';

/// Shows a modal iOS 26 sheet, like SwiftUI's `.sheet` with
/// `.presentationDetents`.
///
/// ```dart
/// showGlassSheet<void>(
///   context: context,
///   detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
///   builder: (context) => const Padding(
///     padding: EdgeInsets.all(20),
///     child: Text('Details'),
///   ),
/// );
/// ```
///
/// With [detents] the sheet rests at those heights and follows a vertical
/// drag between them: at a partial detent it is glass floating in from
/// the screen's edges; at [GlassSheetDetent.large] it runs edge to edge,
/// opaque, with the screen's corners. Without detents it is as tall as its
/// content. A tap outside, or a drag or fling down past the lowest detent,
/// dismisses it (unless [isDismissible] is false). It opens at
/// [initialDetent] (an index into [detents]). Completes with the value the
/// sheet is popped with.
///
/// [cornerRadius] and [grabberSize] change the floating sheet's corners
/// and grabber (iOS 26's 38 and 34.67 x 5 by default).
///
/// [enableDrag] false keeps the sheet where it is: no drag between
/// detents and no drag or fling to dismiss. A tap outside is governed by
/// [isDismissible] alone.
///
/// [maxHeightFactor] caps the whole sheet, grabber and bottom inset
/// included, at that fraction of the screen's height: content taller
/// than the rest is constrained, and a detent above the cap rests at it.
///
/// On the Material path it is a Material 3 modal bottom sheet, scroll
/// controlled when [isScrollControlled] says so; null derives it (scroll
/// controlled when [detents] has more than one height or the large one,
/// or when [maxHeightFactor] is set, so the cap is the sheet's limit
/// rather than Material's 9/16). [enableDrag] and [maxHeightFactor] apply
/// there too. [cornerRadius] rounds its top corners; its drag handle
/// follows `BottomSheetThemeData.dragHandleSize` (Material 3's 32 x 4),
/// so [grabberSize] does not apply there.
///
/// A glass sheet stays above the keyboard, as SwiftUI's does: it rises (no
/// higher than the large detent), its content is inset by the keyboard,
/// and it returns to its detent afterwards, so content needs no
/// `viewInsets` padding of its own.
///
/// A glass sheet samples the page behind it, so at a partial detent the
/// page shows, blurred, through the content. [contentSurface] makes the
/// sheet opaque in that colour at every detent (on the Material path it is
/// the sheet's background colour).
///
/// [useRootNavigator] opens it over the whole app, above the bars around a
/// nested navigator.
Future<T?> showGlassSheet<T>({
  required BuildContext context,
  required WidgetBuilder builder,
  List<GlassSheetDetent> detents = const [],
  int initialDetent = 0,
  bool isDismissible = true,
  bool enableDrag = true,
  bool? isScrollControlled,
  double? maxHeightFactor,
  bool showGrabber = true,
  double? cornerRadius,
  Size? grabberSize,
  GlassRenderMode? mode,
  Color? contentSurface,
  bool useRootNavigator = false,
}) {
  assert(
    maxHeightFactor == null || (maxHeightFactor > 0 && maxHeightFactor <= 1),
    'maxHeightFactor is a fraction of the screen height, in (0, 1].',
  );
  final effective = resolveGlassMode(
    requested: mode ?? LiquidGlassTheme.of(context).defaultMode,
    environment: GlassPlatform.instance.environment.value,
    highContrast: MediaQuery.highContrastOf(context),
    supportLiquidGlassOnAndroid: LiquidGlassTheme.of(context)
        .supportLiquidGlassOnAndroid,
  );
  if (effective == EffectiveGlassMode.material) {
    return showModalBottomSheet<T>(
      context: context,
      builder: (context) => glassLegacySurface(builder(context)),
      isScrollControlled:
          isScrollControlled ??
          (detents.length > 1 ||
              detents.contains(GlassSheetDetent.large) ||
              maxHeightFactor != null),
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      constraints: maxHeightFactor == null
          ? null
          : BoxConstraints(
              maxHeight: maxHeightFactor * MediaQuery.sizeOf(context).height,
            ),
      showDragHandle: showGrabber,
      shape: cornerRadius == null
          ? null
          : RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(cornerRadius),
              ),
            ),
      backgroundColor: contentSurface,
      useSafeArea: true,
      useRootNavigator: useRootNavigator,
    );
  }
  final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
  return navigator.push(
    GlassSheetRoute<T>(
      builder: builder,
      detents: detents,
      initialDetent: initialDetent,
      showGrabber: showGrabber,
      cornerRadius: cornerRadius,
      grabberSize: grabberSize,
      isDismissible: isDismissible,
      enableDrag: enableDrag,
      maxHeightFactor: maxHeightFactor,
      mode: mode,
      contentSurface: contentSurface,
      capturedThemes: InheritedTheme.capture(
        from: context,
        to: navigator.context,
      ),
      barrierLabel: cupertinoL10n(context).modalBarrierDismissLabel,
    ),
  );
}

/// Builds a sheet's scrolling content with the [ScrollController] its
/// list should use.
typedef GlassScrollableSheetBuilder = Widget Function(
  BuildContext context,
  ScrollController scrollController,
);

/// Shows a sheet holding a scrolling list that drags the sheet, like a
/// UISheetPresentationController over a scroll view, or Material's
/// [DraggableScrollableSheet]: completes with the value it is popped with.
///
/// Give [builder]'s `scrollController` to the list. With the list at its
/// top, a drag down moves the sheet down to its lower [detents] and, past
/// the lowest, closes it (when [isDismissible]); a drag up grows the sheet
/// to its highest detent before the list scrolls.
///
/// ```dart
/// showGlassScrollableSheet<void>(
///   context: context,
///   detents: const [GlassSheetDetent.medium, GlassSheetDetent.large],
///   builder: (context, scrollController) => ListView.builder(
///     controller: scrollController,
///     itemCount: surahs.length,
///     itemBuilder: (context, i) => GlassListTile(title: Text(surahs[i])),
///   ),
/// );
/// ```
///
/// [detents] default to medium and large; [initialDetent] indexes them.
/// The other arguments are [showGlassSheet]'s. On the Material path it is
/// [showModalBottomSheet] holding a [DraggableScrollableSheet] that snaps
/// to the same detents (as fractions of the height below the status bar).
Future<T?> showGlassScrollableSheet<T>({
  required BuildContext context,
  required GlassScrollableSheetBuilder builder,
  List<GlassSheetDetent> detents = const [
    GlassSheetDetent.medium,
    GlassSheetDetent.large,
  ],
  int initialDetent = 0,
  bool isDismissible = true,
  bool showGrabber = true,
  double? cornerRadius,
  Size? grabberSize,
  GlassRenderMode? mode,
  Color? contentSurface,
}) {
  assert(detents.isNotEmpty, 'A scrollable sheet needs at least one detent.');
  final effective = resolveGlassMode(
    requested: mode ?? LiquidGlassTheme.of(context).defaultMode,
    environment: GlassPlatform.instance.environment.value,
    highContrast: MediaQuery.highContrastOf(context),
    supportLiquidGlassOnAndroid: LiquidGlassTheme.of(context)
        .supportLiquidGlassOnAndroid,
  );
  if (effective == EffectiveGlassMode.material) {
    final media = MediaQuery.of(context);
    final room = media.size.height - media.padding.top;
    final sizes = [
      for (final d in detents)
        (d.resolve(media.size, media.padding.top) / room).clamp(0.05, 1.0),
    ]..sort();
    final initial =
        (initialDetent >= 0 && initialDetent < detents.length
                ? detents[initialDetent].resolve(
                        media.size,
                        media.padding.top,
                      ) /
                      room
                : sizes.first)
            .clamp(sizes.first, sizes.last);
    return showModalBottomSheet<T>(
      context: context,
      isScrollControlled: true,
      isDismissible: isDismissible,
      showDragHandle: showGrabber,
      useSafeArea: true,
      backgroundColor: contentSurface,
      shape: cornerRadius == null
          ? null
          : RoundedRectangleBorder(
              borderRadius: BorderRadius.vertical(
                top: Radius.circular(cornerRadius),
              ),
            ),
      builder: (context) => DraggableScrollableSheet(
        expand: false,
        initialChildSize: initial,
        minChildSize: sizes.first,
        maxChildSize: sizes.last,
        snap: sizes.length > 1,
        snapSizes: [
          for (final s in sizes)
            if (s > sizes.first && s < sizes.last) s,
        ],
        builder: (context, controller) =>
            glassLegacySurface(builder(context, controller)),
      ),
    );
  }
  final navigator = Navigator.of(context);
  return navigator.push(
    GlassSheetRoute<T>(
      builder: (context) =>
          builder(context, SheetScrollScope.maybeOf(context)!),
      scrollable: true,
      detents: detents,
      initialDetent: initialDetent,
      showGrabber: showGrabber,
      cornerRadius: cornerRadius,
      grabberSize: grabberSize,
      isDismissible: isDismissible,
      mode: mode,
      contentSurface: contentSurface,
      capturedThemes: InheritedTheme.capture(
        from: context,
        to: navigator.context,
      ),
      barrierLabel: cupertinoL10n(context).modalBarrierDismissLabel,
    ),
  );
}
