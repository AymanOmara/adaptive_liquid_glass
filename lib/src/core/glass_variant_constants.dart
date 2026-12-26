import 'package:flutter/foundation.dart';
import 'package:flutter/painting.dart';

import 'glass_json.dart';
import 'glass_small_material.dart';

/// Per-variant rendering constants (lengths in logical px).
@immutable
class GlassVariantConstants {
  /// Grey tone LUT output knots at inputs `i / 8`, `i = 0..8`
  /// ([identityToneKnots] reproduces the input exactly).
  static const List<double> identityToneKnots = [
    0,
    0.125,
    0.25,
    0.375,
    0.5,
    0.625,
    0.75,
    0.875,
    1,
  ];

  /// Creates variant constants.
  const GlassVariantConstants({
    required this.blurSigma,
    this.blurSizeRef = 0,
    this.frostWideSigma = 0,
    this.frostWideMixEdge = 0,
    this.frostWideMixCentre = 0,
    this.frostWideSizeRef = 0,
    this.frostWideSizeDrop = 0,
    this.toneKnots = identityToneKnots,
    this.smallToneKnots = identityToneKnots,
    this.smallSizeLo = 0,
    this.smallSizeHi = 0,
    this.smallMaterial,
    this.postJacobianMax = 4,
    this.ambientMix = 0,
    this.ambientReach = 0,
    this.shadowOffsetY = 0,
    this.dispersionTangent = 0,
    this.lensEllipse = 0,
    this.backdropInset = 0,
    this.ambientLift = 0,
    this.backdropReach = 0,
    this.bandSplitDrop = 0,
    this.toneLumaMix = 0,
    this.glowStrength = 0.25,
    this.pressLift = 0,
    this.postBlurShare = 0,
    this.pageShare = 0,
    this.pageBlend = 0,
    this.pageBlendSaturation = 1,
    this.pageBlendSigma = 0,
    this.pageBlendSizeLo = 0,
    this.pageBlendSizeHi = 0,
    this.pageMix = 0,
    this.quadLensAmount = 0,
    this.quadLensAmountPerHalf = 0,
    this.quadLensAmountMax = 0,
    this.quadLensBand = 0,
    this.quadLensBandPerHalf = 0,
    this.quadLensShare = 1,
    this.quadLensRound = 0,
    this.outline = 0,
    this.outlineSide = 0,
    this.tintDeepen = 0,
    this.tintLighten = 0,
    this.tintOutline = 0,
    this.lensSpectrum = 0,
    this.normalRadiusScale = 1,
    this.lensEdge = 0,
    this.lensEdgeDecay = 0.6,
    this.rimMix = 0,
    this.rimMixWidth = 1.5,
    this.rimMixCut = 1,
    this.rimMixLumaFloor = 1,
    this.toneLift = 0,
    this.blurAspectPower = 0,
    this.rimBack = 0.35,
    this.edgeSoftness = 0.75,
    this.capsuleEase = 0,
    this.lensVertical = 0,
    this.rimTint = 0,
    this.rimHue = 0,
    this.toneLiftKnee = 0.5,
    this.toneLiftSizeRef = 0,
    required this.lensBand,
    required this.lensStrength,
    required this.lensDecay,
    required this.lensSizeRef,
    required this.dispersion,
    required this.rimWidth,
    required this.rimIntensity,
    required this.fillColor,
    required this.fillOpacity,
    this.fillSizeRef = 0,
    this.fillSizeDrop = 0,
    required this.saturation,
    required this.dim,
    required this.shadowRadius,
    required this.shadowOpacity,
    required this.tintStrength,
  });

  /// The keys [smallMaterial] replaces on small shapes.
  static const _materialKeys = {
    'saturation',
    'toneKnots',
    'smallToneKnots',
    'toneLumaMix',
    'fillColor',
    'fillOpacity',
    'ambientLift',
    'toneLift',
    'dim',
  };

  /// `smallMaterial` from [j]. A set that changes the tone or fill without
  /// naming one drops [base]'s, so the change reaches small shapes too.
  static GlassSmallMaterial? _smallMaterial(
    Map<String, Object?> j,
    GlassVariantConstants base,
  ) {
    if (j.containsKey('smallMaterial')) {
      final m = j['smallMaterial'] as Map?;
      return m == null
          ? null
          : GlassSmallMaterial.fromJson(m.cast<String, Object?>());
    }
    return j.keys.any(_materialKeys.contains) ? null : base.smallMaterial;
  }

  /// Reads keys present in [j]; missing keys come from [base], except that
  /// new tone or fill values without a `smallMaterial` turn that off.
  factory GlassVariantConstants.fromJson(
    Map<String, Object?> j,
    GlassVariantConstants base,
  ) => GlassVariantConstants(
    blurSigma: GlassJson.number(j, 'blurSigma', base.blurSigma),
    blurSizeRef: GlassJson.number(j, 'blurSizeRef', base.blurSizeRef),
    frostWideSigma: GlassJson.number(j, 'frostWideSigma', base.frostWideSigma),
    frostWideMixEdge: GlassJson.number(
      j,
      'frostWideMixEdge',
      base.frostWideMixEdge,
    ),
    frostWideMixCentre: GlassJson.number(
      j,
      'frostWideMixCentre',
      base.frostWideMixCentre,
    ),
    frostWideSizeRef: GlassJson.number(
      j,
      'frostWideSizeRef',
      base.frostWideSizeRef,
    ),
    frostWideSizeDrop: GlassJson.number(
      j,
      'frostWideSizeDrop',
      base.frostWideSizeDrop,
    ),
    toneKnots: GlassJson.knots(j, 'toneKnots', base.toneKnots),
    smallToneKnots: GlassJson.knots(j, 'smallToneKnots', base.smallToneKnots),
    smallSizeLo: GlassJson.number(j, 'smallSizeLo', base.smallSizeLo),
    smallSizeHi: GlassJson.number(j, 'smallSizeHi', base.smallSizeHi),
    smallMaterial: _smallMaterial(j, base),
    postJacobianMax: GlassJson.number(
      j,
      'postJacobianMax',
      base.postJacobianMax,
    ),
    ambientMix: GlassJson.number(j, 'ambientMix', base.ambientMix),
    ambientReach: GlassJson.number(j, 'ambientReach', base.ambientReach),
    shadowOffsetY: GlassJson.number(j, 'shadowOffsetY', base.shadowOffsetY),
    dispersionTangent: GlassJson.number(
      j,
      'dispersionTangent',
      base.dispersionTangent,
    ),
    lensEllipse: GlassJson.number(j, 'lensEllipse', base.lensEllipse),
    backdropInset: GlassJson.number(j, 'backdropInset', base.backdropInset),
    ambientLift: GlassJson.number(j, 'ambientLift', base.ambientLift),
    backdropReach: GlassJson.number(j, 'backdropReach', base.backdropReach),
    bandSplitDrop: GlassJson.number(j, 'bandSplitDrop', base.bandSplitDrop),
    toneLumaMix: GlassJson.number(j, 'toneLumaMix', base.toneLumaMix),
    glowStrength: GlassJson.number(j, 'glowStrength', base.glowStrength),
    pressLift: GlassJson.number(j, 'pressLift', base.pressLift),
    postBlurShare: GlassJson.number(j, 'postBlurShare', base.postBlurShare),
    pageShare: GlassJson.number(j, 'pageShare', base.pageShare),
    pageBlend: GlassJson.number(j, 'pageBlend', base.pageBlend),
    pageBlendSaturation: GlassJson.number(
      j,
      'pageBlendSaturation',
      base.pageBlendSaturation,
    ),
    pageBlendSigma: GlassJson.number(j, 'pageBlendSigma', base.pageBlendSigma),
    pageBlendSizeLo: GlassJson.number(
      j,
      'pageBlendSizeLo',
      base.pageBlendSizeLo,
    ),
    pageBlendSizeHi: GlassJson.number(
      j,
      'pageBlendSizeHi',
      base.pageBlendSizeHi,
    ),
    pageMix: GlassJson.number(j, 'pageMix', base.pageMix),
    quadLensAmount: GlassJson.number(j, 'quadLensAmount', base.quadLensAmount),
    quadLensAmountPerHalf: GlassJson.number(
      j,
      'quadLensAmountPerHalf',
      base.quadLensAmountPerHalf,
    ),
    quadLensAmountMax: GlassJson.number(
      j,
      'quadLensAmountMax',
      base.quadLensAmountMax,
    ),
    quadLensBand: GlassJson.number(j, 'quadLensBand', base.quadLensBand),
    quadLensBandPerHalf: GlassJson.number(
      j,
      'quadLensBandPerHalf',
      base.quadLensBandPerHalf,
    ),
    quadLensShare: GlassJson.number(j, 'quadLensShare', base.quadLensShare),
    quadLensRound: GlassJson.number(j, 'quadLensRound', base.quadLensRound),
    outline: GlassJson.number(j, 'outline', base.outline),
    outlineSide: GlassJson.number(j, 'outlineSide', base.outlineSide),
    tintDeepen: GlassJson.number(j, 'tintDeepen', base.tintDeepen),
    tintLighten: GlassJson.number(j, 'tintLighten', base.tintLighten),
    tintOutline: GlassJson.number(j, 'tintOutline', base.tintOutline),
    lensSpectrum: GlassJson.number(j, 'lensSpectrum', base.lensSpectrum),
    normalRadiusScale: GlassJson.number(
      j,
      'normalRadiusScale',
      base.normalRadiusScale,
    ),
    lensEdge: GlassJson.number(j, 'lensEdge', base.lensEdge),
    lensEdgeDecay: GlassJson.number(j, 'lensEdgeDecay', base.lensEdgeDecay),
    rimMix: GlassJson.number(j, 'rimMix', base.rimMix),
    rimMixWidth: GlassJson.number(j, 'rimMixWidth', base.rimMixWidth),
    rimMixCut: GlassJson.number(j, 'rimMixCut', base.rimMixCut),
    rimMixLumaFloor: GlassJson.number(
      j,
      'rimMixLumaFloor',
      base.rimMixLumaFloor,
    ),
    toneLift: GlassJson.number(j, 'toneLift', base.toneLift),
    blurAspectPower: GlassJson.number(
      j,
      'blurAspectPower',
      base.blurAspectPower,
    ),
    rimBack: GlassJson.number(j, 'rimBack', base.rimBack),
    edgeSoftness: GlassJson.number(j, 'edgeSoftness', base.edgeSoftness),
    capsuleEase: GlassJson.number(j, 'capsuleEase', base.capsuleEase),
    lensVertical: GlassJson.number(j, 'lensVertical', base.lensVertical),
    rimTint: GlassJson.number(j, 'rimTint', base.rimTint),
    rimHue: GlassJson.number(j, 'rimHue', base.rimHue),
    toneLiftKnee: GlassJson.number(j, 'toneLiftKnee', base.toneLiftKnee),
    toneLiftSizeRef: GlassJson.number(
      j,
      'toneLiftSizeRef',
      base.toneLiftSizeRef,
    ),
    lensBand: GlassJson.number(j, 'lensBand', base.lensBand),
    lensStrength: GlassJson.number(j, 'lensStrength', base.lensStrength),
    lensDecay: GlassJson.number(j, 'lensDecay', base.lensDecay),
    lensSizeRef: GlassJson.number(j, 'lensSizeRef', base.lensSizeRef),
    dispersion: GlassJson.number(j, 'dispersion', base.dispersion),
    rimWidth: GlassJson.number(j, 'rimWidth', base.rimWidth),
    rimIntensity: GlassJson.number(j, 'rimIntensity', base.rimIntensity),
    fillColor: GlassJson.color(j, 'fillColor', base.fillColor),
    fillOpacity: GlassJson.number(j, 'fillOpacity', base.fillOpacity),
    fillSizeRef: GlassJson.number(j, 'fillSizeRef', base.fillSizeRef),
    fillSizeDrop: GlassJson.number(j, 'fillSizeDrop', base.fillSizeDrop),
    saturation: GlassJson.number(j, 'saturation', base.saturation),
    dim: GlassJson.number(j, 'dim', base.dim),
    shadowRadius: GlassJson.number(j, 'shadowRadius', base.shadowRadius),
    shadowOpacity: GlassJson.number(j, 'shadowOpacity', base.shadowOpacity),
    tintStrength: GlassJson.number(j, 'tintStrength', base.tintStrength),
  );

  /// Gaussian sigma of the frost blur (logical px).
  ///
  /// Applied as `ImageFilter.blur` composed before the glass shader.
  /// Impeller blurs with a Gaussian of exactly this sigma, truncated at
  /// radius `round((σ − 0.5)·√3)` physical px and renormalised (measured in
  /// Task 15c). The truncation makes the effective blur 0.8–0.95× narrower
  /// than the requested sigma (see `docs/superpowers/notes/shader-probe.md`);
  /// fitting works with the requested value.
  final double blurSigma;

  /// Shapes whose half shorter side is below this get a proportionally
  /// smaller frost blur: σ = [blurSigma] × min(1, halfMin / blurSizeRef).
  /// 0 disables the scaling.
  ///
  /// SwiftUI frosts small glass much less than large glass (measured in Task
  /// 17b from the coded captures: regular σ grows roughly in proportion to
  /// the shape's size). A group runs one blur, so it uses the largest
  /// member's σ.
  final double blurSizeRef;

  /// Sigma of the wide frost tail added in the shader on top of the
  /// [blurSigma] core (logical px; 0 disables the tail).
  ///
  /// SwiftUI's frost is a sharp core plus a wide tail (Task 17c, measured
  /// with five code periods by `tool/fidelity/measure_frost.py`):
  /// `(1 − w)·G(core) + w·G(core ⊕ tail)`. The composed blur is the core;
  /// the shader samples the blurred texture 16 times on two rings (a 2-node
  /// Gauss–Laguerre rule for a 2-D Gaussian of this sigma) and mixes that in
  /// by the weight `w` of [frostWideMixEdge].
  final double frostWideSigma;

  /// Wide-tail weight where the lens samples at the outline; with
  /// [frostWideMixCentre] it gives `w = mix(edge, centre, sampleDepth /
  /// halfMin)`, minus the size term of [frostWideSizeRef], clamped to 0..1.
  /// `sampleDepth` is the depth of the point the lens samples, so the band
  /// (which mirrors the interior) gets the interior's weight.
  final double frostWideMixEdge;

  /// Wide-tail weight where the lens samples at the shape's centre line
  /// (sample depth = half the shorter side); see [frostWideMixEdge].
  final double frostWideMixCentre;

  /// Shapes whose half shorter side is below this lose wide-tail weight:
  /// `w −= `[frostWideSizeDrop]` × (1 − halfMin / frostWideSizeRef)`. 0
  /// disables the size term.
  final double frostWideSizeRef;

  /// Wide-tail weight lost per unit of `1 − halfMin / `[frostWideSizeRef].
  final double frostWideSizeDrop;

  /// Depth inside the outline where the edge lens ends (displacement 0).
  ///
  /// Lens v3 (measured from SwiftUI, Task 15c): at depth `d` the backdrop is
  /// sampled `lensStrength × lensBand × s × v(d)` along the outward normal,
  /// with `v(d) = (exp(-d / (lensDecay·s)) - exp(-lensBand / lensDecay)) /
  /// (1 - exp(-lensBand / lensDecay))`, clamped at 0, and the size factor
  /// `s` = min(1, half the shape's shorter side / [lensSizeRef]).
  final double lensBand;

  /// Edge displacement as a multiple of [lensBand]; negative samples inward
  /// (SwiftUI: about -2.6, so the outer pixels show content from ~47 pt
  /// inside, mirrored and compressed).
  final double lensStrength;

  /// Exponential falloff length of the lens displacement.
  final double lensDecay;

  /// Shapes whose half shorter side is below this get a uniformly scaled-down
  /// lens (band, decay and displacement × that ratio); 0 disables it.
  final double lensSizeRef;

  /// Red/blue split as a fraction of the lens displacement, weighted by the
  /// lens profile (so it sits on the outer pixels). SwiftUI shows none.
  /// Negative splits red from green and blue together (iOS's tab lens),
  /// so a blue tint fringes in shades of blue rather than green.
  final double dispersion;

  /// Grey tone curve applied to the frosted backdrop: piecewise linear
  /// through these output knots at inputs `i / 8`, after the saturation and
  /// before the fill wash (Task 17d, seeded from flat-grey captures and
  /// fitted). [identityToneKnots] disables it.
  final List<double> toneKnots;

  /// Grey tone LUT for small shapes: Task g13: measured on the reference
  /// simulator — SwiftUI switches small shapes (half shorter side <= ~32 pt)
  /// to a steeper tone response; this LUT is applied after the fill wash and
  /// dim, weighted from 1 at [smallSizeLo] to 0 at [smallSizeHi].
  /// [identityToneKnots] disables it.
  final List<double> smallToneKnots;

  /// Half shorter side (logical px) at and below which [smallToneKnots] is
  /// applied at full weight (Task g13).
  final double smallSizeLo;

  /// Half shorter side (logical px) at and above which [smallToneKnots] is
  /// off; the weight is linear in between. The feature is off when this is
  /// <= 0 (Task g13).
  final double smallSizeHi;

  /// Material of small shapes, over the same size window as
  /// [smallToneKnots]; null keeps this variant's own tone and fill.
  final GlassSmallMaterial? smallMaterial;

  /// Largest stretch of the post-lens blur taps through the lens's Jacobian
  /// (fidelity group 4: SwiftUI's clear-glass blur stays ~1.1-1.4 pt into the
  /// outer 4 pt of the band). 4 is the original clamp.
  final double postJacobianMax;

  /// Strength of the ambient colour (item 8): the glass adds this times the
  /// chroma (colour minus its luma) of the blurred backdrop's average over
  /// the shape, as SwiftUI's large regular glass carries the backdrop's
  /// average hue. Off in the small-shape class; 0 = off.
  final double ambientMix;

  /// How far (pt) the ambient colour's average reaches beyond the shape's
  /// rect on each side (item 8).
  final double ambientReach;

  /// How far (pt) the shadow ([shadowRadius]) is moved down; 0 centres it
  /// on the shape.
  final double shadowOffsetY;

  /// A sideways colour split along the outline, as a share of the lens's
  /// displacement: red and blue taps move in opposite directions along the
  /// rim, so a band's fringe is warm at one end and cool at the other (iOS
  /// 26.4's tab lens). 0 splits only along the normal ([dispersion]).
  final double dispersionTangent;

  /// How far (0-1) the lens bends along the normals of the ellipse
  /// inscribed in the shape instead of the outline's: along a capsule's
  /// flat sides the bend turns gradually towards the round ends (iOS 26.4's
  /// tab lens: its bands thin smoothly towards the ends). 0 = the outline.
  final double lensEllipse;

  /// When > 0, the glass refracts only the backdrop between its top and
  /// bottom inset by this much (logical px); what it would bend in from
  /// beyond reads black. iOS 26.4's tab lens overhangs the bar by this
  /// much and bends in only the bar, so its bands above and below stay
  /// dark over any page. 0 = the whole backdrop.
  final double backdropInset;

  /// How much the whole glass lightens with the average luma of the
  /// backdrop under it beyond 0.2 (less where the backdrop behind a pixel
  /// is already light). iOS 26.4's tab bar does: over bright content its
  /// dark glass lightens as a whole. 0 = off.
  final double ambientLift;

  /// How far (logical px) beyond the band [backdropInset] leaves the glass
  /// still refracts: iOS 26.4's tab lens shows the bar's edge, its shadow
  /// and the page right by it (their fringes are its rainbow in light
  /// mode), never the page further out.
  final double backdropReach;

  /// How much of the colour split across the rim is dropped where the
  /// glass reaches past [backdropInset]'s band: 1 keeps only the split
  /// along the rim there. iOS 26.4's dark tab lens shows its overhang
  /// near black (the split tinted it blue with the bar); its light lens
  /// keeps the rainbow (0).
  final double bandSplitDrop;

  /// How far the tone LUT is keyed on luma instead of applied per channel
  /// (item 8 round 3): at 1 the LUT moves the frosted backdrop's luma and
  /// its chroma rides along unchanged; 0 = per channel, as before.
  final double toneLumaMix;

  /// Brightness of the touch glow at full press (Task 17d; 0.25 is the
  /// pre-17d behaviour, left for the motion fit).
  final double glowStrength;

  /// White added over the whole of a pressed shape, with the touch glow
  /// ([glowStrength]) on top: SwiftUI's pressed `.interactive()` glass
  /// lights all of itself, not only under the finger. Follows
  /// `GlassPressGeometry.light` (on at the touch, off a moment after the
  /// release). 0 disables it.
  final double pressLift;

  /// Share of the frost blur's variance applied after the lens instead of
  /// before it (0..0.9; Task 17d, clear glass). The composed blur becomes
  /// σ·√(1 − share) and the shader adds σ·√share in screen space, mapped
  /// through the lens, so the refracted band is blurred like SwiftUI's.
  final double postBlurShare;

  /// Share of the page behind the glass that shows through it untouched,
  /// in place of that share of the glass (0..1): iOS 27's tab bar keeps a
  /// faint sharp copy of the page over its frost. 0 disables it.
  final double pageShare;

  /// Share of the sharp page laid over the glass only where it is darker
  /// (< 0) or lighter (> 0) than the glass, colour channel by colour
  /// channel (−1..1): iOS 27's tab bar does the first in dark mode and the
  /// second in light. 0 disables it.
  final double pageBlend;

  /// How much stronger than the page's own the colours of [pageBlend]'s
  /// page are (1 = the same).
  final double pageBlendSaturation;

  /// Frost of the page that [pageBlend] and [pageMix] lay over the glass, in
  /// points.
  final double pageBlendSigma;

  /// Half the shorter side, in points, up to which [pageBlend] is whole.
  final double pageBlendSizeLo;

  /// Half the shorter side, in points, from which [pageBlend] is gone
  /// (0 = every size has it): iOS 27 lays the page over small glass only.
  final double pageBlendSizeHi;

  /// Share of a second, nearly sharp ([pageBlendSigma]) copy of the glass laid
  /// over it (0..1): iOS 27's clear glass is two such layers. 0 disables it.
  final double pageMix;

  /// iOS 27's lens, which replaces the exponential one ([lensStrength] and so
  /// on) once [quadLensBand] or [quadLensBandPerHalf] is set: the page moves
  /// `amount · (1 − depth / band)²` points along the normal, where amount and
  /// band both grow with half the shorter side. This is the amount at size 0.
  final double quadLensAmount;

  /// What [quadLensAmount] gains per point of half the shorter side.
  final double quadLensAmountPerHalf;

  /// The most [quadLensAmount] reaches, in points (0 = no limit).
  final double quadLensAmountMax;

  /// Depth in points at which the quadratic lens ends, at size 0.
  final double quadLensBand;

  /// What [quadLensBand] gains per point of half the shorter side.
  final double quadLensBandPerHalf;

  /// Share of the quadratic lens the frosted glass itself bends by. The page
  /// laid over it ([pageBlend], [pageMix]) always bends by all of it.
  final double quadLensShare;

  /// Above 0 that lens follows a quarter circle, `1 − √(1 − t²)` with
  /// `t = 1 − depth / band`, in place of `t²`: iOS 27's clear glass, which
  /// bends hardest right at the edge.
  final double quadLensRound;

  /// Darkness of the two-pixel line iOS 27 draws right outside the shape
  /// (0..1), where its edge is level.
  final double outline;

  /// What [outline] gains where the edge is upright.
  final double outlineSide;

  /// How much a tint deepens where the glass under it is dark, as iOS 27's
  /// light glass does: the share of its colour lost over black glass (0 = the
  /// tint is one flat colour).
  final double tintDeepen;

  /// How far a tint moves toward white where the glass under it is light, as
  /// iOS 27's dark glass does (0 = the tint is one flat colour).
  final double tintLighten;

  /// How strongly the line right outside a tinted shape takes a dark shade of
  /// the tint, as iOS 27's light glass does, × the tint's own opacity (0 = the
  /// line stays black).
  final double tintOutline;

  /// Splits the lens's picture into colour bands this far apart (logical px)
  /// along the outline, as iOS 27's held tab lens does: warm on one side and
  /// cool on the other, the same at every depth (0 = off). Unlike
  /// [dispersion], it does not grow with the bend.
  final double lensSpectrum;

  /// Whether the quadratic lens is on.
  bool get hasQuadLens => quadLensBand != 0 || quadLensBandPerHalf != 0;

  /// Lens normals follow a rounder outline: each corner radius × this,
  /// capped at half the shorter side (Task 17d, measured: 1.5–1.6 on
  /// SwiftUI rects). 1 uses the outline itself; capsules and circles are
  /// unaffected.
  final double normalRadiusScale;

  /// Extra inward lens offset at the outline (logical px), falling off as
  /// `exp(−depth / lensEdgeDecay)` (Task 17d, measured: SwiftUI's lens is
  /// steeper in the outer 1–2 pt). 0 disables it.
  final double lensEdge;

  /// Falloff length of [lensEdge] (logical px).
  final double lensEdgeDecay;

  /// Isotropic rim: the outer pixels mix toward white by this alpha,
  /// ramping to 0 at [rimMixWidth] and cut at [rimMixCut] (Task 17d,
  /// measured on clear glass). 0 disables it.
  final double rimMix;

  /// Depth (logical px) where the [rimMix] ramp reaches 0.
  final double rimMixWidth;

  /// Depth (logical px) where [rimMix] is cut off (a 1 px smoothstep).
  final double rimMixCut;

  /// [rimMix] is scaled by `floor + (1 − floor)·min(1, luma / 0.5)` of the
  /// glass under it; 1 disables the scaling (dark mode measured 0.05).
  final double rimMixLumaFloor;

  /// Small-shape shadow lift (Task 17d / 8b, fitted on dark regular glass):
  /// after the tone LUT each channel gains `toneLift × size × max(0, 1 −
  /// c / toneLiftKnee)²`, with `size = max(0, 1 − halfMin /
  /// toneLiftSizeRef)`. SwiftUI lifts the dark end behind small dark glass
  /// (a capsule over a dark photo reads grey, not black). 0 disables it.
  final double toneLift;

  /// Anisotropic frost (Task 17d, fitted from SwiftUI's directional detail
  /// on dark regular capsules: a wide shape keeps more detail along its long
  /// axis): sigmaX = σ·(h/w)^power, sigmaY = σ·(w/h)^power. 0 = isotropic.
  final double blurAspectPower;

  /// Input level where [toneLift] fades to 0.
  final double toneLiftKnee;

  /// Half shorter side (logical px) at and above which [toneLift] is 0;
  /// 0 disables the lift.
  final double toneLiftSizeRef;

  /// Width of the specular rim.
  final double rimWidth;

  /// Brightness added at the rim.
  final double rimIntensity;

  /// Rim strength on the side facing away from the light, relative to the
  /// lit side (0.35 = the pre-17d literal, shipped unfitted). Task 9
  /// measured a fixed light with a directional mismatch — the device rim is
  /// brightest around 135°, where the model's 315° light is weakest — so
  /// this key exists for a bounded refit; it is not itself the measured
  /// far/near ratio.
  final double rimBack;

  /// How far the glass fades out on each side of its outer edge, physical
  /// px. 0.5 leaves a straight edge on whole pixels sharp.
  final double edgeSoftness;

  /// Above 0, a horizontal capsule's flat sides run into its round ends as
  /// iOS 27's do: gradually, slightly inside a plain capsule's outline (see
  /// `CapsuleEase`). 0 keeps half-circle ends.
  final double capsuleEase;

  /// How much the lens (main and edge terms) is limited to where the
  /// outline faces up or down: 0 bends all round (the default); 1 leaves
  /// the sideways-facing outline unbent, so a horizontal capsule's round
  /// ends stay clear (iOS 26's tab lens, fitted to Kept).
  final double lensVertical;

  /// How far the isotropic rim ([rimMix]) turns from white towards
  /// [rimHue] (0 = white, the default; iOS 26's tab lens has a teal rim).
  /// Negative splits the rim's colour by side instead, by this much:
  /// with [rimHue] 180, cooler where the outline faces left and warmer
  /// where it faces right (iOS 26's dark tab lens); with 0, the reverse
  /// (its light lens).
  final double rimTint;

  /// Hue of [rimTint], in degrees.
  final double rimHue;

  /// Colour the content behind the glass is washed toward (opaque; JSON
  /// `"#RRGGBB"` or an int ARGB).
  final Color fillColor;

  /// How far the content is mixed toward [fillColor] (0 = untouched).
  final double fillOpacity;

  /// Shapes whose half shorter side is below this get a weaker fill:
  /// [fillOpacity] × (1 − [fillSizeDrop] × (1 − min(1, halfMin /
  /// fillSizeRef))). 0 disables it.
  ///
  /// SwiftUI washes small regular glass less than large glass (Task 17b,
  /// measured from the coded captures: the contrast kept behind a 20 pt
  /// half-size shape is about 0.30 against 0.25 behind a 150 pt one, and
  /// dark capsules come out visibly lighter than dark rectangles).
  final double fillSizeRef;

  /// Fraction of [fillOpacity] lost on a vanishingly small shape (see
  /// [fillSizeRef]).
  final double fillSizeDrop;

  /// Saturation of the content behind the glass (1 = unchanged, 0 = grey).
  final double saturation;

  /// Darkening applied after the fill (used by `clear`).
  final double dim;

  /// Shadow falloff radius outside the shape.
  final double shadowRadius;

  /// Shadow strength at the shape edge.
  final double shadowOpacity;

  /// How strongly `.tint()` colours the glass.
  final double tintStrength;

  /// JSON form; [fillColor] is written as `"#RRGGBB"`.
  Map<String, Object> toJson() => {
    'blurSigma': blurSigma,
    'blurSizeRef': blurSizeRef,
    'frostWideSigma': frostWideSigma,
    'frostWideMixEdge': frostWideMixEdge,
    'frostWideMixCentre': frostWideMixCentre,
    'frostWideSizeRef': frostWideSizeRef,
    'frostWideSizeDrop': frostWideSizeDrop,
    'toneKnots': toneKnots,
    'smallToneKnots': smallToneKnots,
    'smallSizeLo': smallSizeLo,
    'smallSizeHi': smallSizeHi,
    'smallMaterial': ?smallMaterial?.toJson(),
    'postJacobianMax': postJacobianMax,
    'ambientMix': ambientMix,
    'ambientReach': ambientReach,
    'shadowOffsetY': shadowOffsetY,
    'dispersionTangent': dispersionTangent,
    'lensEllipse': lensEllipse,
    'backdropInset': backdropInset,
    'ambientLift': ambientLift,
    'backdropReach': backdropReach,
    'bandSplitDrop': bandSplitDrop,
    'toneLumaMix': toneLumaMix,
    'glowStrength': glowStrength,
    'pressLift': pressLift,
    'postBlurShare': postBlurShare,
    'pageShare': pageShare,
    'pageBlend': pageBlend,
    'pageBlendSaturation': pageBlendSaturation,
    'pageBlendSigma': pageBlendSigma,
    'pageBlendSizeLo': pageBlendSizeLo,
    'pageBlendSizeHi': pageBlendSizeHi,
    'pageMix': pageMix,
    'quadLensAmount': quadLensAmount,
    'quadLensAmountPerHalf': quadLensAmountPerHalf,
    'quadLensAmountMax': quadLensAmountMax,
    'quadLensBand': quadLensBand,
    'quadLensBandPerHalf': quadLensBandPerHalf,
    'quadLensShare': quadLensShare,
    'quadLensRound': quadLensRound,
    'outline': outline,
    'outlineSide': outlineSide,
    'tintDeepen': tintDeepen,
    'tintLighten': tintLighten,
    'tintOutline': tintOutline,
    'lensSpectrum': lensSpectrum,
    'normalRadiusScale': normalRadiusScale,
    'lensEdge': lensEdge,
    'lensEdgeDecay': lensEdgeDecay,
    'rimMix': rimMix,
    'rimMixWidth': rimMixWidth,
    'rimMixCut': rimMixCut,
    'rimMixLumaFloor': rimMixLumaFloor,
    'toneLift': toneLift,
    'blurAspectPower': blurAspectPower,
    'rimBack': rimBack,
    'edgeSoftness': edgeSoftness,
    'capsuleEase': capsuleEase,
    'lensVertical': lensVertical,
    'rimTint': rimTint,
    'rimHue': rimHue,
    'toneLiftKnee': toneLiftKnee,
    'toneLiftSizeRef': toneLiftSizeRef,
    'lensBand': lensBand,
    'lensStrength': lensStrength,
    'lensDecay': lensDecay,
    'lensSizeRef': lensSizeRef,
    'dispersion': dispersion,
    'rimWidth': rimWidth,
    'rimIntensity': rimIntensity,
    'fillColor': GlassJson.hex(fillColor),
    'fillOpacity': fillOpacity,
    'fillSizeRef': fillSizeRef,
    'fillSizeDrop': fillSizeDrop,
    'saturation': saturation,
    'dim': dim,
    'shadowRadius': shadowRadius,
    'shadowOpacity': shadowOpacity,
    'tintStrength': tintStrength,
  };

  /// Hashes by instance: shared layers key their passes on these constants
  /// at every paint, and they never change once made.
  static final _hashes = Expando<int>();

  @override
  bool operator ==(Object other) =>
      identical(other, this) ||
      other is GlassVariantConstants &&
          other.hashCode == hashCode &&
          other.smallMaterial == smallMaterial &&
          GlassJson.equals(
            other.toJson()..remove('smallMaterial'),
            toJson()..remove('smallMaterial'),
          );

  @override
  int get hashCode => _hashes[this] ??= Object.hash(
    smallMaterial,
    Object.hashAll(
      (toJson()..remove('smallMaterial')).values.map(
        (v) => v is List ? Object.hashAll(v) : v,
      ),
    ),
  );
}
