import 'dart:math' as math;
import 'dart:ui' as ui;

import 'package:flutter/rendering.dart';

import '../core/glass_colors.dart';
import 'glass_frame_uniforms.dart';
import 'glass_shape_uniform.dart';

/// Records [frame]'s glass without its backdrop: shadow, fill, tint and rim,
/// but no blur or lens. For glass drawn where the shader cannot see the page
/// (see `FadedGlassLayer`).
///
/// [toCanvas] maps the frame's texture space (physical px on the screen) to
/// the picture's coordinates.
ui.Picture recordFlatGlass(GlassFrameUniforms frame, Matrix4 toCanvas) {
  final recorder = ui.PictureRecorder();
  final canvas = Canvas(recorder)..transform(toCanvas.storage);
  for (final shape in frame.shapes) {
    _paintShape(canvas, frame, shape);
  }
  return recorder.endRecording();
}

void _paintShape(
  Canvas canvas,
  GlassFrameUniforms frame,
  GlassShapeUniform shape,
) {
  final look = frame.constants.of(shape.variant, frame.brightness);
  final dpr = frame.devicePixelRatio;
  final path = _outline(shape);
  final shadow = look.shadowOpacity;
  if (shadow > 0 && look.shadowRadius > 0) {
    // The shader's shadow is at full strength on the edge, where a blurred
    // shape is at half.
    canvas.drawPath(
      path.shift(Offset(0, look.shadowOffsetY * dpr)),
      Paint()
        ..color = GlassColors.black.withValues(alpha: math.min(1, shadow * 2))
        ..maskFilter = MaskFilter.blur(
          BlurStyle.outer,
          look.shadowRadius * dpr / 2,
        ),
    );
  }
  final tint = shape.tint;
  final opaque = frame.opaqueColor;
  canvas.drawPath(
    path,
    Paint()
      ..color = opaque ?? look.fillColor.withValues(alpha: look.fillOpacity),
  );
  if (tint != null) {
    canvas.drawPath(
      path,
      Paint()
        ..color = tint.withValues(
          alpha: (look.tintStrength * tint.a).clamp(0.0, 1.0),
        ),
    );
  }
  if (opaque != null) return;
  // Half of the stroke is outside the shape.
  canvas
    ..save()
    ..clipPath(path)
    ..drawPath(
      path,
      Paint()
        ..style = PaintingStyle.stroke
        ..strokeWidth = look.rimWidth * dpr * 2
        ..color = GlassColors.white.withValues(alpha: look.rimIntensity * 0.6),
    )
    ..restore();
}

Path _outline(GlassShapeUniform shape) {
  final radius = Radius.circular(
    math.min(shape.radius, shape.rect.shortestSide / 2),
  );
  return shape.cornerExponent == null
      ? (Path()..addRSuperellipse(
          RSuperellipse.fromRectAndRadius(shape.rect, radius),
        ))
      : (Path()..addRRect(RRect.fromRectAndRadius(shape.rect, radius)));
}
