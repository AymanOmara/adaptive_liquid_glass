import 'package:flutter/widgets.dart';

/// `GlassTextSelectionToolbar`'s geometry, iOS 26's edit menu (the
/// Cut / Copy / Paste capsule over selected text).
///
/// Not yet measured against a SwiftUI or UIKit reference: the values are
/// estimated from iOS 26 screenshots and kept close to the pre-26 toolbar
/// Flutter draws (`CupertinoTextSelectionToolbar`) where the two agree,
/// so a capture can replace them one by one.
abstract final class TextSelectionToolbarMetrics {
  /// The capsule's height (estimated: a 44-pt touch row).
  static const double height = 44;

  /// The label's text size (estimated: iOS's 15-pt subheadline, as the
  /// pre-26 toolbar sets it).
  static const double fontSize = 15;

  /// Space either side of each item's label, inside its touch area
  /// (estimated).
  static const double itemPadding = 14;

  /// The capsule's inset before the first and after the last item, so
  /// the labels clear the rounded ends (estimated).
  static const double endInset = 6;

  /// The width of the chevrons that page through items that do not fit
  /// (estimated).
  static const double chevronWidth = 36;

  /// The chevrons' glyph size (estimated).
  static const double chevronSize = 15;

  /// The live-text glyph's size (estimated).
  static const double iconSize = 20;

  /// The gap between the selection and the capsule, above or below it
  /// (`CupertinoTextSelectionToolbar`'s content distance).
  static const double anchorGap = 8;

  /// The closest the capsule comes to the screen's edges and the top
  /// safe area (`CupertinoTextSelectionToolbar.kToolbarScreenPadding`).
  static const double screenPadding = 8;

  /// The capsule's widest width, so it stays a compact menu on an iPad
  /// (estimated).
  static const double maxWidth = 600;

  /// The highlight's inset from the capsule's top and bottom under a
  /// pressed item (estimated).
  static const double highlightInset = 4;

  /// How long the capsule takes to appear (the pre-26 toolbar's 125 ms).
  static const Duration fadeDuration = Duration(milliseconds: 125);

  /// The scale the capsule grows from as it appears (estimated).
  static const double appearScale = 0.9;

  /// Finds the capsule in tests.
  static const Key capsuleKey = ValueKey('GlassTextSelectionToolbar.capsule');
}
