import 'package:material_ui/material_ui.dart';

import '../button/glass_button_role.dart';
import '../core/cupertino_l10n.dart';
import '../core/effective_glass_mode.dart';
import '../core/glass_render_mode.dart';
import '../core/legacy_surface.dart';
import '../core/liquid_glass_theme.dart';
import '../core/render_mode_resolver.dart';
import '../platform/glass_platform.dart';
import 'alert_scrolling_content.dart';
import 'glass_alert_action_order.dart';
import 'glass_dialog_action.dart';
import 'glass_dialog_route.dart';
import 'material_dialog_action_label.dart';

/// Shows an iOS 26 alert, like SwiftUI's `.alert`: a glass card in the
/// middle of the dimmed screen with a title, an optional message and its
/// [actions] as capsule buttons (two side by side, more stacked).
///
/// ```dart
/// showGlassAlert(
///   context: context,
///   title: 'Delete photo?',
///   message: 'This photo will be deleted from all your devices.',
///   actions: [
///     const GlassDialogAction(label: 'Cancel', role: GlassButtonRole.cancel),
///     GlassDialogAction(
///       label: 'Delete',
///       role: GlassButtonRole.destructive,
///       onPressed: delete,
///     ),
///   ],
/// );
/// ```
///
/// The alert closes when a button is tapped, then runs its `onPressed`;
/// the returned future completes with that action. Without [actions] it
/// has a single OK button, as SwiftUI's `.alert` does. On the Material path
/// it is a Material 3 [AlertDialog].
///
/// [icon] sits above the title and [content] under the message (or in
/// its place), across the buttons' width: a text field, a picker. An
/// action's `subtitle` is a second line under its label.
///
/// [messageSpan] is a rich message ([TextSpan]s with bold runs, links)
/// in [message]'s place: it takes the alert's message style and spacing,
/// and any style in the span merges over them. Pass one or the other.
///
/// [useRootNavigator] (true by default, as [showDialog]'s) pushes the
/// alert on the root [Navigator], above a tab bar or any shell around a
/// nested navigator; false pushes it on the nearest one.
///
/// [barrierDismissible] lets a tap outside close the alert, completing
/// with null; null keeps each path's default (iOS's alert stays, as on
/// iOS; Material's [AlertDialog] closes). [actionOrder] keeps the
/// [actions] as given (the default) or puts the cancel action where the
/// platform does; see [GlassAlertActionOrder].
Future<GlassDialogAction?> showGlassAlert({
  required BuildContext context,
  required String title,
  String? message,
  InlineSpan? messageSpan,
  List<GlassDialogAction>? actions,
  Widget? content,
  Widget? icon,
  bool? barrierDismissible,
  GlassAlertActionOrder actionOrder = GlassAlertActionOrder.given,
  bool useRootNavigator = true,
  GlassRenderMode? mode,
}) async {
  assert(
    actions == null || actions.isNotEmpty,
    'An alert needs at least one action.',
  );
  assert(
    message == null || messageSpan == null,
    'Pass message or messageSpan, not both.',
  );
  final l10n =
      Localizations.of<MaterialLocalizations>(context, MaterialLocalizations) ??
      const DefaultMaterialLocalizations();
  final buttons = actions ?? [GlassDialogAction(label: l10n.okButtonLabel)];
  final effective = resolveGlassMode(
    requested: mode ?? LiquidGlassTheme.of(context).defaultMode,
    environment: GlassPlatform.instance.environment.value,
    highContrast: MediaQuery.highContrastOf(context),
    supportLiquidGlassOnAndroid: LiquidGlassTheme.of(context)
        .supportLiquidGlassOnAndroid,
  );
  final GlassDialogAction? chosen;
  if (effective == EffectiveGlassMode.material) {
    final ordered = actionOrder == GlassAlertActionOrder.platform
        ? [
            for (final a in buttons)
              if (a.role == GlassButtonRole.cancel) a,
            for (final a in buttons)
              if (a.role != GlassButtonRole.cancel) a,
          ]
        : buttons;
    final Widget? text = messageSpan != null
        ? Text.rich(messageSpan)
        : message == null
        ? null
        : Text(message);
    chosen = await showDialog<GlassDialogAction>(
      context: context,
      useRootNavigator: useRootNavigator,
      barrierDismissible: barrierDismissible ?? true,
      builder: (context) => AlertDialog(
        // Larger text scrolls rather than overflowing the screen.
        scrollable:
            content is AlertScrollingContent ||
            MediaQuery.textScalerOf(context).scale(1) > 1,
        icon: icon,
        title: Text(title),
        content: text != null && content != null
            ? Column(
                mainAxisSize: MainAxisSize.min,
                crossAxisAlignment: CrossAxisAlignment.stretch,
                children: [
                  text,
                  const SizedBox(height: 16),
                  glassLegacySurface(content),
                ],
              )
            : content == null
            ? text
            : glassLegacySurface(content),
        actions: [
          for (final a in ordered) materialDialogActionButton(context, a),
        ],
      ),
    );
  } else {
    final navigator = Navigator.of(context, rootNavigator: useRootNavigator);
    chosen = await navigator.push(
      GlassDialogRoute(
        title: title,
        message: message,
        messageSpan: messageSpan,
        icon: icon,
        content: content,
        actions: buttons,
        platformOrder: actionOrder == GlassAlertActionOrder.platform,
        dismissible: barrierDismissible,
        confirmation: false,
        mode: mode,
        capturedThemes: InheritedTheme.capture(
          from: context,
          to: navigator.context,
        ),
        barrierLabel: cupertinoL10n(context).modalBarrierDismissLabel,
      ),
    );
  }
  chosen?.onPressed?.call();
  return chosen;
}

/// [showGlassAlert] that completes with the chosen action's
/// [GlassDialogAction.value] instead of the action: null when the alert
/// is dismissed without a choice, or the action has no value. Each
/// action's value should be a `T` (or null).
///
/// ```dart
/// final minutes = await showGlassValueAlert<int>(
///   context: context,
///   title: 'Remind me in',
///   actions: const [
///     GlassDialogAction(label: '5 minutes', value: 5),
///     GlassDialogAction(label: '1 hour', value: 60),
///     GlassDialogAction(label: 'Cancel', role: GlassButtonRole.cancel),
///   ],
/// );
/// ```
///
/// Every argument is [showGlassAlert]'s; the action's `onPressed` still
/// runs after the alert closes.
Future<T?> showGlassValueAlert<T>({
  required BuildContext context,
  required String title,
  String? message,
  InlineSpan? messageSpan,
  required List<GlassDialogAction> actions,
  Widget? content,
  Widget? icon,
  bool? barrierDismissible,
  GlassAlertActionOrder actionOrder = GlassAlertActionOrder.given,
  bool useRootNavigator = true,
  GlassRenderMode? mode,
}) async {
  final chosen = await showGlassAlert(
    context: context,
    title: title,
    message: message,
    messageSpan: messageSpan,
    actions: actions,
    content: content,
    icon: icon,
    barrierDismissible: barrierDismissible,
    actionOrder: actionOrder,
    useRootNavigator: useRootNavigator,
    mode: mode,
  );
  final value = chosen?.value;
  assert(
    value == null || value is T,
    'The chosen action\'s value is a ${value.runtimeType}, not a $T.',
  );
  return value is T ? value : null;
}
