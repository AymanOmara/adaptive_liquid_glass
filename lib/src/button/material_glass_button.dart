import 'package:material_ui/material_ui.dart';

import '../core/glass_colors.dart';
import 'glass_button.dart';
import 'glass_button_role.dart';
import 'glass_button_shape.dart';
import 'glass_button_style.dart';
import 'glass_control_size.dart';
import 'loading_ring_value.dart';

/// Material 3 button heights per [GlassControlSize].
const materialButtonHeights = <GlassControlSize, double>{
  GlassControlSize.mini: 32,
  GlassControlSize.small: 36,
  GlassControlSize.regular: 40,
  GlassControlSize.large: 48,
  GlassControlSize.extraLarge: 56,
};

/// A [GlassButton] as a stock Material 3 button: `FilledButton.tonal` for
/// glass and bordered, `FilledButton` for the prominent styles,
/// `TextButton` for borderless, plain (in the on-surface colour) and
/// cancel, and the matching `IconButton` for icon-only buttons.
class MaterialGlassButton extends StatelessWidget {
  /// Creates the Material button.
  const MaterialGlassButton({
    super.key,
    required this.button,
    required this.size,
  });

  /// The button to render.
  final GlassButton button;

  /// Its resolved size.
  final GlassControlSize size;

  @override
  Widget build(BuildContext context) {
    final b = button;
    final scheme = Theme.of(context).colorScheme;
    final h = materialButtonHeights[size]!;
    final destructive = b.role == GlassButtonRole.destructive;
    final prominent =
        b.style == GlassButtonStyle.glassProminent ||
        b.style == GlassButtonStyle.borderedProminent;
    // Borderless and plain have no background: text buttons.
    final textStyle =
        b.style == GlassButtonStyle.borderless ||
        b.style == GlassButtonStyle.plain;
    final plain = b.style == GlassButtonStyle.plain;
    final Color? background = textStyle
        ? null
        : destructive
        ? (prominent ? scheme.error : scheme.errorContainer)
        : prominent
        ? b.tint
        : null;
    final Color? foreground =
        b.foregroundColor ??
        (textStyle
            ? (destructive
                  ? scheme.error
                  : plain
                  ? scheme.onSurface
                  : b.tint)
            : destructive
            ? (prominent ? scheme.onError : scheme.onErrorContainer)
            // A custom fill: black or white, whichever reads on it (the
            // theme's onPrimary is made for its primary, not this colour).
            : background != null
            ? (ThemeData.estimateBrightnessForColor(background) ==
                      Brightness.light
                  ? GlassColors.black
                  : GlassColors.white)
            : null);
    final OutlinedBorder? border = switch (b.shape) {
      GlassButtonShape.roundedRect => RoundedRectangleBorder(
        borderRadius: BorderRadius.circular(b.cornerRadius ?? h / 4),
      ),
      GlassButtonShape.circle => const CircleBorder(),
      _ => null,
    };
    // Loading disables the button (keeping its enabled colours) unless
    // onLoadingPressed makes it tappable.
    final VoidCallback? onPressed = b.effectiveOnPressed;
    final iconOnly = b.icon != null && b.label == null;
    // Cancel, borderless and plain are text buttons.
    final text = b.role == GlassButtonRole.cancel || textStyle;
    final Color? loadingBackground = !b.loading || text
        ? null
        : background ??
              (prominent ? scheme.primary : scheme.secondaryContainer);
    final Color? loadingForeground = !b.loading
        ? null
        : foreground ??
              (text
                  ? (iconOnly ? scheme.onSurfaceVariant : scheme.primary)
                  : prominent
                  ? scheme.onPrimary
                  : scheme.onSecondaryContainer);

    // An explicit label replaces the visible one rather than doubling it.
    Widget withLoading(Widget visible) {
      final content = ExcludeSemantics(
        excluding: b.semanticLabel != null,
        child: visible,
      );
      if (!b.loading) return content;
      return Stack(
        alignment: Alignment.center,
        children: [
          Opacity(opacity: 0, alwaysIncludeSemantics: true, child: content),
          SizedBox.square(
            dimension: 16,
            child: CircularProgressIndicator(
              value: loadingRingValue(b.loadingValue),
              strokeWidth: 2,
              color: foreground,
            ),
          ),
        ],
      );
    }

    final Widget result;
    if (b.icon != null && b.label == null) {
      final style = IconButton.styleFrom(
        fixedSize: Size.square(h),
        minimumSize: Size.square(h),
        backgroundColor: b.loading ? loadingBackground : background,
        foregroundColor: b.loading ? loadingForeground : foreground,
        disabledBackgroundColor: loadingBackground,
        disabledForegroundColor: loadingForeground,
        shape: border,
      );
      final icon = withLoading(Icon(b.icon));
      result = switch (b.style) {
        _ when text => IconButton(
          onPressed: onPressed,
          style: style,
          icon: icon,
        ),
        _ when prominent => IconButton.filled(
          onPressed: onPressed,
          style: style,
          icon: icon,
        ),
        _ => IconButton.filledTonal(
          onPressed: onPressed,
          style: style,
          icon: icon,
        ),
      };
    } else {
      final style = ButtonStyle(
        minimumSize: WidgetStatePropertyAll(Size(0, h)),
        backgroundColor: _colour(
          b.loading ? loadingBackground : background,
          loadingBackground,
        ),
        foregroundColor: _colour(
          b.loading ? loadingForeground : foreground,
          loadingForeground,
        ),
        shape: border == null ? null : WidgetStatePropertyAll(border),
      );
      final content = withLoading(
        b.child ??
            Row(
              mainAxisSize: MainAxisSize.min,
              children: [
                Icon(b.icon),
                const SizedBox(width: 8),
                Flexible(child: b.label!),
              ],
            ),
      );
      result = switch (b.style) {
        _ when text => TextButton(
          onPressed: onPressed,
          style: style,
          child: content,
        ),
        _ when prominent => FilledButton(
          onPressed: onPressed,
          style: style,
          child: content,
        ),
        _ => FilledButton.tonal(
          onPressed: onPressed,
          style: style,
          child: content,
        ),
      };
    }
    return MergeSemantics(
      child: Semantics(
        label: b.semanticLabel,
        value: b.loading ? b.loadingLabel : null,
        child: result,
      ),
    );
  }

  /// [enabled] normally; [loading] also while disabled for loading.
  static WidgetStateProperty<Color?>? _colour(Color? enabled, Color? loading) {
    if (enabled == null && loading == null) return null;
    return WidgetStateProperty.resolveWith(
      (states) => states.contains(WidgetState.disabled) ? loading : enabled,
    );
  }
}
