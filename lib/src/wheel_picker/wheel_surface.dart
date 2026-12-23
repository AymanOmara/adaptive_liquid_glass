import 'package:flutter/widgets.dart';
import 'package:material_ui/material_ui.dart' show Material, Theme;

import '../core/effective_glass_mode.dart';
import '../core/glass.dart';
import '../core/glass_render_mode.dart';
import '../core/glass_shape.dart';
import '../liquid_glass.dart';
import 'wheel_picker_metrics.dart';

/// The surface a wheel picker or a date wheel's columns sit on: glass (or
/// a Material 3 surface) with the selection band across its centre, under
/// [child]. Internal.
class WheelSurface extends StatelessWidget {
  /// Creates a wheel's surface.
  const WheelSurface({
    super.key,
    required this.effective,
    required this.mode,
    required this.bandHeight,
    required this.child,
  });

  /// The resolved rendering path.
  final EffectiveGlassMode effective;

  /// The rendering path asked for.
  final GlassRenderMode? mode;

  /// The selection band's height.
  final double bandHeight;

  /// The wheel, or the row of columns.
  final Widget child;

  static const _surfaceRadius = WheelPickerMetrics.surfaceRadius;
  static const _bandRadius = WheelPickerMetrics.bandRadius;

  @override
  Widget build(BuildContext context) {
    if (effective != EffectiveGlassMode.material) {
      return LiquidGlass(
        shape: const GlassShape.rect(_surfaceRadius),
        mode: mode,
        child: _stack(
          LiquidGlass(
            glass: Glass.clear,
            shape: const GlassShape.rect(_bandRadius),
            mode: mode,
            child: const SizedBox.expand(),
          ),
        ),
      );
    }
    final scheme = Theme.of(context).colorScheme;
    return Material(
      color: scheme.surfaceContainerHigh,
      borderRadius: const BorderRadius.all(Radius.circular(_surfaceRadius)),
      clipBehavior: Clip.antiAlias,
      child: _stack(
        DecoratedBox(
          decoration: BoxDecoration(
            color: scheme.primaryContainer,
            borderRadius: const BorderRadius.all(Radius.circular(_bandRadius)),
          ),
        ),
      ),
    );
  }

  Widget _stack(Widget band) => Stack(
    fit: StackFit.expand,
    children: [
      Align(
        child: Padding(
          padding: const EdgeInsetsDirectional.symmetric(
            horizontal: WheelPickerMetrics.bandInset,
          ),
          child: SizedBox(
            height: bandHeight,
            width: double.infinity,
            child: IgnorePointer(child: ExcludeSemantics(child: band)),
          ),
        ),
      ),
      child,
    ],
  );
}
