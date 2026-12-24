import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:material_ui/material_ui.dart'
    show CircularProgressIndicator, LinearProgressIndicator;

import '../core/effective_glass_mode.dart';
import '../core/glass.dart';
import '../core/glass_colors.dart';
import '../core/glass_mode_builder.dart';
import '../core/glass_render_mode.dart';
import '../core/glass_system_colors.dart';
import '../core/ring_painter.dart';
import '../liquid_glass.dart';
import 'glass_progress_style.dart';
import 'progress_metrics.dart';

/// iOS 26's progress indicator, like SwiftUI's `ProgressView`: a linear
/// bar on a glass track, or a circular one (a ring when the value is
/// known, iOS's activity spinner when it is not).
///
/// ```dart
/// GlassProgressIndicator(value: downloaded)   // 0..1
/// const GlassProgressIndicator.circular()     // a spinner
/// ```
///
/// [trackColor], [size] and [strokeWidth] restyle it, e.g. a large
/// khatma ring:
///
/// ```dart
/// GlassProgressIndicator.circular(
///   value: 0.42, size: 120, strokeWidth: 10,
///   tint: gold, trackColor: gold.withValues(alpha: 0.2),
/// )
/// ```
///
/// A null [value] is indeterminate. The fill defaults to system blue,
/// and eases to a new value; with Reduce Motion it jumps instead and the
/// indeterminate segment does not move. On the Material path it is a
/// Material 3 [LinearProgressIndicator] or [CircularProgressIndicator].
class GlassProgressIndicator extends StatefulWidget {
  /// Creates a progress indicator.
  const GlassProgressIndicator({
    super.key,
    this.value,
    this.style = GlassProgressStyle.linear,
    Color? tint,
    @Deprecated('Use tint. Will be removed in 1.0.') Color? color,
    this.glass,
    this.trackColor,
    this.size,
    this.strokeWidth,
    this.semanticLabel,
    this.mode,
  }) : assert(
         tint == null || color == null,
         'Pass tint only; color is its old name.',
       ),
       assert(size == null || size > 0, 'size must be positive'),
       assert(
         strokeWidth == null || strokeWidth > 0,
         'strokeWidth must be positive',
       ),
       tint = tint ?? color;

  /// Creates a circular indicator.
  const GlassProgressIndicator.circular({
    super.key,
    this.value,
    Color? tint,
    @Deprecated('Use tint. Will be removed in 1.0.') Color? color,
    this.trackColor,
    this.size,
    this.strokeWidth,
    this.semanticLabel,
    this.mode,
  }) : assert(
         tint == null || color == null,
         'Pass tint only; color is its old name.',
       ),
       assert(size == null || size > 0, 'size must be positive'),
       assert(
         strokeWidth == null || strokeWidth > 0,
         'strokeWidth must be positive',
       ),
       tint = tint ?? color,
       style = GlassProgressStyle.circular,
       glass = null;

  /// The progress, 0 to 1; null is indeterminate.
  final double? value;

  /// A linear bar, or a circular ring (a spinner while indeterminate).
  final GlassProgressStyle style;

  /// The fill. Defaults to system blue, or Material 3's primary.
  final Color? tint;

  /// The old name of [tint].
  @Deprecated('Use tint. Will be removed in 1.0.')
  Color? get color => tint;

  /// The linear track's glass. Defaults to the theme's default glass.
  final Glass? glass;

  /// The unfilled part's colour: the ring's track, or on a linear bar an
  /// opaque track in place of the glass one. Null keeps iOS's (a grey
  /// ring, a glass bar) or Material 3's track.
  final Color? trackColor;

  /// The ring's (or the spinner's) diameter, e.g. 120 for a large
  /// progress ring around a count. Defaults to iOS's 20. Linear bars
  /// ignore it: they fill their width.
  final double? size;

  /// The ring's stroke, or the linear bar's height. Defaults to iOS's
  /// 3 (ring) and 6 (bar).
  final double? strokeWidth;

  /// What assistive tech reads, e.g. 'Downloading'.
  final String? semanticLabel;

  /// The rendering path; see [GlassRenderMode].
  final GlassRenderMode? mode;

  @override
  State<GlassProgressIndicator> createState() => _GlassProgressIndicatorState();
}

class _GlassProgressIndicatorState extends State<GlassProgressIndicator>
    with SingleTickerProviderStateMixin {
  /// The indeterminate segment's slide from start to end.
  late final AnimationController _slide;

  bool get _reduceMotion =>
      MediaQuery.maybeDisableAnimationsOf(context) ?? false;

  /// The value within 0 to 1 (0 when it is not a number), or null while
  /// indeterminate.
  double? get _value {
    final value = widget.value;
    if (value == null) return null;
    return value.isNaN ? 0 : value.clamp(0.0, 1.0);
  }

  String? get _semanticValue =>
      _value == null ? null : '${(_value! * 100).round()}%';

  Color _colour(BuildContext context) => CupertinoDynamicColor.resolve(
    widget.tint ?? GlassSystemColors.blue,
    context,
  );

  /// The controller runs only while indeterminate with motion allowed;
  /// synced when the value or Reduce Motion changes.
  void _syncTicker() {
    if (widget.value == null && !_reduceMotion) {
      if (!_slide.isAnimating) _slide.repeat();
    } else if (_slide.isAnimating || _slide.value != 0) {
      _slide
        ..stop()
        ..value = 0;
    }
  }

  // Created here, not lazily: one first read in dispose would create
  // its ticker on a deactivated element.
  @override
  void initState() {
    super.initState();
    _slide = AnimationController(
      vsync: this,
      duration: ProgressMetrics.indeterminatePeriod,
    );
  }

  @override
  void didChangeDependencies() {
    super.didChangeDependencies();
    _syncTicker();
  }

  @override
  void didUpdateWidget(GlassProgressIndicator oldWidget) {
    super.didUpdateWidget(oldWidget);
    _syncTicker();
  }

  @override
  void dispose() {
    _slide.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    return GlassModeBuilder(
      mode: widget.mode,
      builder: (context, effective) => effective == EffectiveGlassMode.material
          ? _material()
          : Semantics(
              label: widget.semanticLabel,
              value: _semanticValue,
              child: widget.style == GlassProgressStyle.linear
                  ? _linear(context)
                  : _circular(context),
            ),
    );
  }

  Widget _material() => widget.style == GlassProgressStyle.linear
      ? LinearProgressIndicator(
          value: _value,
          color: widget.tint,
          backgroundColor: widget.trackColor,
          minHeight: widget.strokeWidth,
          semanticsLabel: widget.semanticLabel,
          semanticsValue: _semanticValue,
        )
      : _sized(
          CircularProgressIndicator(
            value: _value,
            color: widget.tint,
            backgroundColor: widget.trackColor,
            strokeWidth: widget.strokeWidth ?? 4,
            semanticsLabel: widget.semanticLabel,
            semanticsValue: _semanticValue,
          ),
        );

  Widget _sized(Widget child) => widget.size == null
      ? child
      : SizedBox.square(dimension: widget.size, child: child);

  Widget _linear(BuildContext context) {
    final fill = widget.value == null
        ? _segmentFill(_colour(context))
        : _barFill(_colour(context));
    final track = widget.trackColor;
    return SizedBox(
      height: widget.strokeWidth ?? ProgressMetrics.linearHeight,
      width: double.infinity,
      child: track != null
          ? DecoratedBox(
              decoration: ShapeDecoration(
                shape: const StadiumBorder(),
                color: CupertinoDynamicColor.resolve(track, context),
              ),
              child: fill,
            )
          : LiquidGlass(
              glass: widget.glass,
              mode: widget.mode,
              adaptiveForeground: false,
              padding: const EdgeInsetsDirectional.all(
                ProgressMetrics.fillInset,
              ),
              child: fill,
            ),
    );
  }

  Widget _fillCapsule(Color colour) => DecoratedBox(
    decoration: ShapeDecoration(shape: const StadiumBorder(), color: colour),
  );

  Widget _barFill(Color colour) => TweenAnimationBuilder<double>(
    tween: Tween(end: _value!),
    duration: _reduceMotion ? Duration.zero : ProgressMetrics.valueAnimation,
    builder: (_, v, _) => FractionallySizedBox(
      alignment: AlignmentDirectional.centerStart,
      widthFactor: v,
      child: _fillCapsule(colour),
    ),
  );

  Widget _segmentFill(Color colour) => ClipPath(
    clipper: const ShapeBorderClipper(shape: StadiumBorder()),
    child: AnimatedBuilder(
      animation: _slide,
      builder: (_, _) => Align(
        alignment: AlignmentDirectional(-1 + 2 * _slide.value, 0),
        child: FractionallySizedBox(
          widthFactor: ProgressMetrics.indeterminateFraction,
          child: _fillCapsule(colour),
        ),
      ),
    ),
  );

  Widget _circular(BuildContext context) {
    final colour = _colour(context);
    final size = widget.size ?? ProgressMetrics.circularSize;
    if (widget.value == null) {
      return CupertinoActivityIndicator(
        color: widget.tint == null ? null : colour,
        radius: size / 2,
        animating: !_reduceMotion,
      );
    }
    return SizedBox.square(
      dimension: size,
      child: TweenAnimationBuilder<double>(
        tween: Tween(end: _value!),
        duration: _reduceMotion
            ? Duration.zero
            : ProgressMetrics.valueAnimation,
        builder: (_, v, _) => CustomPaint(
          painter: RingPainter(
            fraction: v,
            color: colour,
            track: CupertinoDynamicColor.resolve(
              widget.trackColor ?? GlassColors.progressTrack,
              context,
            ),
            stroke: widget.strokeWidth ?? ProgressMetrics.ringStroke,
            rtl: Directionality.of(context) == TextDirection.rtl,
          ),
        ),
      ),
    );
  }
}
