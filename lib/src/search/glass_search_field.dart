import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart' show IconButton, Icons, SearchBar;

import '../core/cupertino_l10n.dart';
import '../core/effective_glass_mode.dart';
import '../core/glass.dart';
import '../core/glass_colors.dart';
import '../core/glass_mode_builder.dart';
import '../core/glass_render_mode.dart';
import '../core/ios_text.dart';
import '../liquid_glass.dart';
import '../text_selection/glass_text_selection_toolbar.dart';
import 'search_field_size.dart';
import 'search_metrics.dart';

/// iOS 26's search field: a glass capsule with a magnifying glass, the
/// text and a clear button.
///
/// ```dart
/// GlassSearchField(onChanged: (query) => setState(() => this.query = query))
/// ```
///
/// The placeholder defaults to the localized "Search". Put it in a
/// `GlassScaffold.bottomAccessory` slot or a toolbar for iOS 26's bottom
/// search.
///
/// On Android (the Material path) it is a Material 3 [SearchBar], styled by
/// the app's `SearchBarTheme`; [materialBuilder] replaces or restyles it.
class GlassSearchField extends StatefulWidget {
  /// Creates a search field.
  const GlassSearchField({
    super.key,
    this.controller,
    this.focusNode,
    this.placeholder,
    this.onChanged,
    this.onSubmitted,
    this.onClear,
    this.autofocus = false,
    this.glass,
    this.mode,
    this.semanticLabel,
    this.materialBuilder,
    this.contextMenuBuilder,
  });

  /// The text; one is made when null.
  final TextEditingController? controller;

  /// The field's focus.
  final FocusNode? focusNode;

  /// The text shown while empty. Defaults to the localized "Search".
  final String? placeholder;

  /// Called as the text changes, including when it is cleared.
  final ValueChanged<String>? onChanged;

  /// Called when the user submits from the keyboard.
  final ValueChanged<String>? onSubmitted;

  /// Called when the clear button empties the field, before [onChanged]
  /// is called with ''. Deleting the text by hand calls only [onChanged],
  /// so the two can be told apart.
  ///
  /// On the Material path a clear button is shown at the bar's end while
  /// it has text, but only when this is set (Material's [SearchBar] has
  /// none of its own).
  final VoidCallback? onClear;

  /// Whether the field takes focus when shown.
  final bool autofocus;

  /// The glass. Defaults to the theme's default glass.
  final Glass? glass;

  /// The rendering path; see [GlassRenderMode].
  final GlassRenderMode? mode;

  /// What assistive tech reads for the field, before the placeholder.
  /// Without it the placeholder is the label.
  final String? semanticLabel;

  /// Replaces the Material path's [SearchBar], given the one the field
  /// would build (wired to the field's controller, focus and callbacks).
  /// Ignored on the glass paths.
  ///
  /// ```dart
  /// materialBuilder: (context, bar) => SearchBar(
  ///   controller: bar.controller,
  ///   focusNode: bar.focusNode,
  ///   hintText: bar.hintText,
  ///   onChanged: bar.onChanged,
  ///   elevation: const WidgetStatePropertyAll(0),
  /// )
  /// ```
  final Widget Function(BuildContext context, SearchBar bar)? materialBuilder;

  /// The menu shown over selected text on the glass paths. Null shows
  /// [GlassTextSelectionToolbar], iOS 26's glass edit menu; pass your own
  /// builder to replace it (one returning an empty `SizedBox` hides it).
  /// The Material path keeps its [SearchBar]'s menu.
  final EditableTextContextMenuBuilder? contextMenuBuilder;

  @override
  State<GlassSearchField> createState() => _GlassSearchFieldState();
}

class _GlassSearchFieldState extends State<GlassSearchField> {
  TextEditingController? _own;

  TextEditingController get _controller =>
      widget.controller ?? (_own ??= TextEditingController());

  FocusNode? _ownFocus;

  FocusNode get _focusNode => widget.focusNode ?? (_ownFocus ??= FocusNode());

  /// Whether the Material path was last built.
  bool? _wasMaterial;

  @override
  void dispose() {
    _own?.dispose();
    _ownFocus?.dispose();
    super.dispose();
  }

  /// Glass and Material have different text fields: a focused one hands the
  /// focus to the other.
  void _keepFocus(bool material) {
    if (_wasMaterial == !material && _focusNode.hasFocus) {
      WidgetsBinding.instance.addPostFrameCallback((_) {
        if (mounted) _focusNode.requestFocus();
      });
    }
    _wasMaterial = material;
  }

  void _clear() {
    _controller.clear();
    widget.onClear?.call();
    widget.onChanged?.call('');
  }

  @override
  Widget build(BuildContext context) {
    final placeholder =
        widget.placeholder ??
        cupertinoL10n(context).searchTextFieldPlaceholderLabel;
    return GlassModeBuilder(
      mode: widget.mode,
      builder: (context, mode) {
        final material = mode == EffectiveGlassMode.material;
        _keepFocus(material);
        return material
            ? _labelled(_materialBar(context, placeholder))
            : _glass(context, placeholder);
      },
    );
  }

  Widget _materialBar(BuildContext context, String placeholder) {
    final bar = SearchBar(
      controller: _controller,
      focusNode: _focusNode,
      hintText: placeholder,
      autoFocus: widget.autofocus,
      onChanged: widget.onChanged,
      onSubmitted: widget.onSubmitted,
      leading: const Icon(CupertinoIcons.search),
      trailing: widget.onClear == null
          ? null
          : [
              ListenableBuilder(
                listenable: _controller,
                builder: (context, _) => _controller.text.isEmpty
                    ? const SizedBox.shrink()
                    : IconButton(
                        icon: const Icon(Icons.close),
                        tooltip: cupertinoL10n(context).clearButtonLabel,
                        onPressed: _clear,
                      ),
              ),
            ],
    );
    return widget.materialBuilder?.call(context, bar) ?? bar;
  }

  /// [field] with [GlassSearchField.semanticLabel] merged into its node.
  Widget _labelled(Widget field) => widget.semanticLabel == null
      ? field
      : MergeSemantics(
          child: Semantics(label: widget.semanticLabel, child: field),
        );

  Widget _glass(BuildContext context, String placeholder) {
    Color resolve(Color c) => CupertinoDynamicColor.resolve(c, context);
    final secondary = resolve(GlassColors.secondaryLabel);
    final size = SearchFieldSize.maybeOf(context);
    return SizedBox(
      // The capsule grows with Dynamic Type (never below its height).
      height:
          (size?.height ?? SearchMetrics.height) *
          IOSText.growth(
            MediaQuery.textScalerOf(context),
            SearchMetrics.fontSize,
          ),
      child: LiquidGlass(
        glass: widget.glass,
        mode: widget.mode,
        padding: EdgeInsetsDirectional.only(
          start: size?.startInset ?? SearchMetrics.startInset,
          end: size?.endInset ?? SearchMetrics.endInset,
        ),
        child: Row(
          children: [
            Icon(
              CupertinoIcons.search,
              size: SearchMetrics.iconSize,
              color: secondary,
            ),
            const SizedBox(width: SearchMetrics.iconGap),
            Expanded(
              child: _labelled(
                CupertinoTextField.borderless(
                  controller: _controller,
                  focusNode: _focusNode,
                  autofocus: widget.autofocus,
                  placeholder: placeholder,
                  placeholderStyle: IOSText.style(
                    SearchMetrics.fontSize,
                    color: secondary,
                  ),
                  style: IOSText.style(
                    SearchMetrics.fontSize,
                    color: resolve(GlassColors.label),
                  ),
                  padding: EdgeInsets.zero,
                  textInputAction: TextInputAction.search,
                  onChanged: widget.onChanged,
                  onSubmitted: widget.onSubmitted,
                  contextMenuBuilder:
                      widget.contextMenuBuilder ??
                      (context, state) =>
                          GlassTextSelectionToolbar.editableText(
                            editableTextState: state,
                            mode: widget.mode,
                          ),
                ),
              ),
            ),
            ListenableBuilder(
              listenable: _controller,
              builder: (context, _) => _controller.text.isEmpty
                  ? const SizedBox.shrink()
                  : Semantics(
                      container: true,
                      button: true,
                      label: cupertinoL10n(context).clearButtonLabel,
                      child: GestureDetector(
                        behavior: HitTestBehavior.opaque,
                        onTap: _clear,
                        child: Padding(
                          padding: const EdgeInsets.all(
                            SearchMetrics.clearPadding,
                          ),
                          child: Icon(
                            CupertinoIcons.xmark_circle_fill,
                            size: SearchMetrics.clearSize,
                            color: resolve(GlassColors.tertiaryLabel),
                          ),
                        ),
                      ),
                    ),
            ),
          ],
        ),
      ),
    );
  }
}
