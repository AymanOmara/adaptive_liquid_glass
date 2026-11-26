import 'package:flutter/widgets.dart';

/// `GlassBottomActionBar`'s geometry. The side inset matches the 16-pt
/// edge inset measured for iOS 26's keyboard toolbar and bottom bars; the
/// vertical insets are a design default, not yet measured against a
/// SwiftUI reference.
abstract final class BottomActionBarMetrics {
  /// The bar's inset from the screen's sides.
  static const double edgeInset = 16;

  /// Space above the actions (the scroll inset beyond the buttons).
  static const double topInset = 8;

  /// Space between the actions and the bottom safe area.
  static const double bottomInset = 8;

  /// Space between `GlassBottomActionBar`'s leading content and actions.
  static const double gap = 12;

  /// Finds the bar's row in tests.
  static const Key rowKey = ValueKey('GlassBottomActionBar.row');
}
