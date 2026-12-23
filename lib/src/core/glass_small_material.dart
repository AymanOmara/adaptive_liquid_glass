import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'glass_json.dart';

/// The tone and fill small shapes use instead of their variant's own.
///
/// SwiftUI gives glass up to 64 pt on its shorter side a different material:
/// its level follows the average luma of the page under it, while the page's
/// own detail is flattened and its colour kept. It fades out between the
/// variant's `smallSizeLo` and `smallSizeHi`; its `smallToneKnots` still run
/// last.
@immutable
class GlassSmallMaterial {
  /// Creates a small-shape material.
  const GlassSmallMaterial({
    required this.saturation,
    required this.toneKnots,
    required this.toneLumaMix,
    required this.fillColor,
    required this.fillOpacity,
    required this.ambientLift,
  });

  /// Reads a complete set from [j]; throws a [FormatException] on a gap.
  factory GlassSmallMaterial.fromJson(Map<String, Object?> j) {
    double number(String k) => switch (j[k]) {
      final num v => v.toDouble(),
      _ => throw FormatException('smallMaterial.$k: expected a number'),
    };
    final knots = GlassJson.knots(j, 'toneKnots', const []);
    if (knots.isEmpty) {
      throw const FormatException('smallMaterial.toneKnots: expected 9');
    }
    if (j['fillColor'] == null) {
      throw const FormatException('smallMaterial.fillColor: missing');
    }
    return GlassSmallMaterial(
      saturation: number('saturation'),
      toneKnots: knots,
      toneLumaMix: number('toneLumaMix'),
      fillColor: GlassJson.color(j, 'fillColor', const Color(0xFF000000)),
      fillOpacity: number('fillOpacity'),
      ambientLift: number('ambientLift'),
    );
  }

  /// Chroma gain on the frosted backdrop.
  final double saturation;

  /// Grey tone curve after [saturation]: outputs at inputs `i / 8`.
  final List<double> toneKnots;

  /// How far [toneKnots] move luma only (1) rather than each channel (0).
  final double toneLumaMix;

  /// Colour washed over the toned backdrop.
  final Color fillColor;

  /// Strength of [fillColor].
  final double fillOpacity;

  /// Lift by the average luma under the glass beyond 0.2.
  final double ambientLift;

  /// JSON form; [fillColor] is written as `"#RRGGBB"`.
  Map<String, Object> toJson() => {
    'saturation': saturation,
    'toneKnots': toneKnots,
    'toneLumaMix': toneLumaMix,
    'fillColor': GlassJson.hex(fillColor),
    'fillOpacity': fillOpacity,
    'ambientLift': ambientLift,
  };

  @override
  bool operator ==(Object other) =>
      other is GlassSmallMaterial &&
      other.saturation == saturation &&
      listEquals(other.toneKnots, toneKnots) &&
      other.toneLumaMix == toneLumaMix &&
      other.fillColor == fillColor &&
      other.fillOpacity == fillOpacity &&
      other.ambientLift == ambientLift;

  @override
  int get hashCode => Object.hash(
    saturation,
    Object.hashAll(toneKnots),
    toneLumaMix,
    fillColor,
    fillOpacity,
    ambientLift,
  );
}
