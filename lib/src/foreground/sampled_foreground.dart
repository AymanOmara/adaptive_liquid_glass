import 'package:flutter/widgets.dart';

import 'glass_foreground.dart';

/// The backdrop brightness a glass group gives its content. Internal.
///
/// In every group's tree, sampled or not, so the first sample does not
/// remount the content. A group without a sample of its own passes on the
/// brightness it inherits.
class SampledForeground extends InheritedWidget {
  /// Creates the scope.
  const SampledForeground({
    super.key,
    required this.brightness,
    required super.child,
  });

  /// The group's sample, else what the group inherits; null for neither.
  final Brightness? brightness;

  /// The backdrop brightness of the nearest [SampledForeground] or
  /// [GlassForeground]; null without one, when labels follow the appearance
  /// at their own place in the tree.
  static Brightness? maybeOf(BuildContext context) {
    final sampled = context
        .getElementForInheritedWidgetOfExactType<SampledForeground>();
    final set = context
        .getElementForInheritedWidgetOfExactType<GlassForeground>();
    // Both are ancestors, so the deeper one is the nearer.
    if (set != null && (sampled == null || set.depth > sampled.depth)) {
      return context
          .dependOnInheritedWidgetOfExactType<GlassForeground>()!
          .backgroundBrightness;
    }
    return context
        .dependOnInheritedWidgetOfExactType<SampledForeground>()
        ?.brightness;
  }

  @override
  bool updateShouldNotify(SampledForeground old) =>
      old.brightness != brightness;
}
