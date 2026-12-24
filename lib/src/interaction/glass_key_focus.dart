import 'package:flutter/services.dart';
import 'package:flutter/widgets.dart';

import '../core/glass_shape.dart';
import 'glass_activate_action.dart';
import 'glass_adjust_intent.dart';
import 'glass_focus_ring.dart';

/// Keyboard focus for a glass control that handles its own pointers: a Tab
/// stop with a focus ring, Enter/Space for [onActivate] and arrow keys for
/// [onAdjust].
class GlassKeyFocus extends StatelessWidget {
  /// Creates keyboard focus around [child].
  const GlassKeyFocus({
    super.key,
    required this.enabled,
    this.onActivate,
    this.onAdjust,
    this.horizontalArrows = true,
    this.shape = const GlassShape.capsule(),
    required this.child,
  });

  /// Whether the control can be focused.
  final bool enabled;

  /// Enter or Space.
  final VoidCallback? onActivate;

  /// An arrow key: 1 to increase, -1 to decrease. Right increases, or left
  /// in right-to-left text; up always does.
  final ValueChanged<int>? onAdjust;

  /// Whether left and right adjust too; otherwise they move focus.
  final bool horizontalArrows;

  /// The focus ring's shape.
  final GlassShape shape;

  /// The control.
  final Widget child;

  @override
  Widget build(BuildContext context) {
    final adjust = onAdjust;
    final forward = Directionality.of(context) == TextDirection.rtl ? -1 : 1;
    // The same widgets either way, so the child keeps its state.
    return Shortcuts(
      shortcuts: <ShortcutActivator, Intent>{
        if (adjust != null) ...{
          const SingleActivator(LogicalKeyboardKey.arrowUp):
              const GlassAdjustIntent(1),
          const SingleActivator(LogicalKeyboardKey.arrowDown):
              const GlassAdjustIntent(-1),
          if (horizontalArrows) ...{
            const SingleActivator(LogicalKeyboardKey.arrowRight):
                GlassAdjustIntent(forward),
            const SingleActivator(LogicalKeyboardKey.arrowLeft):
                GlassAdjustIntent(-forward),
          },
        },
      },
      child: Actions(
        actions: <Type, Action<Intent>>{
          if (onActivate != null) ...{
            ActivateIntent: GlassActivateAction(onActivate),
            ButtonActivateIntent: GlassActivateAction(onActivate),
          },
          if (adjust != null)
            GlassAdjustIntent: CallbackAction<GlassAdjustIntent>(
              onInvoke: (intent) {
                adjust(intent.direction);
                return null;
              },
            ),
        },
        child: Focus(
          canRequestFocus: enabled,
          skipTraversal: !enabled,
          child: GlassFocusRing(shape: shape, child: child),
        ),
      ),
    );
  }
}
