import 'package:cupertino_ui/cupertino_ui.dart';

/// Defaults for `GlassPasteButton`. It is a glass button, so its geometry
/// comes from `GlassButtonMetrics`; only the glyph and the label's
/// weight live here. The values are ESTIMATED from SwiftUI's `PasteButton`
/// with `.buttonStyle(.glass)` on iOS 26, not measured.
abstract final class PasteButtonMetrics {
  /// The glyph: SF Symbols' `doc.on.clipboard`, which `PasteButton` shows.
  static const IconData icon = CupertinoIcons.doc_on_clipboard;

  /// The label's weight (SwiftUI uses the body weight).
  static const FontWeight labelWeight = FontWeight.w400;
}
