import 'dart:math' as math;

import 'package:adaptive_liquid_glass/src/core/swiftui_spring.dart';
import 'package:flutter/physics.dart';
import 'package:flutter_test/flutter_test.dart';

/// The largest value [s] reaches springing from 0 to 1 over [seconds].
double _peak(SpringDescription s, {double seconds = 3}) {
  final sim = SpringSimulation(s, 0, 1, 0);
  var peak = 0.0;
  for (var t = 0.0; t <= seconds; t += 1 / 240) {
    peak = math.max(peak, sim.x(t));
  }
  return peak;
}

void main() {
  test('dampingFraction 1 is critically damped', () {
    final s = swiftUISpring(response: 0.5, dampingFraction: 1);
    expect(s.mass, 1);
    expect(s.damping * s.damping, closeTo(4 * s.mass * s.stiffness, 1e-6));
  });

  test('stiffness follows the response period', () {
    final s = swiftUISpring(response: 0.5, dampingFraction: 0.7);
    expect(s.stiffness, closeTo(math.pow(2 * math.pi / 0.5, 2), 1e-9));
    expect(s.damping, closeTo(4 * math.pi * 0.7 / 0.5, 1e-9));
  });

  test('the damping ratio is the damping fraction', () {
    for (final f in [0.0, 0.25, 0.5, 0.86, 1.0, 1.5]) {
      final s = swiftUISpring(response: 0.4, dampingFraction: f);
      final ratio = s.damping / (2 * math.sqrt(s.stiffness * s.mass));
      expect(ratio, closeTo(f, 1e-9), reason: 'dampingFraction $f');
    }
  });

  test('a shorter response is a stiffer spring', () {
    final fast = swiftUISpring(response: 0.2, dampingFraction: 0.8);
    final slow = swiftUISpring(response: 0.8, dampingFraction: 0.8);
    expect(fast.stiffness, greaterThan(slow.stiffness));
    // Halving the response quadruples the stiffness.
    final half = swiftUISpring(response: 0.4, dampingFraction: 0.8);
    expect(fast.stiffness, closeTo(4 * half.stiffness, 1e-6));
  });

  test('a tiny response is still finite', () {
    final s = swiftUISpring(response: 1e-4, dampingFraction: 1);
    expect(s.stiffness.isFinite, isTrue);
    expect(s.damping.isFinite, isTrue);
  });

  test('dampingFraction 0 has no damping', () {
    final s = swiftUISpring(response: 0.5, dampingFraction: 0);
    expect(s.damping, 0);
    expect(s.stiffness, greaterThan(0));
  });

  test('critical and over damping do not overshoot; under damping does', () {
    expect(
      _peak(swiftUISpring(response: 0.3, dampingFraction: 1)),
      lessThanOrEqualTo(1 + 1e-9),
    );
    expect(
      _peak(swiftUISpring(response: 0.3, dampingFraction: 1.4)),
      lessThanOrEqualTo(1 + 1e-9),
    );
    expect(
      _peak(swiftUISpring(response: 0.3, dampingFraction: 0.5)),
      greaterThan(1.1),
    );
  });

  test('a spring settles on its target within a few responses', () {
    final sim = SpringSimulation(
      swiftUISpring(response: 0.35, dampingFraction: 0.82),
      0,
      1,
      0,
    );
    expect(sim.x(2), closeTo(1, 1e-3));
  });

  test('zero response is rejected', () {
    expect(
      () => swiftUISpring(response: 0, dampingFraction: 1),
      throwsAssertionError,
    );
  });

  test('negative response is rejected', () {
    expect(
      () => swiftUISpring(response: -0.5, dampingFraction: 1),
      throwsAssertionError,
    );
  });

  test('negative damping fraction is rejected', () {
    expect(
      () => swiftUISpring(response: 0.5, dampingFraction: -0.1),
      throwsAssertionError,
    );
  });
}
