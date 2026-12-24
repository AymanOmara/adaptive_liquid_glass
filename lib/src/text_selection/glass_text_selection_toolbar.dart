import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart'
    show
        AdaptiveTextSelectionToolbar,
        DefaultMaterialLocalizations,
        MaterialLocalizations;

import '../core/cupertino_l10n.dart';
import '../core/effective_glass_mode.dart';
import '../core/glass.dart';
import '../core/glass_colors.dart';
import '../core/glass_mode_builder.dart';
import '../core/glass_render_mode.dart';
import '../core/ios_text.dart';
import '../liquid_glass.dart';
import 'text_selection_toolbar_metrics.dart';
import 'text_selection_toolbar_pages.dart';

/// iOS 26's edit menu: the glass capsule of Cut, Copy, Paste and the
/// rest over selected text, paging with chevrons when the items do not
/// fit. On the Material path it is [AdaptiveTextSelectionToolbar].
///
/// `GlassTextField`, `GlassTextEditor` and `GlassSearchField` show it by
/// default. Flutter's own iOS toolbar is the dark pre-26 one with an
/// arrow; give this to any other text field's `contextMenuBuilder`:
///
/// ```dart
/// CupertinoTextField(
///   contextMenuBuilder: (context, state) =>
///       GlassTextSelectionToolbar.editableText(editableTextState: state),
/// )
/// ```
///
/// For a `SelectableRegion` or `SelectionArea`, use
/// [GlassTextSelectionToolbar.selectableRegion]. Labels come from the
/// app's Cupertino localizations (English without them), an item's own
/// [ContextMenuButtonItem.label] winning; Live Text shows its glyph.
class GlassTextSelectionToolbar extends StatefulWidget {
  /// Creates the menu at [anchors] with [buttonItems].
  const GlassTextSelectionToolbar({
    super.key,
    required this.anchors,
    required this.buttonItems,
    this.mode,
    this.glass,
  });

  /// The menu for [editableTextState]'s selection, with its default
  /// items.
  GlassTextSelectionToolbar.editableText({
    super.key,
    required EditableTextState editableTextState,
    this.mode,
    this.glass,
  }) : anchors = editableTextState.contextMenuAnchors,
       buttonItems = editableTextState.contextMenuButtonItems;

  /// The menu for [selectableRegionState]'s selection, with its default
  /// items.
  GlassTextSelectionToolbar.selectableRegion({
    super.key,
    required SelectableRegionState selectableRegionState,
    this.mode,
    this.glass,
  }) : anchors = selectableRegionState.contextMenuAnchors,
       buttonItems = selectableRegionState.contextMenuButtonItems;

  /// Where the selection is: the menu sits above the primary anchor, or
  /// below the secondary one when there is no room above.
  final TextSelectionToolbarAnchors anchors;

  /// The items, in order. None shows nothing.
  final List<ContextMenuButtonItem> buttonItems;

  /// The rendering path; null takes the theme's default.
  final GlassRenderMode? mode;

  /// The capsule's material; null takes the theme's default.
  final Glass? glass;

  @override
  State<GlassTextSelectionToolbar> createState() =>
      _GlassTextSelectionToolbarState();
}

/// The label iOS shows for [item]: its own label, else the localized one
/// for its type, or empty for types iOS draws as a glyph or not at all.
String _labelOf(CupertinoLocalizations l10n, ContextMenuButtonItem item) {
  final label = item.label;
  if (label != null) return label;
  return switch (item.type) {
    ContextMenuButtonType.cut => l10n.cutButtonLabel,
    ContextMenuButtonType.copy => l10n.copyButtonLabel,
    ContextMenuButtonType.paste => l10n.pasteButtonLabel,
    ContextMenuButtonType.selectAll => l10n.selectAllButtonLabel,
    ContextMenuButtonType.lookUp => l10n.lookUpButtonLabel,
    ContextMenuButtonType.searchWeb => l10n.searchWebButtonLabel,
    ContextMenuButtonType.share => l10n.shareButtonLabel,
    ContextMenuButtonType.liveTextInput ||
    ContextMenuButtonType.delete ||
    ContextMenuButtonType.custom => '',
  };
}

class _GlassTextSelectionToolbarState extends State<GlassTextSelectionToolbar>
    with SingleTickerProviderStateMixin {
  late final AnimationController _appear = AnimationController(
    vsync: this,
    duration: TextSelectionToolbarMetrics.fadeDuration,
  )..forward();

  int _page = 0;
  int? _pressed;

  @override
  void didUpdateWidget(GlassTextSelectionToolbar oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (oldWidget.buttonItems.length != widget.buttonItems.length) {
      _page = 0;
      _pressed = null;
    }
  }

  @override
  void dispose() {
    _appear.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    if (widget.buttonItems.isEmpty) return const SizedBox.shrink();
    return GlassModeBuilder(
      mode: widget.mode,
      builder: (context, effective) => effective == EffectiveGlassMode.material
          ? AdaptiveTextSelectionToolbar.buttonItems(
              anchors: widget.anchors,
              buttonItems: widget.buttonItems,
            )
          : _glassLayout(context),
    );
  }

  Widget _glassLayout(BuildContext context) {
    final paddingAbove =
        MediaQuery.paddingOf(context).top +
        TextSelectionToolbarMetrics.screenPadding;
    final anchorAbove = widget.anchors.primaryAnchor;
    final anchorBelow =
        widget.anchors.secondaryAnchor ?? widget.anchors.primaryAnchor;
    final rowHeight = _rowHeight(context);
    final fitsAbove =
        anchorAbove.dy >=
        paddingAbove + TextSelectionToolbarMetrics.anchorGap + rowHeight;
    final reduceMotion = MediaQuery.disableAnimationsOf(context);
    return Padding(
      padding: EdgeInsets.fromLTRB(
        TextSelectionToolbarMetrics.screenPadding,
        paddingAbove,
        TextSelectionToolbarMetrics.screenPadding,
        TextSelectionToolbarMetrics.screenPadding,
      ),
      child: CustomSingleChildLayout(
        delegate: TextSelectionToolbarLayoutDelegate(
          // The anchors are global; the layout is inside the padding.
          anchorAbove:
              anchorAbove -
              Offset(
                TextSelectionToolbarMetrics.screenPadding,
                paddingAbove + TextSelectionToolbarMetrics.anchorGap,
              ),
          anchorBelow:
              anchorBelow -
              Offset(
                TextSelectionToolbarMetrics.screenPadding,
                paddingAbove - TextSelectionToolbarMetrics.anchorGap,
              ),
          fitsAbove: fitsAbove,
        ),
        child: FadeTransition(
          opacity: _appear,
          child: reduceMotion
              ? _capsule(context, rowHeight)
              : ScaleTransition(
                  scale:
                      Tween<double>(
                        begin: TextSelectionToolbarMetrics.appearScale,
                        end: 1,
                      ).animate(
                        CurvedAnimation(parent: _appear, curve: Curves.easeOut),
                      ),
                  alignment: fitsAbove
                      ? Alignment.bottomCenter
                      : Alignment.topCenter,
                  child: _capsule(context, rowHeight),
                ),
        ),
      ),
    );
  }

  /// The Material localizations at [context], or English ones.
  MaterialLocalizations _materialL10n(BuildContext context) =>
      Localizations.of<MaterialLocalizations>(context, MaterialLocalizations) ??
      const DefaultMaterialLocalizations();

  /// The capsule's height: iOS's 46, taller when large text needs it.
  double _rowHeight(BuildContext context) => math.max(
    TextSelectionToolbarMetrics.height,
    MediaQuery.textScalerOf(context)
                .scale(TextSelectionToolbarMetrics.fontSize) *
            1.3 +
        2 * TextSelectionToolbarMetrics.highlightInset,
  );

  /// The label style. Its colour is set here: the overlay's inherited
  /// text style can be white, which vanishes on light glass.
  TextStyle _labelStyle(BuildContext context) => IOSText.inFontOf(
    IOSText.style(TextSelectionToolbarMetrics.fontSize),
    DefaultTextStyle.of(context).style,
  ).copyWith(color: CupertinoDynamicColor.resolve(GlassColors.label, context));

  Widget _capsule(BuildContext context, double rowHeight) {
    final l10n = cupertinoL10n(context);
    final direction = Directionality.of(context);
    final textScaler = MediaQuery.textScalerOf(context);
    final style = _labelStyle(context);

    // The items iOS shows, with their labels and widths.
    final items = <ContextMenuButtonItem>[];
    final labels = <String>[];
    final widths = <double>[];
    for (final item in widget.buttonItems) {
      final label = _labelOf(l10n, item);
      final live = item.type == ContextMenuButtonType.liveTextInput;
      if (label.isEmpty && !live) continue;
      double content;
      if (live && item.label == null) {
        content = textScaler.scale(TextSelectionToolbarMetrics.iconSize);
      } else {
        final painter = TextPainter(
          text: TextSpan(text: label, style: style),
          textDirection: direction,
          textScaler: textScaler,
          maxLines: 1,
        )..layout();
        content = painter.width;
        painter.dispose();
      }
      items.add(item);
      labels.add(label);
      widths.add(content + 2 * TextSelectionToolbarMetrics.itemPadding);
    }
    if (items.isEmpty) return const SizedBox.shrink();

    return LayoutBuilder(
      builder: (context, constraints) {
        final room =
            math.min(
              constraints.maxWidth,
              TextSelectionToolbarMetrics.maxWidth,
            ) -
            2 * TextSelectionToolbarMetrics.endInset;
        final pages = textSelectionToolbarPages(
          widths,
          maxWidth: room,
          chevronWidth: TextSelectionToolbarMetrics.chevronWidth,
        );
        final page = _page.clamp(0, pages.length - 1);
        final back = page > 0;
        final forward = page < pages.length - 1;
        final itemRoom =
            room -
            (back ? TextSelectionToolbarMetrics.chevronWidth : 0) -
            (forward ? TextSelectionToolbarMetrics.chevronWidth : 0);
        final rtl = direction == TextDirection.rtl;
        return LiquidGlass(
          key: TextSelectionToolbarMetrics.capsuleKey,
          glass: widget.glass,
          mode: widget.mode,
          padding: const EdgeInsets.symmetric(
            horizontal: TextSelectionToolbarMetrics.endInset,
          ),
          child: DefaultTextStyle(
            style: style,
            maxLines: 1,
            overflow: TextOverflow.ellipsis,
            child: IconTheme.merge(
              data: IconThemeData(color: style.color),
              child: SizedBox(
                height: rowHeight,
                child: Row(
                  mainAxisSize: MainAxisSize.min,
                  children: [
                    if (back)
                      _chevron(
                        rtl
                            ? CupertinoIcons.chevron_right
                            : CupertinoIcons.chevron_left,
                        l10n.backButtonLabel,
                        () => setState(() => _page = page - 1),
                      ),
                    for (final i in pages[page])
                      _item(
                        context,
                        index: i,
                        item: items[i],
                        label: labels[i],
                        width: math.min(widths[i], itemRoom),
                      ),
                    if (forward)
                      _chevron(
                        rtl
                            ? CupertinoIcons.chevron_left
                            : CupertinoIcons.chevron_right,
                        _materialL10n(context).nextPageTooltip,
                        () => setState(() => _page = page + 1),
                      ),
                  ],
                ),
              ),
            ),
          ),
        );
      },
    );
  }

  Widget _item(
    BuildContext context, {
    required int index,
    required ContextMenuButtonItem item,
    required String label,
    required double width,
  }) {
    final live =
        item.type == ContextMenuButtonType.liveTextInput && item.label == null;
    final enabled = item.onPressed != null;
    return Semantics(
      button: true,
      enabled: enabled,
      child: GestureDetector(
        behavior: HitTestBehavior.opaque,
        onTapDown: enabled ? (_) => setState(() => _pressed = index) : null,
        onTapCancel: enabled ? () => setState(() => _pressed = null) : null,
        onTapUp: enabled ? (_) => setState(() => _pressed = null) : null,
        onTap: item.onPressed,
        child: SizedBox(
          width: width,
          child: Stack(
            alignment: Alignment.center,
            children: [
              if (_pressed == index)
                Positioned.fill(
                  child: Padding(
                    padding: const EdgeInsets.symmetric(
                      vertical: TextSelectionToolbarMetrics.highlightInset,
                    ),
                    child: DecoratedBox(
                      decoration: ShapeDecoration(
                        shape: const StadiumBorder(),
                        color: CupertinoDynamicColor.resolve(
                          GlassColors.menuHighlight,
                          context,
                        ),
                      ),
                    ),
                  ),
                ),
              Padding(
                padding: const EdgeInsets.symmetric(
                  horizontal: TextSelectionToolbarMetrics.itemPadding,
                ),
                child: live
                    ? Icon(
                        CupertinoIcons.viewfinder,
                        size: TextSelectionToolbarMetrics.iconSize,
                        semanticLabel: _materialL10n(context)
                            .scanTextButtonLabel,
                      )
                    : Text(label, textAlign: TextAlign.center),
              ),
            ],
          ),
        ),
      ),
    );
  }

  /// A paging chevron; [label] names it for screen readers.
  Widget _chevron(IconData icon, String label, VoidCallback onPressed) =>
      Semantics(
        button: true,
        label: label,
        child: GestureDetector(
          behavior: HitTestBehavior.opaque,
          onTap: onPressed,
          child: SizedBox(
            width: TextSelectionToolbarMetrics.chevronWidth,
            child: Center(
              child: Icon(icon, size: TextSelectionToolbarMetrics.chevronSize),
            ),
          ),
        ),
      );
}
