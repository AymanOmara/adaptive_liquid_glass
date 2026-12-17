import 'dart:async';
import 'dart:math' as math;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/foundation.dart' show kIsWeb, mapEquals;
import 'package:flutter/services.dart'
    show Clipboard, MethodChannel, StandardMessageCodec;

import '../button/glass_button.dart';
import '../button/glass_button_metrics.dart';
import '../button/glass_button_shape.dart';
import '../button/glass_button_style.dart';
import '../button/glass_control_size.dart';
import '../button/glass_control_size_scope.dart';
import '../core/cupertino_l10n.dart';
import '../core/glass_render_mode.dart';
import '../platform/glass_platform.dart';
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
/// show iOS's "Allow Paste" prompt.
///
/// Reading the clipboard from a Flutter button makes iOS 16 and later ask
/// "Allow Paste" on each paste. Set [systemControl] to show the system's
/// own `UIPasteControl` instead, as SwiftUI's `PasteButton` does: it never
/// asks, but iOS draws it opaque (not glass), with its own glyph and
/// localised label. Elsewhere [systemControl] does nothing.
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
    this.systemControl = false,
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

  /// On iOS 16 and later, show the system paste control in place of the
  /// glass button, so a paste never shows the "Allow Paste" prompt.
  ///
  /// iOS draws that control itself and refuses to draw it on glass or with
  /// a clear background, so it is an opaque capsule: [tint] (else the
  /// system's blue) behind a white glyph and label. Its glyph and label are
  /// the system's: [label], [icon], [style] and [shape] are not used, and it
  /// does not join a `GlassGroup`. It is at least 44 points each way, the
  /// smallest iOS will draw it. Ignored on other platforms and earlier
  /// iOS versions, which keep the glass button.
  final bool systemControl;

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
    _channel?.setMethodCallHandler(null);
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

  MethodChannel? _channel;

  /// What the system control was last configured with.
  Map<String, Object?>? _sent;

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

  /// Whether the system paste control stands in for the glass button.
  bool get _useSystemControl {
    if (!widget.systemControl || kIsWeb) return false;
    final env = GlassPlatform.instance.environment.value;
    return env.platform == TargetPlatform.iOS &&
        (env.iosMajorVersion ?? 0) >= 16;
  }

  Map<String, Object?> _params(BuildContext context, bool enabled) {
    final tint = widget.tint;
    return {
      'iconOnly': widget.iconOnly,
      'tint': tint == null
          ? null
          : CupertinoDynamicColor.resolve(tint, context).toARGB32(),
      'enabled': enabled,
    };
  }

  void _onCreated(int id) {
    final channel = MethodChannel('adaptive_liquid_glass/paste_control_$id');
    _channel = channel;
    // A change between creation and now has not reached the view yet.
    if (_sent != null) channel.invokeMethod<void>('update', _sent).ignore();
    channel.setMethodCallHandler((call) async {
      if (!mounted || !identical(_channel, channel)) return null;
      if (call.method == 'paste' && call.arguments is String) {
        widget.onPaste?.call(call.arguments as String);
      }
      return null;
    });
  }

  @override
  Widget build(BuildContext context) {
    final label = widget.label ?? cupertinoL10n(context).pasteButtonLabel;
    final enabled = widget.onPaste != null && _hasText;
    if (_useSystemControl) return _system(context, enabled);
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

  /// The system control, sized like the glass button would be. Its own
  /// accessibility element is what VoiceOver reads and activates.
  Widget _system(BuildContext context, bool enabled) {
    final params = _params(context, enabled);
    if (_channel != null && !mapEquals(params, _sent)) {
      _channel!.invokeMethod<void>('update', params).ignore();
    }
    _sent = params;
    final m = glassButtonMetrics(
      widget.size ??
          GlassControlSizeScope.maybeOf(context) ??
          GlassControlSize.regular,
    );
    final double width;
    final double height;
    if (widget.iconOnly) {
      height = m.iconOnlyHeight;
      width = height + m.iconOnlyExtraWidth;
    } else {
      // The system's label is "Paste" in the device's language; measure the
      // app's localised label as the nearest estimate.
      final painter = TextPainter(
        text: TextSpan(
          text: cupertinoL10n(context).pasteButtonLabel,
          style: TextStyle(fontSize: m.fontSize),
        ),
        textDirection: TextDirection.ltr,
        textScaler: MediaQuery.textScalerOf(context),
      )..layout();
      height = m.height;
      width = m.padding * 2 + m.iconSize + m.iconGap + painter.width;
      painter.dispose();
    }
    return Align(
      widthFactor: 1,
      heightFactor: 1,
      child: SizedBox(
        // iOS greys the control out below the 44-point minimum tap target.
        width: math.max(width, kMinInteractiveDimensionCupertino),
        height: math.max(height, kMinInteractiveDimensionCupertino),
        child: UiKitView(
          viewType: 'adaptive_liquid_glass/paste_control',
          creationParams: params,
          creationParamsCodec: const StandardMessageCodec(),
          onPlatformViewCreated: _onCreated,
        ),
      ),
    );
  }
}
