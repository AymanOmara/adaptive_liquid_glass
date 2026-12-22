/// iOS 26's pull to refresh, measured from SwiftUI's `.refreshable` on
/// iOS 26.4 (`-controls refreshmotion`, frame dumps of `idb ui swipe
/// --delta 5` pulls; tool/fidelity/record_component_motion.sh).
abstract final class RefreshMetrics {
  /// The overscroll that starts the refresh, while the finger is still
  /// down. Measured: pulls whose list moved 146.7, 155.6, 162.0 and 170.6
  /// pt did not refresh; 174.7 and more did, the spinner's last spoke
  /// showing at ~175 pt in every take.
  static const double triggerDistance = 173;

  /// The finger's travel past the top that starts the refresh, whichever
  /// of it and [triggerDistance] comes first. Measured: UIScrollView's
  /// rubber band reaches 173 pt after about 315 pt of finger travel (305
  /// did not refresh, 320 did). `GlassRefreshScrollPhysics` reaches
  /// [triggerDistance] there; this catches scrollables with other physics
  /// (Flutter's bouncing friction needs over 400 for the same overscroll).
  static const double triggerTravel = 315;

  /// UIScrollView's rubber band under a pull from the top, the content's
  /// travel per finger travel as the pull starts. Fitted to SwiftUI's
  /// List on iOS 26.4 with [rubberBandReach] (`-controls refreshmotion`,
  /// six `idb ui swipe --delta 5` pulls of 50-300 pt moved it 40.0, 73.7,
  /// 99.3, 123.7, 146.7 and 168.3 pt; rms 1.4 pt). The constant usually
  /// quoted for UIKit, 0.55 with the whole viewport as reach, gives 139 pt
  /// at 300; Flutter's bouncing friction (0.52) gives 133.
  static const double rubberBandStiffness = 0.84;

  /// The rubber band's reach, the most the content can be pulled, as a
  /// fraction of the viewport's height (fitted with [rubberBandStiffness]:
  /// 491 pt in the 874-pt List).
  static const double rubberBandReach = 0.562;

  /// The room the indicator keeps while refreshing: the content is held
  /// this far down and the spinner centred in it. Measured from SwiftUI's
  /// `.refreshable` on iOS 26.4 (a plain List held 60.3 pt below its rest,
  /// spinner centred 30 pt below the list's top inset, two takes).
  static const double indicatorExtent = 60;

  /// The Material path's box around its ring. SwiftUI draws no disk
  /// behind the spinner (measured: the page around it stays pure white).
  static const double diskSize = 36;

  /// The spinner's diameter, spoke tip to spoke tip (measured: 30 pt,
  /// 186-216 across, centred 92 pt down on iPhone 17 Pro).
  static const double spinnerSize = 30;

  /// The Material ring's diameter.
  static const double ringSize = 20;

  /// SwiftUI spring response for the indicator's snap-back once the
  /// refresh ends. Measured from SwiftUI's `.refreshable` on iOS 26.4 (the
  /// list's return from its ~60 pt hold, tool/fidelity/component_motion.py
  /// --last): median 0.47 over four takes (0.46-0.51).
  static const double snapResponse = 0.47;

  /// SwiftUI damping fraction for the snap-back (fits 0.76-0.78).
  static const double snapDamping = 0.77;

  /// SwiftUI spring response for the content easing from the released
  /// pull into the hold. Fitted to SwiftUI's `.refreshable` on iOS 26.4
  /// (UIScrollView's bounce into its refresh inset, two takes jointly,
  /// rms 1.9 pt over ~130 pt).
  static const double holdResponse = 0.30;

  /// SwiftUI damping fraction for the settle into the hold (overdamped:
  /// a fast start and a long tail, as UIScrollView's bounce).
  static const double holdDamping = 1.43;

  /// SwiftUI spring response for the content's bounce back after a pull
  /// released short of the refresh. Fitted to SwiftUI's List on iOS 26.4
  /// (`-controls refreshmotion`, 97- and 121-pt pulls released, 60 fps
  /// dumps; jointly with [bounceDamping] and [bounceLaunch], rms 0.9 pt).
  /// Flutter's bouncing simulation is off by 8 pt rms on the same takes.
  static const double bounceResponse = 0.58;

  /// SwiftUI damping fraction for the bounce back: critically damped
  /// (free fits gave 1.00 and 1.01).
  static const double bounceDamping = 1;

  /// The bounce back's starting speed toward the rest, in units of the
  /// overscroll times the spring's angular frequency: UIScrollView starts
  /// it moving rather than from rest, whatever the finger's speed (0.69
  /// and 0.73 in the two takes, finger moving down at release).
  static const double bounceLaunch = 0.71;

  /// The spinner's spokes.
  static const int spokeCount = 8;

  /// The turning spinner's head spoke, as a share of the full colour the
  /// pull ends on; each spoke behind it is [spokeStep] fainter. Measured
  /// on iOS 26.4 (SwiftUI `.refreshable`, 60 fps recording).
  static const double headSpoke = 0.577;

  /// See [headSpoke].
  static const double spokeStep = 0.082;

  /// The critically damped spring (in 1/s) that takes the spokes from the
  /// full colour to the turning spinner, through half a turn, once the
  /// refresh starts. Measured with [headSpoke]: within 0.03 in opacity
  /// and 7 degrees for the first 0.8 s.
  static const double spinSettle = 6;

  /// Each spoke's opacity by the pull's share of the threshold, measured
  /// from a slow pull (iOS 26.4) and the same on the way back up.
  static const List<(double, List<double>)> _reveal = [
    (0.25, [0, 0, 0, 0, 0, 0, 0, 0]),
    (0.354, [0.14, 0.021, 0, 0, 0, 0, 0, 0]),
    (0.46, [0.27, 0.073, 0, 0, 0, 0, 0, 0]),
    (0.556, [0.43, 0.2, 0, 0, 0, 0, 0, 0]),
    (0.651, [0.6, 0.37, 0.12, 0, 0, 0, 0, 0]),
    (0.698, [0.67, 0.46, 0.22, 0.01, 0, 0, 0, 0]),
    (0.746, [0.75, 0.56, 0.36, 0.16, 0, 0, 0, 0]),
    (0.799, [0.83, 0.68, 0.51, 0.38, 0.22, 0.073, 0, 0]),
    (0.831, [0.86, 0.73, 0.61, 0.48, 0.36, 0.23, 0.1, 0]),
    (0.862, [0.89, 0.79, 0.68, 0.58, 0.47, 0.37, 0.26, 0.17]),
    (0.889, [0.91, 0.84, 0.76, 0.67, 0.6, 0.51, 0.42, 0.35]),
    (0.915, [0.94, 0.88, 0.81, 0.76, 0.68, 0.62, 0.56, 0.5]),
    (0.958, [0.97, 0.93, 0.89, 0.85, 0.82, 0.79, 0.75, 0.7]),
    (1, [1, 0.97, 0.94, 0.94, 0.91, 0.89, 0.87, 0.86]),
  ];

  /// The opacity of spoke [index] (clockwise from the top) at [progress].
  static double spokeReveal(int index, double progress) {
    var (from, before) = _reveal.first;
    if (progress <= from) return before[index];
    for (final (to, after) in _reveal.skip(1)) {
      if (progress <= to) {
        final share = (progress - from) / (to - from);
        return before[index] + (after[index] - before[index]) * share;
      }
      (from, before) = (to, after);
    }
    return before[index];
  }
}
