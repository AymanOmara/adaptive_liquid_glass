import 'package:flutter/widgets.dart';

/// An arrow key on an adjustable control: one step up (1) or down (-1).
class GlassAdjustIntent extends Intent {
  /// Creates a step in [direction].
  const GlassAdjustIntent(this.direction);

  /// 1 to increase, -1 to decrease.
  final int direction;
}
