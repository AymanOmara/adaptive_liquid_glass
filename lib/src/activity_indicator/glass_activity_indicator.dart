import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart' show CircularProgressIndicator;

import '../core/effective_glass_mode.dart';
import '../core/glass_mode_builder.dart';
import '../core/glass_render_mode.dart';
import '../progress/progress_metrics.dart';

/// iOS's activity spinner, like SwiftUI's `ProgressView()` with no value.
///
/// ```dart
/// const GlassActivityIndicator()
/// GlassActivityIndicator(radius: 14, color: GlassSystemColors.blue)
/// ```
///
/// The same spinner `GlassProgressIndicator.circular()` shows while
/// indeterminate, on its own and sized by [radius]. With Reduce Motion, or
/// [animating] false, it holds still. On the Material path it is a
/// Material 3 [CircularProgressIndicator] of the same size.
class GlassActivityIndicator extends StatelessWidget {
  /// Creates an activity indicator.
  const GlassActivityIndicator({
    super.key,
    this.radius = ProgressMetrics.circularSize / 2,
    this.color,
    this.animating = true,
    this.mode,
    this.semanticLabel,
  }) : assert(radius > 0, 'radius must be positive'),
       _fit = false;

  /// Creates an activity indicator that sizes itself to its parent: its
  /// diameter is the smaller side of the box it is given, e.g. a 16-pt
  /// slot in a loading button. Without a bounded box (an unconstrained
  /// row) it keeps the default size.
  ///
  /// ```dart
  /// SizedBox.square(dimension: 16, child: GlassActivityIndicator.fit())
  /// ```
  const GlassActivityIndicator.fit({
    super.key,
    this.color,
    this.animating = true,
    this.mode,
    this.semanticLabel,
  }) : radius = ProgressMetrics.circularSize / 2,
       _fit = true;

  final bool _fit;

  /// Half the spinner's diameter.
  final double radius;

  /// The spinner's colour. Defaults to iOS's spinner grey, or Material 3's
  /// primary.
  final Color? color;

  /// Whether the spinner turns; false shows it still.
  final bool animating;

  /// The rendering path; see [GlassRenderMode].
  final GlassRenderMode? mode;

  /// What assistive tech reads, in the app's language (for example
  /// "Loading"). None by default: the package has no strings of its own.
  final String? semanticLabel;

  @override
  Widget build(BuildContext context) {
    if (!_fit) return _build(radius);
    return LayoutBuilder(
      builder: (context, constraints) {
        final side = constraints.biggest.shortestSide;
        final r = side.isFinite && side > 0 ? side / 2 : radius;
        return Center(child: _build(r));
      },
    );
  }

  Widget _build(double radius) => GlassModeBuilder(
    mode: mode,
    builder: (context, effective) => effective == EffectiveGlassMode.material
        // Stopped is not 0% of anything: only the name is left then.
        ? Semantics(
            label: animating ? null : semanticLabel,
            child: ExcludeSemantics(
              excluding: !animating,
              child: SizedBox.square(
                dimension: radius * 2,
                child: CircularProgressIndicator(
                  value: animating ? null : 0,
                  color: color,
                  // A thinner ring in a small slot, as Material's own small
                  // spinners are.
                  strokeWidth: radius < 10
                      ? (radius * 2 / 8).clamp(1.5, ProgressMetrics.ringStroke)
                      : ProgressMetrics.ringStroke,
                  semanticsLabel: semanticLabel,
                ),
              ),
            ),
          )
        : Semantics(
            label: semanticLabel,
            child: CupertinoActivityIndicator(
              radius: radius,
              color: color,
              animating:
                  animating &&
                  !(MediaQuery.maybeDisableAnimationsOf(context) ?? false),
            ),
          ),
  );
}
