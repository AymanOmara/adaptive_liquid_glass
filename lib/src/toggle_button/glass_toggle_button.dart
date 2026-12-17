import 'package:cupertino_ui/cupertino_ui.dart';

import '../button/glass_button.dart';
import '../button/glass_button_shape.dart';
import '../button/glass_control_size.dart';
import '../core/glass_render_mode.dart';
import 'toggle_button_metrics.dart';

/// SwiftUI's `Toggle` with `.toggleStyle(.button)`: a glass button that
/// stays tinted while on, for a setting shown as a button, such as Bold
/// in a text toolbar or a filter.
///
/// ```dart
/// GlassToggleButton(
///   value: bold,
///   icon: CupertinoIcons.bold,
///   label: 'Bold',
///   onChanged: (v) => setState(() => bold = v),
/// )
/// ```
///
/// A tap calls [onChanged] with the opposite of [value]; the button shows
/// [value] until the parent rebuilds it. On, it is prominent glass in
/// [tint] (the accent colour by default); off, plain glass. With an
/// [icon] and no [label] it is icon-only and [label] falls back to
/// [semanticLabel] for assistive tech, which reads it as a toggled
/// button. Built on [GlassButton], so it joins an enclosing `GlassGroup`
/// and is a Material 3 button on the Material path, filled while on.
/// A null [onChanged] disables it.
class GlassToggleButton extends StatelessWidget {
  /// Creates a toggle drawn as a button.
  const GlassToggleButton({
    super.key,
    required this.value,
    required this.onChanged,
    this.label,
    this.icon,
    this.size,
    this.shape = GlassButtonShape.automatic,
    this.tint,
    this.mode,
    this.glassId,
    this.semanticLabel,
  }) : assert(
         label != null || icon != null,
         'a toggle button needs a label or an icon',
       );

  /// Whether it is on.
  final bool value;

  /// Called with the new value; null disables the button.
  final ValueChanged<bool>? onChanged;

  /// The text; null makes the button icon-only.
  final String? label;

  /// The glyph before [label], or alone.
  final IconData? icon;

  /// Defaults to the enclosing `GlassControlSizeScope`, else regular.
  final GlassControlSize? size;

  /// The outline.
  final GlassButtonShape shape;

  /// The fill while on; defaults to the accent colour.
  final Color? tint;

  /// Rendering mode; see [GlassRenderMode].
  final GlassRenderMode? mode;

  /// Morph identity inside a `GlassGroup`.
  final Object? glassId;

  /// What assistive tech reads; defaults to [label]. Give one for an
  /// icon-only button.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    final style = value
        ? ToggleButtonMetrics.onStyle
        : ToggleButtonMetrics.offStyle;
    final onPressed = onChanged == null ? null : () => onChanged!(!value);
    final icon = this.icon;
    final button = icon == null
        ? GlassButton(
            onPressed: onPressed,
            style: style,
            size: size,
            shape: shape,
            tint: tint,
            mode: mode,
            glassId: glassId,
            semanticLabel: semanticLabel,
            child: Text(label!),
          )
        : GlassButton.icon(
            onPressed: onPressed,
            icon: icon,
            label: label == null ? null : Text(label!),
            style: style,
            size: size,
            shape: shape,
            tint: tint,
            mode: mode,
            glassId: glassId,
            semanticLabel: semanticLabel,
          );
    return MergeSemantics(
      child: Semantics(toggled: value, child: button),
    );
  }
}
