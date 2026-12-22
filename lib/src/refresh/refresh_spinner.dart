import 'dart:math' as math;

import 'package:flutter/foundation.dart' show ValueListenable;
import 'package:flutter/scheduler.dart' show Ticker;
import 'package:flutter/widgets.dart';

import 'refresh_metrics.dart';

/// `UIRefreshControl`'s spinner, measured spoke by spoke from SwiftUI's
/// `.refreshable` on iOS 26.4: the pull darkens the spokes one after the
/// other to the full colour, the refresh eases them into the turning
/// spinner through half a turn, and its end shrinks it away.
class RefreshSpinner extends StatefulWidget {
  /// Creates the spinner.
  const RefreshSpinner({
    super.key,
    required this.progress,
    required this.refreshing,
    required this.color,
    required this.animate,
  });

  /// The pull's share of the threshold, 0 to 1; after a refresh, the size
  /// of the spinner on its way out.
  final double progress;

  /// Whether the spinner turns.
  final bool refreshing;

  /// The spokes' colour at full strength.
  final Color color;

  /// False with Reduce Motion: the refreshing spinner stands still.
  final bool animate;

  @override
  State<RefreshSpinner> createState() => _RefreshSpinnerState();
}

class _RefreshSpinnerState extends State<RefreshSpinner>
    with SingleTickerProviderStateMixin {
  late final Ticker _ticker;

  /// Seconds since the refresh started.
  final _elapsed = ValueNotifier<double>(0);

  /// The refresh is over and the spinner shrinks, still turning.
  bool _ending = false;

  @override
  void initState() {
    super.initState();
    _ticker = createTicker(
      (elapsed) => _elapsed.value =
          elapsed.inMicroseconds / Duration.microsecondsPerSecond,
    );
    _sync();
  }

  @override
  void didUpdateWidget(RefreshSpinner oldWidget) {
    super.didUpdateWidget(oldWidget);
    if (widget.refreshing) {
      _ending = false;
    } else if (oldWidget.refreshing) {
      _ending = widget.progress > 0;
    } else if (widget.progress <= 0 || widget.progress > oldWidget.progress) {
      // Gone, or pulled again.
      _ending = false;
    }
    _sync();
  }

  void _sync() {
    final turning = widget.animate && (widget.refreshing || _ending);
    if (turning && !_ticker.isActive) {
      _elapsed.value = 0;
      _ticker.start();
    } else if (!turning && _ticker.isActive) {
      _ticker.stop();
    }
  }

  @override
  void dispose() {
    _ticker.dispose();
    _elapsed.dispose();
    super.dispose();
  }

  @override
  Widget build(BuildContext context) {
    final progress = widget.progress.clamp(0.0, 1.0);
    final spokes = CustomPaint(
      size: const Size.square(RefreshMetrics.spinnerSize),
      painter: _SpokesPainter(
        color: widget.color,
        progress: progress,
        turning: widget.refreshing || _ending,
        elapsed: widget.animate ? _elapsed : null,
      ),
    );
    return _ending
        ? Opacity(
            opacity: progress,
            child: Transform.scale(scale: progress, child: spokes),
          )
        : spokes;
  }
}

class _SpokesPainter extends CustomPainter {
  _SpokesPainter({
    required this.color,
    required this.progress,
    required this.turning,
    required this.elapsed,
  }) : super(repaint: elapsed);

  final Color color;
  final double progress;
  final bool turning;

  /// Null while standing still.
  final ValueListenable<double>? elapsed;

  @override
  void paint(Canvas canvas, Size size) {
    final radius = size.width / 2;
    final spoke = RRect.fromLTRBXY(
      -radius / 10,
      -radius / 3,
      radius / 10,
      -radius,
      radius / 10,
      radius / 10,
    );
    final time = elapsed?.value;
    // What is left of the pulled look: a critically damped spring.
    final left = !turning || time == null
        ? 0.0
        : (1 + RefreshMetrics.spinSettle * time) *
              math.exp(-RefreshMetrics.spinSettle * time);
    const count = RefreshMetrics.spokeCount;
    final head = count - 1 + ((time ?? 0) * count).floor();
    canvas
      ..save()
      ..translate(radius, radius);
    if (turning && time != null) canvas.rotate(math.pi * (1 - left));
    for (var i = 0; i < count; i++) {
      final double alpha;
      if (turning) {
        final spinning =
            RefreshMetrics.headSpoke -
            RefreshMetrics.spokeStep * ((head - i) % count);
        alpha = spinning + (1 - spinning) * left;
      } else {
        alpha = RefreshMetrics.spokeReveal(i, progress);
      }
      if (alpha > 0) {
        canvas.drawRRect(
          spoke,
          Paint()..color = color.withValues(alpha: color.a * alpha),
        );
      }
      canvas.rotate(2 * math.pi / count);
    }
    canvas.restore();
  }

  @override
  bool shouldRepaint(_SpokesPainter old) =>
      old.color != color ||
      old.progress != progress ||
      old.turning != turning ||
      old.elapsed != elapsed;
}
