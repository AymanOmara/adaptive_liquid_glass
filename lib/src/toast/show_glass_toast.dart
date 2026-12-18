import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart'
    show
        ScaffoldFeatureController,
        ScaffoldMessenger,
        SnackBar,
        SnackBarAction,
        SnackBarBehavior,
        SnackBarClosedReason;

import '../core/effective_glass_mode.dart';
import '../core/glass.dart';
import '../core/glass_render_mode.dart';
import '../core/liquid_glass_theme.dart';
import '../core/render_mode_resolver.dart';
import '../platform/glass_platform.dart';
import 'glass_toast_action.dart';
import 'glass_toast_handle.dart';
import 'toast_metrics.dart';
import 'toast_queue.dart';
import 'toast_request.dart';

/// Shows a toast: an iOS glass capsule sliding in from the top with a
/// spring.
///
/// ```dart
/// showGlassToast(
///   context,
///   message: 'Upload complete',
///   icon: CupertinoIcons.checkmark_circle,
///   action: GlassToastAction(label: 'View', onPressed: openFile),
/// )
/// ```
///
/// Swipe up to dismiss, or wait: the toast auto-dismisses after
/// [duration]. One toast shows at a time; later calls wait in a queue,
/// and the returned [GlassToastHandle] dismisses it early — shown or
/// still waiting. With Reduce Motion it fades instead of sliding, and
/// it is announced to assistive tech as a live region.
///
/// On the Material path it is a `SnackBar` through the nearest
/// `ScaffoldMessenger` when there is one, otherwise a Material 3
/// snackbar-styled surface in the overlay at the bottom.
///
/// [context] need not be under a `Scaffold`: any context under the app's
/// navigator works, and so does the navigator's own context, so a
/// service with a `GlobalKey<NavigatorState>` can show one:
///
/// ```dart
/// showGlassToast(navigatorKey.currentContext!, message: 'Saved');
/// ```
///
/// (With GetX, `Get.context!` is that context.) [showGlassToastOn] takes
/// the [NavigatorState] itself.
///
/// The [duration] the toast stays defaults to 4 seconds; null keeps the
/// toast until dismissed. With [replace], this toast takes over at once:
/// the shown one leaves and those still waiting are dropped.
GlassToastHandle showGlassToast(
  BuildContext context, {
  required String message,
  IconData? icon,
  GlassToastAction? action,
  Duration? duration = ToastMetrics.defaultDuration,
  Glass? glass,
  GlassRenderMode? mode,
  bool replace = false,
}) {
  final effective = resolveGlassMode(
    requested: mode ?? LiquidGlassTheme.of(context).defaultMode,
    environment: GlassPlatform.instance.environment.value,
    highContrast: MediaQuery.highContrastOf(context),
    supportLiquidGlassOnAndroid: LiquidGlassTheme.of(context)
        .supportLiquidGlassOnAndroid,
  );
  if (effective == EffectiveGlassMode.material) {
    final messenger = ScaffoldMessenger.maybeOf(context);
    if (messenger != null) {
      if (replace) messenger.clearSnackBars();
      return _SnackBarHandle(
        messenger.showSnackBar(
          SnackBar(
            content: Row(
              children: [
                if (icon != null) ...[
                  Icon(icon),
                  const SizedBox(width: ToastMetrics.iconGap),
                ],
                Expanded(child: Text(message)),
              ],
            ),
            action: action == null
                ? null
                : SnackBarAction(
                    label: action.label,
                    onPressed: action.onPressed,
                  ),
            duration: duration ?? const Duration(days: 365),
            behavior: SnackBarBehavior.floating,
          ),
        ),
      );
    }
  }
  // The navigator's own context sits above its overlay, so a lookup
  // from it finds none: use that navigator's overlay then.
  final inOverlay = Overlay.maybeOf(context, rootOverlay: true);
  final overlay =
      inOverlay ?? Navigator.maybeOf(context, rootNavigator: true)?.overlay;
  if (overlay == null) {
    throw FlutterError.fromParts([
      ErrorSummary('showGlassToast found no Overlay or Navigator.'),
      ErrorHint(
        'Pass a context under the app\'s navigator, or the navigator\'s '
        'own context (navigatorKey.currentContext).',
      ),
    ]);
  }
  final request = ToastRequest(
    message: message,
    icon: icon,
    action: action,
    duration: duration,
    glass: glass,
    mode: mode,
    material: effective == EffectiveGlassMode.material,
    // From above the overlay there is nothing to capture: the overlay
    // already inherits every theme over its navigator.
    capturedThemes: InheritedTheme.capture(
      from: context,
      to: inOverlay == null ? context : overlay.context,
    ),
  );
  final queue = ToastQueue.of(overlay);
  replace ? queue.replace(request) : queue.add(request);
  return request;
}

/// [showGlassToast] from a [NavigatorState], e.g. `navigatorKey.currentState!`,
/// for toasts fired from services or controllers with no widget context.
GlassToastHandle showGlassToastOn(
  NavigatorState navigator, {
  required String message,
  IconData? icon,
  GlassToastAction? action,
  Duration? duration = ToastMetrics.defaultDuration,
  Glass? glass,
  GlassRenderMode? mode,
  bool replace = false,
}) => showGlassToast(
  navigator.context,
  message: message,
  icon: icon,
  action: action,
  duration: duration,
  glass: glass,
  mode: mode,
  replace: replace,
);

/// Wraps the `ScaffoldMessenger`'s controller as a [GlassToastHandle].
class _SnackBarHandle implements GlassToastHandle {
  _SnackBarHandle(this._controller);

  final ScaffoldFeatureController<SnackBar, SnackBarClosedReason> _controller;
  bool _dismissed = false;

  @override
  void dismiss() {
    if (_dismissed) return;
    _dismissed = true;
    _controller.close();
  }

  @override
  Future<void> get closed => _controller.closed.then((_) {});
}
