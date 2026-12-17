import '../button/glass_button_style.dart';

/// How `GlassToggleButton` draws its two states. It is a glass button, so
/// its geometry comes from `GlassButtonMetrics`. The values are ESTIMATED
/// from SwiftUI's `Toggle` with `.toggleStyle(.button)` and
/// `.buttonStyle(.glass)` on iOS 26, not measured: on, the glass takes
/// the accent tint and a white label; off, it is plain glass.
abstract final class ToggleButtonMetrics {
  /// The button style while on.
  static const GlassButtonStyle onStyle = GlassButtonStyle.glassProminent;

  /// The button style while off.
  static const GlassButtonStyle offStyle = GlassButtonStyle.glass;
}
