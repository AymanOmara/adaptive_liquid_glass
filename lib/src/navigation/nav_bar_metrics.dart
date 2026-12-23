import '../button/glass_button_metrics.dart';

/// iOS 26.4 navigation bar, measured from SwiftUI's `NavigationStack` on
/// iPhone 17 Pro (`tool/reference/controls.json`).
abstract final class NavBarMetrics {
  /// The bar below the status bar.
  static const double barHeight = 46.33;

  /// The top of the bar, which its buttons fill and its title is centred
  /// in: SwiftUI's glass spans 62-106 pt under a 62 pt status bar.
  static const double itemHeight = 44;

  /// Space between the screen edge and the leading/trailing items.
  static const double edgeInset = 16;

  /// Bar buttons: 44 pt tall; icon-only items are 51.5 pt wide cells that
  /// merge into one capsule.
  static const GlassButtonMetrics item = GlassButtonMetrics(
    height: 44,
    padding: 14,
    fontSize: 17,
    // CupertinoIcons glyphs are padded: 26 gives SF's 21-pt toolbar ink.
    iconSize: 26,
    iconGap: 6,
    iconOnlyHeight: 44,
    iconOnlyExtraWidth: 7.5,
    cornerRadius: 12,
  );

  /// A lone bar button (the leading item, a single trailing action or a
  /// trailing group of one): an icon-only button is a 44-pt circle, as
  /// SwiftUI's (measured over `-controls navbarphoto` and `navbarlone`).
  static const GlassButtonMetrics loneItem = GlassButtonMetrics(
    height: 44,
    padding: 14,
    fontSize: 17,
    iconSize: 26,
    iconGap: 6,
    iconOnlyHeight: 44,
    iconOnlyExtraWidth: 0,
    cornerRadius: 12,
  );

  /// The gap between separate trailing groups (a `GlassToolbarSpacer` or
  /// a `GlassBarItem` with no shared background), as SwiftUI's
  /// `ToolbarSpacer(.fixed)` (measured over `-controls navbarpills`).
  static const double groupGap = 12;

  /// The width of a bar item with no shared background, [itemHeight] tall
  /// (the avatar of `-controls navbarpills`, the one item measured).
  static const double bareItemWidth = 46;

  /// Inline title.
  static const double titleFontSize = 17;

  /// Large title (bold).
  static const double largeTitleFontSize = 34;

  /// The large title's baseline below the bar at rest.
  static const double largeTitleBaselineBelowBar = 44;

  /// Height of the large-title area below the bar (where content starts).
  static const double largeTitleHeight = 59.67;

  /// The large title's leading inset.
  static const double largeTitleInset = 16;

  /// Scroll offset at which the inline title appears (it fades in over
  /// [inlineFade], as on iOS, rather than with the scroll).
  static const double inlineThreshold = 51;

  /// The inline title's blur-and-fade in (~14 frames on iOS 26.4).
  static const Duration inlineFade = Duration(milliseconds: 230);

  // Scroll edge. The soft edge is matched by eye; the hard edge's sigma and
  // tint are measured from gap-edge-hard-swiftui.png (iOS 26.4).

  /// The uniform scroll edge blur's sigma: a vertical ink-profile fit of
  /// the hard edge's blurred rows gives ~12 px at 3x, i.e. 4 pt.
  static const double edgeBlurSigma = 4;

  /// How far down the edge the uniform blur reaches, as a share of the
  /// edge's height.
  static const double edgeBlurExtent = 0.8;

  /// The progressive scroll edge blur's sigma at the top of the screen.
  static const double edgeProgressiveSigma = 8;

  /// The progressive blur's gradient gamma: it eases to sharp at the
  /// edge's bottom.
  static const double edgeProgressiveFalloff = 1.2;

  /// The `hard` scroll edge's background tint opacity. Measured: a blurred
  /// row under the hard edge keeps ~9% of the ink of the same row blurred
  /// alone (teal 0.912, cyan 0.907 for sigma 4 pt, ±0.01 over 3–7 pt).
  static const double edgeHardTintAlpha = 0.91;

  // Subtitle (`navigationSubtitle`). Estimated by eye from iOS 26.

  /// The inline subtitle under the inline title.
  static const double subtitleFontSize = 12;

  /// The subtitle under a large title: 11 pt, from the text's width in
  /// the gapsubtitle capture.
  static const double largeSubtitleFontSize = 11;

  /// Extra height a large-title subtitle adds below the large title.
  static const double largeSubtitleHeight = 20;

  /// The largest text scale the inline title takes: iOS's inline title
  /// keeps its size at any Dynamic Type setting in the fixed-height bar.
  static const double titleMaxTextScale = 1;
}
