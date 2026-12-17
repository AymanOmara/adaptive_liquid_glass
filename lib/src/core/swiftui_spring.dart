import 'dart:math' as math;

import 'package:flutter/physics.dart';

/// Converts SwiftUI's `.spring(response:dampingFraction:)` to Flutter.
///
/// SwiftUI: stiffness = (2π / response)², damping = 4π·ζ / response, mass 1.
///
/// [response] must be positive (a zero response is an infinitely stiff
/// spring) and [dampingFraction] must not be negative (a negative one
/// grows without end); both are asserted in debug builds.
SpringDescription swiftUISpring({
  required double response,
  required double dampingFraction,
}) {
  assert(response > 0, 'A spring response must be positive, got $response.');
  assert(
    dampingFraction >= 0,
    'A damping fraction cannot be negative, got $dampingFraction.',
  );
  return SpringDescription(
    mass: 1,
    stiffness: math.pow(2 * math.pi / response, 2).toDouble(),
    damping: 4 * math.pi * dampingFraction / response,
  );
}
