import 'package:flutter/widgets.dart';

/// `GlassTextSelectionToolbar`'s geometry, iOS 26's edit menu (the
/// Cut / Copy / Paste capsule over selected text).
///
/// Values marked "measured" come from the native UIKit edit menu over a
/// selected word in a UITextField (iOS 26.4 simulator, iPhone 17 Pro,
/// default text size); the rest are estimated from iOS 26 screenshots
/// and the pre-26 toolbar Flutter draws (`CupertinoTextSelectionToolbar`).
abstract final class TextSelectionToolbarMetrics {
  /// The capsule's height (measured: 46 pt).
  static const double height = 46;

  /// The label's text size (measured: a 10.7-pt cap height, 15 pt).
  static const double fontSize = 15;

  /// Space either side of each item's label, inside its touch area
  /// (measured: about 35 pt between neighbouring labels).
  static const double itemPadding = 17;

  /// The capsule's inset before the first and after the last item, so
  /// the labels clear the rounded ends (measured: the first label starts
  /// 21 pt in, the chevron ends 4 pt from the end).
  static const double endInset = 4;

  /// The width of the chevrons that page through items that do not fit
  /// (measured: about 36 pt).
  static const double chevronWidth = 36;

  /// The chevrons' glyph size (estimated).
  static const double chevronSize = 15;

  /// The live-text glyph's size (estimated).
  static const double iconSize = 20;

  /// The gap between the selection and the capsule, above or below it
  /// (measured: 15 pt, so the capsule clears the selection handle's knob).
  static const double anchorGap = 15;

  /// The closest the capsule comes to the screen's edges and the top
  /// safe area (measured: 16 pt from the screen edge).
  static const double screenPadding = 16;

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
