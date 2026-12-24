import 'dart:async' show scheduleMicrotask;

import 'package:cupertino_ui/cupertino_ui.dart';
import 'package:flutter/physics.dart';
import 'package:flutter/services.dart' show HapticFeedback;
import 'package:material_ui/material_ui.dart'
    show
        RoundSliderOverlayShape,
        RoundSliderThumbShape,
        ShowValueIndicator,
        Slider,
        SliderTheme;

import '../core/effective_glass_mode.dart';
import '../core/glass_colors.dart';
import '../core/glass_mode_builder.dart';
import '../core/glass_render_mode.dart';
import '../core/glass_shape.dart';
import '../interaction/glass_key_focus.dart';
import '../liquid_glass.dart';
import 'control_metrics.dart';
import 'slider_geometry.dart';
import 'slider_scale.dart';
import 'slider_track.dart';

/// iOS 26's slider: a thin track whose capsule thumb turns into a clear
/// glass lens while dragged.
///
/// ```dart
/// GlassSlider(value: volume, onChanged: (v) => setState(() => volume = v))
/// ```
///
/// Drag anywhere on it, or tap to jump. With [divisions] it snaps, with a
/// selection haptic at each step. Fills from the reading direction's start.
/// Null [onChanged] disables it. On the Material path it is a Material 3
/// [Slider].
///
/// [axis] [Axis.vertical] stands it up, minimum at the bottom, as SwiftUI's
/// `Slider` turned with `.rotationEffect(.degrees(-90))` (Control Center's
/// volume): give it a bounded height. Assistive tech's increase moves the
/// thumb up.
class GlassSlider extends StatefulWidget {
  /// Creates a slider.
  const GlassSlider({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.onChangeStart,
    this.onChangeEnd,
    Color? tint,
    @Deprecated('Use tint. Will be removed in 1.0.') Color? activeColor,
    this.semanticFormatter,
    this.mode,
    this.axis = Axis.horizontal,
    this.label,
  }) : assert(
         tint == null || activeColor == null,
         'Pass tint only; activeColor is its old name.',
       ),
       tint = tint ?? activeColor,
       compact = false,
       assert(min < max, 'min must be less than max'),
       assert(divisions == null || divisions > 0, 'divisions must be > 0');

  /// A thin slider for a 24-pt host, such as a playback scrubber: a 4-pt
  /// track and a small thumb that still turns into a lens while held.
  /// It takes the same touches as [GlassSlider.new], with a smaller
  /// target, so leave room around it where you can.
  ///
  /// ```dart
  /// GlassSlider.compact(
  ///   value: position,
  ///   onChanged: seek,
  ///   label: formatTime(position),
  /// )
  /// ```
  ///
  /// On the Material path it is a [Slider] with a 2-pt track and a small
  /// thumb, also 24 pt high.
  const GlassSlider.compact({
    super.key,
    required this.value,
    required this.onChanged,
    this.min = 0,
    this.max = 1,
    this.divisions,
    this.onChangeStart,
    this.onChangeEnd,
    this.tint,
    this.semanticFormatter,
    this.mode,
    this.label,
  }) : axis = Axis.horizontal,
       compact = true,
       assert(min < max, 'min must be less than max'),
       assert(divisions == null || divisions > 0, 'divisions must be > 0');

  /// The current value, from [min] to [max].
  final double value;

  /// Called as the user drags; null disables the slider.
  final ValueChanged<double>? onChanged;

  /// The least value.
  final double min;

  /// The greatest value.
  final double max;

  /// The number of steps between [min] and [max]; null is continuous.
  final int? divisions;

  /// Called when a drag starts, with the value then.
  final ValueChanged<double>? onChangeStart;

  /// Called when a drag ends, with the final value.
  final ValueChanged<double>? onChangeEnd;

  /// The filled part of the track. Defaults to iOS 26's accent blue, as
  /// SwiftUI draws it, or Material 3's colour on the Material path.
  final Color? tint;

  /// The old name of [tint].
  @Deprecated('Use tint. Will be removed in 1.0.')
  Color? get activeColor => tint;

  /// The value as assistive tech reads it; defaults to a percentage.
  final String Function(double value)? semanticFormatter;

  /// The rendering path for the thumb's lens; see [GlassRenderMode].
  final GlassRenderMode? mode;

  /// The track's direction: horizontal, or vertical with [min] at the
  /// bottom.
  final Axis axis;

  /// Text in a bubble over the thumb while it is held, like
  /// [Slider.label]: the value as the app formats it ("1:24", "40%").
  /// Update it as the value changes. Null shows no bubble. A vertical
  /// slider shows it at the thumb's start side.
  ///
  /// On the Material path it is the [Slider]'s own value indicator,
  /// shown while dragging, with or without [divisions].
  final String? label;

  /// Whether this is [GlassSlider.compact].
  final bool compact;

  double get _height => compact
      ? ControlMetrics.compactSliderHeight
      : ControlMetrics.sliderHeight;

  double get _thumbWidth => compact
      ? ControlMetrics.compactSliderThumbWidth
      : ControlMetrics.sliderThumbWidth;

  @override
  State<GlassSlider> createState() => _GlassSliderState();
}

class _GlassSliderState extends State<GlassSlider>
    with SingleTickerProviderStateMixin {
  /// 0 at rest, 1 held.
  late final AnimationController _press;

  double _length = 0;

  /// The value last reported and not yet rebuilt into the widget.
  double? _reported;

  bool get _enabled => widget.onChanged != null;

  bool get _vertical => widget.axis == Axis.vertical;

  SliderScale get _scale => SliderScale(
    min: widget.min,
    max: widget.max,
    divisions: widget.divisions,
  );

  SliderGeometry get _geometry => SliderGeometry(
    axis: widget.axis,
    length: _length,
    rtl: Directionality.of(context) == TextDirection.rtl,
    thumbWidth: widget._thumbWidth,
  );

  double get _fraction => _scale.fractionOf(widget.value);

  void _springPress(double target) {
    if (MediaQuery.maybeDisableAnimationsOf(context) ?? false) {
      _press.value = target;
    } else {
      _press.animateWith(
        SpringSimulation(
          ControlMetrics.press,
          _press.value,
          target,
          _press.velocity,
        ),
      );
    }
  }

  // Created here, not lazily: one first read in dispose would create
  // its ticker on a deactivated element.
  @override
  void initState() {
    super.initState();
    _press = AnimationController.unbounded(vsync: this);
  }

  @override
  void didUpdateWidget(GlassSlider old) {
    super.didUpdateWidget(old);
    _reported = null;
  }

  @override
  void dispose() {
    _press.dispose();
    super.dispose();
  }

  void _set(Offset local) {
    final value = _scale.valueAt(_geometry.fractionAt(local));
    if (value == widget.value) return;
    if (widget.divisions != null) HapticFeedback.selectionClick();
    _reported = value;
    widget.onChanged?.call(value);
  }

  @override
  Widget build(BuildContext context) => GlassModeBuilder(
    mode: widget.mode,
    builder: (context, mode) => mode == EffectiveGlassMode.material
        ? _material(context)
        : _glass(context),
  );

  Widget _material(BuildContext context) {
    Widget slider = Slider(
      // Material asserts on a value outside its range.
      value: _scale.clamp(widget.value),
      min: widget.min,
      max: widget.max,
      divisions: widget.divisions,
      onChanged: widget.onChanged,
      onChangeStart: widget.onChangeStart,
      onChangeEnd: widget.onChangeEnd,
      activeColor: widget.tint,
      semanticFormatterCallback: widget.semanticFormatter,
      label: widget.label,
    );
    final theme = SliderTheme.of(context);
    if (widget.compact) {
      return SizedBox(
        height: ControlMetrics.compactSliderHeight,
        child: SliderTheme(
          data: theme.copyWith(
            trackHeight: 2,
            thumbShape: const RoundSliderThumbShape(enabledThumbRadius: 6),
            overlayShape: const RoundSliderOverlayShape(overlayRadius: 12),
            showValueIndicator: widget.label == null
                ? null
                : ShowValueIndicator.onDrag,
          ),
          child: slider,
        ),
      );
    }
    if (widget.label != null) {
      slider = SliderTheme(
        data: theme.copyWith(showValueIndicator: ShowValueIndicator.onDrag),
        child: slider,
      );
    }
    return _vertical
        ? RotatedBox(
            quarterTurns: 3,
            child: Directionality(
              textDirection: TextDirection.ltr,
              // Its preferred thickness: a Material slider fills a bounded
              // height, which the turn makes the vertical slot's width.
              child: IntrinsicHeight(child: slider),
            ),
          )
        : slider;
  }

  String _label(double value) =>
      widget.semanticFormatter?.call(value) ?? _scale.percent(value);

  Widget _glass(BuildContext context) {
    final active = CupertinoDynamicColor.resolve(
      widget.tint ?? GlassColors.sliderFill,
      context,
    );
    final inactive = CupertinoDynamicColor.resolve(
      GlassColors.sliderRest,
      context,
    );
    final scale = _scale;
    final up = scale.valueAt(_fraction + scale.step);
    final down = scale.valueAt(_fraction - scale.step);
    return Semantics(
      slider: true,
      enabled: _enabled,
      value: _label(scale.clamp(widget.value)),
      increasedValue: _label(up),
      decreasedValue: _label(down),
      onIncrease: _enabled ? () => _step(up) : null,
      onDecrease: _enabled ? () => _step(down) : null,
      child: GlassKeyFocus(
        enabled: _enabled,
        onAdjust: _enabled ? (d) => _step(d > 0 ? up : down) : null,
        child: MouseRegion(
          cursor: _enabled ? SystemMouseCursors.click : MouseCursor.defer,
          child: Listener(
            onPointerDown: _enabled
                ? (_) {
                    _reported = null;
                    _springPress(1);
                    widget.onChangeStart?.call(widget.value);
                  }
                : null,
            onPointerUp: _enabled ? (_) => _release() : null,
            onPointerCancel: _enabled ? (_) => _release() : null,
            child: GestureDetector(
              excludeFromSemantics: true,
              onTapUp: _enabled ? (d) => _set(d.localPosition) : null,
              onHorizontalDragUpdate: _enabled && !_vertical
                  ? (d) => _set(d.localPosition)
                  : null,
              onVerticalDragUpdate: _enabled && _vertical
                  ? (d) => _set(d.localPosition)
                  : null,
              child: Opacity(
                opacity: _enabled ? 1 : 0.5,
                child: SizedBox(
                  width: _vertical ? widget._height : null,
                  height: _vertical ? null : widget._height,
                  child: LayoutBuilder(
                    builder: (context, constraints) {
                      final length = _vertical
                          ? constraints.maxHeight
                          : constraints.maxWidth;
                      _length = length.isFinite
                          ? length
                          : ControlMetrics.sliderUnboundedLength;
                      final bar = AnimatedBuilder(
                        animation: _press,
                        builder: (context, _) {
                          final track = SliderTrack(
                            geometry: _geometry,
                            fillFrom: null,
                            fillTo: _fraction,
                            thumbs: [_fraction],
                            pressed: [_press.value],
                            active: active,
                            inactive: inactive,
                            mode: widget.mode,
                            height: widget._height,
                            trackThickness: widget.compact
                                ? ControlMetrics.compactSliderTrack
                                : ControlMetrics.sliderTrack,
                            thumbWidth: widget._thumbWidth,
                            thumbHeight: widget.compact
                                ? ControlMetrics.compactSliderThumbHeight
                                : ControlMetrics.sliderThumbHeight,
                          );
                          final label = widget.label;
                          if (label == null || _press.value <= 0.01) {
                            return track;
                          }
                          return Stack(
                            clipBehavior: Clip.none,
                            children: [
                              Positioned.fill(child: track),
                              _bubble(context, label),
                            ],
                          );
                        },
                      );
                      return SizedBox(
                        width: _vertical ? null : _length,
                        height: _vertical ? _length : null,
                        child: bar,
                      );
                    },
                  ),
                ),
              ),
            ),
          ),
        ),
      ),
    );
  }

  /// A step from a key or a screen reader: a whole change, as Material's.
  void _step(double value) {
    if (value == widget.value) return;
    widget.onChangeStart?.call(widget.value);
    widget.onChanged?.call(value);
    widget.onChangeEnd?.call(value);
  }

  /// [label] in a glass capsule over the thumb (at its start side on a
  /// vertical slider), fading in with the press.
  Widget _bubble(BuildContext context, String label) {
    final centre = _geometry.centre(_fraction);
    final rtl = Directionality.of(context) == TextDirection.rtl;
    final gap = ControlMetrics.sliderBubbleGap;
    final bubble = ExcludeSemantics(
      child: Opacity(
        opacity: _press.value.clamp(0.0, 1.0),
        child: IgnorePointer(
          child: LiquidGlass(
            mode: widget.mode,
            shape: const GlassShape.capsule(),
            padding: const EdgeInsets.symmetric(horizontal: 10, vertical: 5),
            child: Text(
              label,
              maxLines: 1,
              style: const TextStyle(
                fontSize: 13,
                fontWeight: FontWeight.w600,
                fontFeatures: [FontFeature.tabularFigures()],
              ),
            ),
          ),
        ),
      ),
    );
    if (_vertical) {
      return PositionedDirectional(
        end: widget._height + gap,
        bottom: centre,
        child: FractionalTranslation(
          translation: const Offset(0, 0.5),
          child: bubble,
        ),
      );
    }
    return PositionedDirectional(
      start: centre,
      bottom: widget._height + gap,
      child: FractionalTranslation(
        translation: Offset(rtl ? 0.5 : -0.5, 0),
        child: bubble,
      ),
    );
  }

  void _release() {
    // The pointer can lift after the slider has gone.
    if (!mounted) return;
    _springPress(0);
    final end = widget.onChangeEnd;
    if (end == null) return;
    // A tap picks its value after the pointer is up: report once it has.
    scheduleMicrotask(() => end(_reported ?? widget.value));
  }
}
