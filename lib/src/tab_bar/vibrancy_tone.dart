import 'tab_bar_ios27.dart';
import 'tab_bar_metrics.dart';
import 'vibrancy_kind.dart';

/// `tab_vibrancy.frag`'s uTone for [kind]: its three numbers, then the
/// shader's own kind.
(double, double, double, double) vibrancyTone(
  VibrancyKind kind, {
  required bool dark,
}) => TabBarIos27.active ? _ios27(kind, dark) : _ios26(kind, dark);

/// `tab_vibrancy.frag`'s uBlur for [kind], in points.
double vibrancyBlur(VibrancyKind kind) =>
    TabBarIos27.active && kind == VibrancyKind.pill ? TabBarIos27.pillBlur : 0;

(double, double, double, double) _ios27(VibrancyKind kind, bool dark) =>
    switch (kind) {
      // Kind 3: one lightness moves every channel.
      VibrancyKind.tint =>
        dark
            ? (
                TabBarIos27.tintGainDark,
                TabBarIos27.tintReferenceDark,
                TabBarIos27.tintPeakDark,
                3,
              )
            : (TabBarIos27.tintGain, TabBarIos27.tintReference, 0, 3),
      // Kind 4: it shades by lightness, so the glass keeps its colour.
      VibrancyKind.pill =>
        dark
            ? (
                TabBarIos27.pillScaleDark,
                TabBarIos27.pillLightnessDark,
                TabBarIos27.pillLiftDark,
                4,
              )
            : (
                TabBarIos27.pillScale,
                TabBarIos27.pillLightness,
                TabBarIos27.pillLift,
                4,
              ),
      // Solid ink: the labels no longer follow the glass.
      VibrancyKind.label => (0, 0, 0, 0),
    };

(double, double, double, double) _ios26(VibrancyKind kind, bool dark) {
  final (a, b, c) = switch (kind) {
    VibrancyKind.tint => (
      TabBarMetrics.tintVibrancyGain,
      dark
          ? TabBarMetrics.tintVibrancyReferenceDark
          : TabBarMetrics.tintVibrancyReference,
      0.0,
    ),
    VibrancyKind.pill =>
      dark
          ? (
              TabBarMetrics.pillVibrancyScaleDark,
              TabBarMetrics.pillVibrancyGammaDark,
              TabBarMetrics.pillVibrancyLiftDark,
            )
          : (
              TabBarMetrics.pillVibrancyScale,
              TabBarMetrics.pillVibrancyGamma,
              0.0,
            ),
    VibrancyKind.label =>
      dark
          ? (
              TabBarMetrics.vibrancyLightnessGainDark,
              TabBarMetrics.vibrancyReferenceDark,
              TabBarMetrics.vibrancyChromaGainDark,
            )
          : (
              TabBarMetrics.vibrancyLightnessGain,
              TabBarMetrics.vibrancyReference,
              TabBarMetrics.vibrancyChromaGain,
            ),
  };
  return (a, b, c, kind.index.toDouble());
}
