import 'dart:async';

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/services.dart' show Clipboard;

import '../button/glass_button.dart';
import '../button/glass_button_shape.dart';
import '../button/glass_button_style.dart';
import '../button/glass_control_size.dart';
import '../core/cupertino_l10n.dart';
import '../core/glass_render_mode.dart';
import 'paste_button_metrics.dart';

/// A SwiftUI `PasteButton(payloadType: String.self)`: a glass "Paste"
/// button that hands the clipboard's text to [onPaste].
///
/// ```dart
/// GlassPasteButton(onPaste: (text) => controller.text = text)
/// ```
///
/// Like `PasteButton`, it is disabled while the clipboard holds no text:
/// it asks the clipboard when it is built and again each time the app
/// comes back to the foreground. Asking whether text is there does not
/// show iOS's "Allow Paste" prompt; reading it, on tap, may, because a
/// Flutter app cannot use the system's own paste button that skips it.
///
/// The label defaults to the localised "Paste" and the glyph to
/// [PasteButtonMetrics.icon]; [iconOnly] drops the label, as
/// `.labelStyle(.iconOnly)` does. Built on [GlassButton.icon], so it joins
/// an enclosing `GlassGroup` and is a Material 3 button on the Material
/// path. A null [onPaste] disables it.
class GlassPasteButton extends StatefulWidget {
  /// Creates a paste button.
  const GlassPasteButton({
    super.key,
    required this.onPaste,
    this.label,
    this.iconOnly = false,
    this.icon = PasteButtonMetrics.icon,
    this.style = GlassButtonStyle.glass,
    this.size,
    this.shape = GlassButtonShape.automatic,
    this.tint,
    this.mode,
    this.glassId,
  });

  /// Called on tap with the clipboard's text; null disables the button.
  /// Not called when the clipboard turns out to hold no text.
  final ValueChanged<String>? onPaste;

  /// The label; defaults to the localised "Paste".
  final String? label;

  /// Whether to show only the glyph. The label is still what assistive
  /// tech reads.
  final bool iconOnly;

  /// The glyph. Defaults to [PasteButtonMetrics.icon].
  final IconData icon;

  /// Plain or prominent glass.
  final GlassButtonStyle style;

  /// Defaults to the enclosing `GlassControlSizeScope`, else regular.
  final GlassControlSize? size;

  /// The outline.
  final GlassButtonShape shape;

  /// The prominent fill; defaults to the accent colour.
  final Color? tint;

  /// Rendering mode; see [GlassRenderMode].
  final GlassRenderMode? mode;

  /// Morph identity inside a `GlassGroup`.
  final Object? glassId;

  @override
  State<GlassPasteButton> createState() => _GlassPasteButtonState();
}

class _GlassPasteButtonState extends State<GlassPasteButton> {
  /// Whether the clipboard holds text; true until the first answer, so
  /// the button does not flash disabled.
  bool _hasText = true;

  late final AppLifecycleListener _lifecycle;

  @override
  void initState() {
    super.initState();
    _lifecycle = AppLifecycleListener(onResume: _check);
    unawaited(_check());
  }

  @override
  void dispose() {
    _lifecycle.dispose();
    super.dispose();
  }

  Future<void> _check() async {
    bool has;
    try {
      has = await Clipboard.hasStrings();
    } on Object {
      // A platform with no clipboard channel: leave the button usable.
      has = true;
    }
    if (mounted && has != _hasText) setState(() => _hasText = has);
  }

  Future<void> _paste() async {
    final data = await Clipboard.getData(Clipboard.kTextPlain);
    final text = data?.text;
    if (!mounted) return;
    if (text == null || text.isEmpty) {
      setState(() => _hasText = false);
      return;
    }
    widget.onPaste?.call(text);
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.label ?? cupertinoL10n(context).pasteButtonLabel;
    final enabled = widget.onPaste != null && _hasText;
    return GlassButton.icon(
      onPressed: enabled ? _paste : null,
      icon: widget.icon,
      label: widget.iconOnly
          ? null
          : Text(
              label,
              style: const TextStyle(
                fontWeight: PasteButtonMetrics.labelWeight,
              ),
            ),
      style: widget.style,
      size: widget.size,
      shape: widget.shape,
      tint: widget.tint,
      mode: widget.mode,
      glassId: widget.glassId,
      semanticLabel: widget.iconOnly ? label : null,
    );
  }
}
