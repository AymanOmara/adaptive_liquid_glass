import 'package:material_ui/material_ui.dart';

import '../button/glass_button_role.dart';
import '../core/cupertino_l10n.dart';
import '../core/effective_glass_mode.dart';
import '../core/glass_render_mode.dart';
import '../core/liquid_glass_theme.dart';
import '../core/render_mode_resolver.dart';
import '../dialog/glass_dialog_action.dart';
import '../dialog/glass_dialog_route.dart';
import '../platform/glass_platform.dart';

/// Shows an iOS 26 action sheet, as SwiftUI's `.confirmationDialog`
/// draws it on iPhone with a title and a message: a 240-pt glass card
/// in the middle of the screen with a leading semibold [title], a
/// secondary [message] and the [actions] stacked as capsule buttons.
///
/// ```dart
/// showGlassActionSheet(
///   context: context,
///   title: 'Photo',
///   message: 'What would you like to do with it?',
///   actions: [
///     GlassDialogAction(label: 'Share', onPressed: share),
///     GlassDialogAction(
///       label: 'Delete',
///       role: GlassButtonRole.destructive,
///       onPressed: delete,
///     ),
///   ],
///   cancel: const GlassDialogAction(
///     label: 'Cancel',
///     role: GlassButtonRole.cancel,
///   ),
/// );
/// ```
///
/// The sheet closes when a button is tapped, then runs its `onPressed`.
/// As on iOS 26, [cancel] is not drawn: a tap outside the card takes it
/// (when it is the only action it is drawn). When [cancel] is null a
/// tap outside just closes the card and the future completes with null.
/// The future completes with the chosen action. An action's `subtitle`
/// is a second line under its label. On the Material path it is a
/// Material 3 modal bottom sheet with a list, Cancel included.
Future<GlassDialogAction?> showGlassActionSheet({
  required BuildContext context,
  String? title,
  String? message,
  required List<GlassDialogAction> actions,
  GlassDialogAction? cancel,
  GlassRenderMode? mode,
}) async {
  assert(
    actions.isNotEmpty || cancel != null,
    'An action sheet needs an action or a cancel button.',
  );
  final effective = resolveGlassMode(
    requested: mode ?? LiquidGlassTheme.of(context).defaultMode,
    environment: GlassPlatform.instance.environment.value,
    highContrast: MediaQuery.highContrastOf(context),
    supportLiquidGlassOnAndroid: LiquidGlassTheme.of(context)
        .supportLiquidGlassOnAndroid,
  );
  GlassDialogAction? chosen;
  if (effective == EffectiveGlassMode.material) {
    chosen = await showModalBottomSheet<GlassDialogAction>(
      context: context,
      showDragHandle: true,
      useSafeArea: true,
      // Scrolls when larger text outgrows the sheet.
      builder: (context) => SafeArea(
        child: SingleChildScrollView(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            crossAxisAlignment: CrossAxisAlignment.stretch,
            children: [
              if (title != null || message != null)
                ListTile(
                  title: title == null
                      ? null
                      : Text(
                          title,
                          style: Theme.of(context).textTheme.titleSmall,
                        ),
                  subtitle: message == null ? null : Text(message),
                ),
              for (final a in actions)
                ListTile(
                  title: Text(
                    a.label,
                    style: a.tint != null
                        ? TextStyle(color: a.tint)
                        : a.role == GlassButtonRole.destructive
                        ? TextStyle(color: Theme.of(context).colorScheme.error)
                        : null,
                  ),
                  subtitle: a.subtitle == null ? null : Text(a.subtitle!),
                  onTap: () => Navigator.of(context).pop(a),
                ),
              if (cancel != null) ...[
                const Divider(),
                ListTile(
                  title: Text(cancel.label),
                  subtitle: cancel.subtitle == null
                      ? null
                      : Text(cancel.subtitle!),
                  onTap: () => Navigator.of(context).pop(cancel),
                ),
              ],
            ],
          ),
        ),
      ),
    );
  } else {
    final navigator = Navigator.of(context);
    chosen = await navigator.push(
      GlassDialogRoute(
        title: title,
        message: message,
        actions: actions.isEmpty && cancel != null ? [cancel] : actions,
        confirmation: true,
        mode: mode,
        capturedThemes: InheritedTheme.capture(
          from: context,
          to: navigator.context,
        ),
        barrierLabel: cupertinoL10n(context).modalBarrierDismissLabel,
      ),
    );
  }
  chosen ??= cancel;
  chosen?.onPressed?.call();
  return chosen;
}
