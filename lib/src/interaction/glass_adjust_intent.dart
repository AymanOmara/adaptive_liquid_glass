import 'package:flutter/widgets.dart';

/// An arrow key on an adjustable control: one step up (1) or down (-1).
class GlassAdjustIntent extends Intent {
  const GlassAdjustIntent(this.direction);

  /// 1 to increase, -1 to decrease.
  final int direction;
}
