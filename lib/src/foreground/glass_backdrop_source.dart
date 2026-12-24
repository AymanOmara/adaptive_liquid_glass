import 'dart:typed_data';
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';
import 'package:flutter/scheduler.dart';
import 'package:flutter/widgets.dart';

import 'glass_backdrop_sources.dart';

/// Marks content that glass floats over, enabling `GlassForeground`.
///
/// Costs a low-resolution GPU readback every 250 ms, which the glass groups
/// of a page share.
class GlassBackdropSource extends StatefulWidget {
  /// Creates a source.
  const GlassBackdropSource({super.key, required this.child});

  /// The content behind the glass.
  final Widget child;

  @override
  State<GlassBackdropSource> createState() => _GlassBackdropSourceState();
}

class _GlassBackdropSourceState extends State<GlassBackdropSource> {
  final GlobalKey _key = GlobalKey();

  @override
  void initState() {
    super.initState();
    GlassBackdropSources.instance.add(_key);
  }

  // Inactive elements have no render object to look up, so a source is
  // registered only while active.
  @override
  void activate() {
    super.activate();
    GlassBackdropSources.instance.add(_key);
  }

  @override
  void deactivate() {
    GlassBackdropSources.instance.remove(_key);
    super.deactivate();
  }

  @override
  void dispose() {
    GlassBackdropSources.instance.remove(_key);
    super.dispose();
  }

  @override
  Widget build(BuildContext context) =>
      RepaintBoundary(key: _key, child: widget.child);
}

/// A low-resolution copy of a source's pixels.
typedef _Capture = ({ByteData data, int width, int height});

const double _captureScale = 0.25;

/// Captures being read back, with the frame each is of. The groups of a page
/// sample in the same tick, and a readback covers the whole source, so they
/// share it as long as no new frame has been drawn.
final Expando<(int, Future<_Capture?>)> _captures =
    Expando<(int, Future<_Capture?>)>();

int _frame = 0;
bool _watchingFrame = false;

Future<_Capture?> _capture(RenderRepaintBoundary boundary) {
  if (!_watchingFrame) {
    _watchingFrame = true;
    SchedulerBinding.instance.addPostFrameCallback((_) {
      _watchingFrame = false;
      _frame++;
    });
  }
  final shared = _captures[boundary];
  if (shared != null && shared.$1 == _frame) return shared.$2;
  final own = (_frame, _readBack(boundary));
  _captures[boundary] = own;
  // Not kept once read: a texture (a video) changes without a frame.
  void drop() {
    if (identical(_captures[boundary], own)) _captures[boundary] = null;
  }

  own.$2.then((_) => drop(), onError: (Object _) => drop());
  return own.$2;
}

Future<_Capture?> _readBack(RenderRepaintBoundary boundary) async {
  final ui.Image image = await boundary.toImage(pixelRatio: _captureScale);
  try {
    final data = await image.toByteData(format: ui.ImageByteFormat.rawRgba);
    if (data == null) return null;
    return (data: data, width: image.width, height: image.height);
  } finally {
    image.dispose();
  }
}

/// Mean relative luminance of [globalRegion] within [boundary].
Future<double?> sampleLuminance(
  RenderRepaintBoundary boundary,
  Rect globalRegion,
) async {
  if (!boundary.attached || boundary.debugNeedsPaint) return null;
  final toLocal = Matrix4.tryInvert(boundary.getTransformTo(null));
  if (toLocal == null) return null;
  final local = MatrixUtils.transformRect(
    toLocal,
    globalRegion,
  ).intersect(Offset.zero & boundary.size);
  if (local.isEmpty) return null;
  final capture = await _capture(boundary);
  if (capture == null) return null;
  final (:data, :width, :height) = capture;
  final x0 = (local.left * _captureScale).floor().clamp(0, width - 1);
  final y0 = (local.top * _captureScale).floor().clamp(0, height - 1);
  final x1 = (local.right * _captureScale).ceil().clamp(x0 + 1, width);
  final y1 = (local.bottom * _captureScale).ceil().clamp(y0 + 1, height);
  var sum = 0.0;
  var n = 0;
  for (var y = y0; y < y1; y++) {
    for (var x = x0; x < x1; x++) {
      final i = (y * width + x) * 4;
      sum +=
          (0.2126 * data.getUint8(i) +
              0.7152 * data.getUint8(i + 1) +
              0.0722 * data.getUint8(i + 2)) /
          255;
      n++;
    }
  }
  return n == 0 ? null : sum / n;
}
