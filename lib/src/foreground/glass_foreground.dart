import 'package:flutter/widgets.dart';

import '../core/glass_brightness.dart';
import '../core/glass_colors.dart';
import 'sampled_foreground.dart';

/// Brightness of the content behind the nearest glass group.
///
/// Exported as helper API: apps read [labelColorOf] and
/// [backgroundBrightnessOf] (the README documents them), which also see the
/// brightness a `GlassGroup` samples. Constructing the scope directly is
/// supported but rarely needed.
class GlassForeground extends InheritedWidget {
  /// Creates the scope.
  const GlassForeground({
    super.key,
    required this.backgroundBrightness,
    required super.child,
  });

  /// Sampled brightness of what is behind the glass.
  final Brightness backgroundBrightness;

  /// Sampled brightness, else the glass brightness (the theme's, else the
  /// platform's; see `glassBrightnessOf`).
  static Brightness backgroundBrightnessOf(BuildContext context) =>
      SampledForeground.maybeOf(context) ??
      glassBrightnessOf(context) ??
      MediaQuery.platformBrightnessOf(context);

  /// A label colour readable on the glass.
  static Color labelColorOf(BuildContext context) =>
      backgroundBrightnessOf(context) == Brightness.light
      ? GlassColors.labelOnLight
      : GlassColors.labelOnDark;

  @override
  bool updateShouldNotify(GlassForeground old) =>
      old.backgroundBrightness != backgroundBrightness;
}
