import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart'
    show FilterChip, InputChip, MaterialTapTargetSize, Theme, VisualDensity;

import '../core/effective_glass_mode.dart';
import '../core/glass.dart';
import '../core/glass_colors.dart';
import '../core/glass_mode_builder.dart';
import '../core/glass_render_mode.dart';
import '../core/glass_shape.dart';
import '../core/glass_system_colors.dart';
import '../core/ios_text.dart';
import '../core/liquid_glass_theme.dart';
import '../interaction/glass_pressable.dart';
import '../liquid_glass.dart';
import 'chip_metrics.dart';

/// A glass capsule chip with an optional leading icon, a selected state
/// (tinted glass) and an optional delete button.
///
/// ```dart
/// GlassChip(
///   label: 'Whale watching',
///   icon: CupertinoIcons.tag,
///   selected: picked,
///   onSelected: (v) => setState(() => picked = v),
///   onDeleted: () => remove('Whale watching'),
/// )
/// ```
///
/// A tap toggles [selected] through [onSelected]; without it the chip is a
/// display-only tag, and [onDeleted] alone makes it an input chip. On the
/// Material path it is a Material 3 `FilterChip`, or an `InputChip` when
/// [onSelected] is null.
class GlassChip extends StatelessWidget {
  /// Creates a chip.
  const GlassChip({
    super.key,
    required this.label,
    this.subtitle,
    this.trailing,
    this.icon,
    this.selected = false,
    this.onSelected,
    this.onDeleted,
    this.deleteLabel,
    Color? tint,
    @Deprecated('Use tint. Will be removed in 1.0.') Color? selectedColor,
    this.glass,
    this.mode,
  }) : assert(
         tint == null || selectedColor == null,
         'Pass tint only; selectedColor is its old name.',
       ),
       tint = tint ?? selectedColor;

  /// The chip's text.
  final String label;

  /// Secondary text after [label], such as a count ("3"), in the
  /// secondary label colour; read after the label by assistive tech. The
  /// chip keeps its height.
  final String? subtitle;

  /// A widget after the label (and [subtitle]), before the delete
  /// button: a badge, a chevron, a small image. It takes the chip's icon
  /// colour and text style (white on a selected chip) and should fit the
  /// 32 pt capsule; it is read with the label. On the Material path it
  /// ends the chip's label.
  final Widget? trailing;

  /// An icon before the label.
  final IconData? icon;

  /// Whether the chip is selected (tinted glass, white label).
  final bool selected;

  /// Called with the new value on tap; null makes the chip not tappable.
  final ValueChanged<bool>? onSelected;

  /// Shows a delete button at the end; called when it is tapped.
  final VoidCallback? onDeleted;

  /// What assistive tech reads for the delete button. Defaults to
  /// "Remove $label".
  final String? deleteLabel;

  /// The selected tint; defaults to iOS 26's blue.
  final Color? tint;

  /// The old name of [tint].
  @Deprecated('Use tint. Will be removed in 1.0.')
  Color? get selectedColor => tint;

  /// The unselected glass. Defaults to the theme's default glass.
  final Glass? glass;

  /// The rendering path; see [GlassRenderMode].
  final GlassRenderMode? mode;

  @override
  Widget build(BuildContext context) => GlassModeBuilder(
    mode: mode,
    builder: (context, effective) => effective == EffectiveGlassMode.material
        ? _material(context)
        : _glass(context),
  );

  static const VisualDensity _density = VisualDensity(vertical: -3);

  /// Large text makes the subtitle share the width with the label, not
  /// push past the chip's end.
  static Widget _fit(BuildContext context, Widget subtitle) =>
      MediaQuery.textScalerOf(context).scale(ChipMetrics.labelSize) >
          ChipMetrics.labelSize
      ? Flexible(child: subtitle)
      : subtitle;

  Widget _materialLabel(BuildContext context) =>
      subtitle == null && trailing == null
      ? Text(label)
      : Row(
          mainAxisSize: MainAxisSize.min,
          children: [
            Flexible(
              child: Text(label, maxLines: 1, overflow: TextOverflow.ellipsis),
            ),
            if (subtitle != null) ...[
              const SizedBox(width: ChipMetrics.subtitleGap),
              _fit(
                context,
                Text(
                  subtitle!,
                  maxLines: 1,
                  overflow: TextOverflow.ellipsis,
                  style: TextStyle(
                    color: Theme.of(context).colorScheme.onSurfaceVariant,
                  ),
                ),
              ),
            ],
            if (trailing != null) ...[
              const SizedBox(width: ChipMetrics.iconGap),
              trailing!,
            ],
          ],
        );

  Widget _material(BuildContext context) => onSelected != null
      ? FilterChip(
          label: _materialLabel(context),
          avatar: icon == null ? null : Icon(icon),
          selected: selected,
          onSelected: onSelected,
          onDeleted: onDeleted,
          deleteButtonTooltipMessage: deleteLabel ?? 'Remove $label',
          // Without the padded tap target, and 6 shorter than Material 3's
          // 38: as tall as the glass chip.
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: _density,
          selectedColor: tint == null
              ? null
              : CupertinoDynamicColor.resolve(tint!, context),
        )
      : InputChip(
          label: _materialLabel(context),
          avatar: icon == null ? null : Icon(icon),
          onDeleted: onDeleted,
          deleteButtonTooltipMessage: deleteLabel ?? 'Remove $label',
          // Without the padded tap target, and 6 shorter than Material 3's
          // 38: as tall as the glass chip.
          materialTapTargetSize: MaterialTapTargetSize.shrinkWrap,
          visualDensity: _density,
          selected: selected,
          selectedColor: tint == null
              ? null
              : CupertinoDynamicColor.resolve(tint!, context),
          isEnabled: true,
        );

  Widget _glass(BuildContext context) {
    // A flat colour: `Glass.tint` keeps what it is given, and a resolved
    // CupertinoDynamicColor would stay a dynamic instance.
    Color resolve(Color c) =>
        Color(CupertinoDynamicColor.resolve(c, context).toARGB32());
    final content = Semantics(
      // Merges into the glass's own button node; a display-only chip is
      // not selectable.
      selected: onSelected == null ? null : selected,
      child: Row(
        mainAxisSize: MainAxisSize.min,
        children: [
          if (icon != null) ...[
            Icon(icon, size: ChipMetrics.iconSize),
            const SizedBox(width: ChipMetrics.iconGap),
          ],
          Flexible(
            child: Text(
              label,
              maxLines: 1,
              overflow: TextOverflow.ellipsis,
              style: IOSText.style(
                ChipMetrics.labelSize,
                weight: FontWeight.w500,
                color: selected ? GlassColors.white : null,
              ),
            ),
          ),
          if (subtitle != null) ...[
            const SizedBox(width: ChipMetrics.subtitleGap),
            _fit(
              context,
              Text(
                subtitle!,
                maxLines: 1,
                overflow: TextOverflow.ellipsis,
                style: IOSText.style(
                  ChipMetrics.labelSize,
                  color: selected
                      ? GlassColors.white.withValues(
                          alpha: ChipMetrics.selectedSubtitleOpacity,
                        )
                      : CupertinoDynamicColor.resolve(
                          GlassColors.secondaryLabel,
                          context,
                        ),
                ),
              ),
            ),
          ],
          if (trailing != null) ...[
            const SizedBox(width: ChipMetrics.iconGap),
            DefaultTextStyle.merge(
              style: IOSText.style(
                ChipMetrics.labelSize,
                weight: FontWeight.w500,
                color: selected ? GlassColors.white : null,
              ),
              child: IconTheme.merge(
                data: const IconThemeData(size: ChipMetrics.iconSize),
                child: trailing!,
              ),
            ),
          ],
          if (onDeleted != null) ...[
            const SizedBox(
              width: ChipMetrics.iconGap - ChipMetrics.deleteHitPadding,
            ),
            GlassPressable(
              onPressed: onDeleted,
              shape: const GlassShape.circle(),
              child: Semantics(
                label: deleteLabel ?? 'Remove $label',
                child: Padding(
                  padding: const EdgeInsets.all(ChipMetrics.deleteHitPadding),
                  child: Icon(
                    CupertinoIcons.xmark_circle_fill,
                    size: ChipMetrics.deleteSize,
                    color: selected
                        ? GlassColors.white
                        : CupertinoDynamicColor.resolve(
                            GlassColors.secondaryLabel,
                            context,
                          ),
                  ),
                ),
              ),
            ),
          ],
        ],
      ),
    );
    // The capsule grows with Dynamic Type (never below its 32 pt).
    final scale = IOSText.growth(
      MediaQuery.textScalerOf(context),
      ChipMetrics.labelSize,
    );
    return SizedBox(
      height: ChipMetrics.height * scale,
      child: LiquidGlass(
        glass: selected
            ? (glass ?? LiquidGlassTheme.of(context).defaultGlass).tint(
                resolve(tint ?? GlassSystemColors.blue),
              )
            : glass,
        mode: mode,
        onPressed: onSelected == null ? null : () => onSelected!(!selected),
        padding: EdgeInsetsDirectional.only(
          start: ChipMetrics.horizontalPadding,
          end: onDeleted == null
              ? ChipMetrics.horizontalPadding
              : ChipMetrics.deletePadding,
        ),
        child: selected
            ? IconTheme.merge(
                data: const IconThemeData(color: GlassColors.white),
                child: content,
              )
            : content,
      ),
    );
  }
}
