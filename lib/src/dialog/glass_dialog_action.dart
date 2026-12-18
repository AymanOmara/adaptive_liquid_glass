import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/widgets.dart';

import '../button/glass_button_role.dart';

/// A button of a [showGlassAlert] alert, a [showGlassConfirmationDialog]
/// or a `showGlassActionSheet`.
///
/// [value] is what `showGlassValueAlert` returns when this action is
/// chosen, so a caller gets a typed answer instead of the action:
///
/// ```dart
/// final keep = await showGlassValueAlert<bool>(
///   context: context,
///   title: 'Keep the draft?',
///   actions: const [
///     GlassDialogAction(label: 'Discard', value: false,
///         role: GlassButtonRole.destructive),
///     GlassDialogAction(label: 'Keep', value: true),
///   ],
/// );
/// ```
@immutable
class GlassDialogAction {
  /// Creates an action.
  const GlassDialogAction({
    required this.label,
    this.subtitle,
    this.onPressed,
    this.role = GlassButtonRole.none,
    this.tint,
    this.value,
    this.enabled,
  });

  /// The button's label.
  final String label;

  /// A second line under [label], in iOS's secondary label colour (on the
  /// Material path, the theme's `onSurfaceVariant`). Read with the label.
  final String? subtitle;

  /// Called after the dialog closes. Null only closes it.
  final VoidCallback? onPressed;

  /// [GlassButtonRole.destructive] draws the label red;
  /// [GlassButtonRole.cancel] is the action a tap outside takes.
  final GlassButtonRole role;

  /// The label's colour, in place of the label colour (or a destructive
  /// action's red); its subtitle stays secondary. As SwiftUI's
  /// `.tint(_:)` on an alert, it colours the text, not the capsule. On
  /// the Material path it is the [TextButton]'s foreground.
  final Color? tint;

  /// What `showGlassValueAlert` completes with when this action is chosen.
  /// Ignored by the other dialogs, which return the action itself.
  ///
  /// Any object: an `int`, an enum value, a record. Actions of one alert
  /// usually share a type, the `T` of `showGlassValueAlert<T>`.
  final Object? value;

  /// Whether the action can be pressed right now, for an action that
  /// waits on input (Save greyed out while a field is empty). Null means
  /// always enabled. The button listens and greys out while it is false.
  ///
  /// ```dart
  /// final valid = ValueNotifier(false);
  /// GlassDialogAction(label: 'Save', enabled: valid);
  /// ```
  final ValueListenable<bool>? enabled;
}
