#version 460 core
#include <flutter/runtime_effect.glsl>
precision highp float;

// Float layout must match lib/src/shader/glass_frame_uniforms.dart.
uniform vec2 uSize;        // engine: texture size
uniform vec4 uGlobal;      // count, dpr, lightAngle, opaque
uniform vec4 uGlobal2;     // default smoothing px (per shape: uExtra.y), cornerExponent, highContrast, cornerZone
uniform vec4 uOpaque;      // rgb
uniform vec4 uTouch;       // x, y, glow, glowRadius px
uniform vec4 uRects[24];   // x, y, w, h px
uniform vec4 uInfo[24];    // radius px, variant(0 regular, 1 clear), cornerExponent (0 = global), fill scale
uniform vec4 uTints[24];   // rgb, strength
uniform vec4 uVar[36];     // per variant (regular A-L, then clear A-L, then
                           // regular M-O, then clear M-O, then regular P,
                           // then clear P):
                           //   A(lens decay px, band px, lens strength, disp) B(rimW, rimI, fillOpacity, dim)
                           //   C(shadowR, shadowO, tintS, lens size ref px) D(fillR, fillG, fillB, saturation)
                           //   E(frost wide sigma px, wide mix edge, wide mix centre, wide size ref px)
                           //   F(wide size drop, glow strength, post-lens blur share, normal radius scale)
                           //   G, H, I.x: tone LUT, 9 grey output knots at inputs i/8 (Task 17d)
                           //   I.yzw(lens edge px, lens edge decay px, tone lift)
                           //   J(rim mix, rim mix width px, rim mix cut px, rim mix luma floor)
                           //   K(tone lift knee, tone lift size ref px, post-lens sigma px, blur size ref px)
                           //   L(rim back strength, lens vertical-only weight, rim tint, rim hue turns)
                           //   M, N, O.x: small-shape tone LUT, 9 grey output
                           //   knots at inputs i/8 (Task g13); O.yz(smallSizeLo
                           //   px, smallSizeHi px); O.w post-lens Jacobian
                           //   clamp (fidelity group 4)
                           //   P(ambient mix, ambient reach px, luma-keyed tone mix, shadow y offset px) (item 8;
                           //   P.z item 8 round 3)
                           //   Q(sideways dispersion, ellipse normal mix, backdrop inset px, ambient lift), regular then clear
                           //   R(backdrop reach px, band split drop, press lift, small material on), regular then clear
// Shared glass layer (docs/superpowers/plans/2026-10-15-shared-glass-layer.md):
// one pass may draw several groups. Shapes of a group are contiguous; the
// smooth union and the attribute blend run within a group, groups combine
// with min. A pixel takes the clip and opacity of its nearest shape's group.
// One group with opacity 1 and an unbounded clip is the old single-group
// shader exactly.
uniform vec4 uExtra[24];   // group index, smoothing px, opacity, press light 0..1
uniform vec4 uClip[24];    // clip x0, y0, x1, y1 px
// Per-shape frost the input's blur lacks: one blur serves a whole pass (a
// group, or a stratum of the shared layer) at its members' smallest sigma;
// a shape that needs more adds the rest here (the Gaussians compose:
// sigma_shape^2 = sigma_input^2 + extra^2). w: how much of the untouched page
// shows through the finished glass.
uniform vec4 uBlur[24];    // extra sigma x px, extra sigma y px, taps, page share
// Material of small shapes, regular then clear (GlassSmallMaterial), on
// where R.w is set: 9 tone knots, saturation, luma-keyed tone mix, ambient
// lift, fill rgb, fill opacity.
uniform vec4 uSmall[8];
uniform vec4 uScreen;    // screen width, height px, edge softness px (regular, clear)
// Per variant, regular then clear: S = quadratic lens (amount px, amount per
// half shorter side, band px, band per half shorter side), T = (the glass's
// share of it, outline alpha, what it gains at upright edges, largest amount
// px; 0 = the exponential lens, below 0 = a quarter circle in place of the
// square).
uniform vec4 uQuad[4];
// How a tint follows the glass under it, regular (xy) then clear (zw): how
// much it deepens over dark glass, how far it lightens over light glass.
uniform vec4 uTintShade;
// How strongly the outline of a tinted shape takes a dark shade of the tint,
// x its opacity: regular, clear.
uniform vec2 uTintLine;
// Lens spectrum per variant, regular then clear: px between its colour bands.
uniform vec2 uSpectrum;
// uTexture is the backdrop already blurred by ImageFilter.blur (composed
// before this shader). FlutterFragCoord is screen-global; uSize is the
// blurred input's size, which may exceed the screen on the right/bottom, so
// sampling at px / uSize still returns the pixel under px. Past the screen
// it is black, so samples stop at uScreen's last pixel.
uniform sampler2D uTexture;

out vec4 fragColor;

// [p] with its y clamped into the backdrop band [band.x, band.y] (Q.z
// backdrop inset); unchanged when inset <= 0.
vec2 inBand(vec2 p, vec2 band, float inset) {
  if (inset > 0.0) p.y = clamp(p.y, band.x, band.y);
  return p;
}

vec4 tex(vec2 px) {
  vec2 uv = clamp(min(px, uScreen.xy - 0.5) / uSize, vec2(0.0), vec2(1.0));
  // Engines before Flutter 3.46 stored GLES render targets bottom-up;
  // impellerc defines the UNFLIPPED macro where that is no longer so
  // (flipping there mirrors the backdrop: grey glass on Android GLES).
#if defined(IMPELLER_TARGET_OPENGLES) && !defined(IMPELLER_OPENGLES_UNFLIPPED_DEPRECATED)
  uv.y = 1.0 - uv.y;
#endif
  return texture(uTexture, uv);
}

float sdSuperellipseBox(vec2 p, vec2 halfSize, float r, float n) {
  r = min(r, min(halfSize.x, halfSize.y));
  vec2 q = abs(p) - halfSize + r;
  vec2 m = max(q, 0.0);
  float corner = pow(pow(m.x, n) + pow(m.y, n), 1.0 / n);
  return corner + min(max(q.x, q.y), 0.0) - r;
}

// Index-free: the uniform arrays are indexed only inside the
// constant-bounded loops, whose induction variable SkSL accepts as a
// constant index expression (a function parameter is not one). `rs` scales
// the corner radius (lens normals; 1 = the outline).
//
// Continuous corners (Task A1, after liquid_glass_widgets' sdfSquircle):
// with a zone factor `zf` > 1 the corner curve starts zf x r from the corner
// (capped at half the shorter side), with the superellipse exponent that
// puts it through the circular arc's 45 degree point, so it becomes the
// circle (n = 2) when the zone clamps to r (pills). A per-shape exponent
// (info.z > 0: capsules, circles) keeps the plain arc.
float shapeOf(vec2 p, vec4 rc, vec4 info, float rs, float zf) {
  vec2 hs = rc.zw * 0.5;
  float hm = min(hs.x, hs.y);
  float r = min(info.x * rs, hm);
  float n = info.z == 0.0 ? uGlobal2.y : abs(info.z);
  if (info.z == 0.0 && zf > 1.0 && r > 0.0) {
    float zone = min(zf * r, hm);
    if (zone > r) {
      n = -1.0 / log2(clamp(1.0 - 0.29289322 * r / zone, 0.5, 0.9999));
      r = zone;
    } else {
      n = 2.0;
    }
  }
  vec2 o = p - (rc.xy + hs);
  float d = sdSuperellipseBox(o, hs, r, n);
  if (info.z < 0.0 && r > 0.0) {
    // iOS 27's capsule: see CapsuleEase, which draws the same outline.
    float s = clamp((abs(o.x) - hs.x) / r + 1.53, 0.0, 1.0);
    float room = clamp((hs.x - r) / (0.53 * r), 0.0, 1.0);
    d += 0.1025 * r * room * s * s * (1.0 - s);
  }
  return d;
}

// iOS 27's held lens, a capsule in [rc]: its outward normal (xy) and signed
// distance (z) at `p`, for its colours, which each see it from elsewhere.
vec3 pillAt(vec2 p, vec4 rc) {
  vec2 hs = rc.zw * 0.5;
  float r = max(min(hs.x, hs.y), 1.0);
  vec2 o = p - (rc.xy + hs);
  vec2 q = max(abs(o) - hs + r, 0.0);
  float l = length(q);
  vec2 n = l > 1e-3 ? q / l : vec2(0.0, 1.0);
  float s = clamp((abs(o.x) - hs.x) / r + 1.53, 0.0, 1.0);
  float room = clamp((hs.x - r) / (0.53 * r), 0.0, 1.0);
  return vec3(n * vec2(o.x < 0.0 ? -1.0 : 1.0, o.y < 0.0 ? -1.0 : 1.0),
      l - r + 0.1025 * r * room * s * s * (1.0 - s));
}

float smin(float a, float b, float k) {
  if (k <= 0.0) return min(a, b);
  float h = max(k - abs(a - b), 0.0) / k;
  return min(a, b) - h * h * k * 0.25;
}

// Lens field (Task 17d, measured: SwiftUI displaces along the normals of a
// rounder rect): the smooth union of the shapes with each corner radius x
// its variant's normal radius scale (capped at half the shorter side by
// sdSuperellipseBox), with circular corners (no continuous-corner zone:
// Task A1 measured the zone on the lens field as worse). Its gradient gives
// the lens normals.
float lensField(vec2 p) {
  float d = 1e6;
  float dg = 1e6;
  float g = -1.0;
  for (int i = 0; i < 24; i++) {
    if (i >= int(uGlobal.x)) break;
    vec4 info = uInfo[i];
    vec4 ex = uExtra[i];
    if (ex.x != g) {
      d = min(d, dg);
      dg = 1e6;
      g = ex.x;
    }
    float rs = mix(uVar[5].w, uVar[17].w, info.y);
    dg = smin(dg, shapeOf(p, uRects[i], info, rs, 1.0), ex.y);
  }
  return min(d, dg);
}

// Tone LUT (Task 17d, glass_model.tone_apply): 9 grey output knots at
// inputs i/8, hat-sum form (no dynamic array indexing, so it is SkSL-safe:
// the knots travel as two vec4s and a float). Identity knots reproduce c.
// Used by the main tone stage (G, H, I.x) and the small-shape tone curve
// (M, N, O.x; Task g13).
vec3 toneLut(vec3 c, vec4 a, vec4 b, float k8) {
  vec3 c8 = c * 8.0;
  return vec3(a.x)
      + (vec3(a.y) - vec3(a.x)) * clamp(c8, 0.0, 1.0)
      + (vec3(a.z) - vec3(a.y)) * clamp(c8 - 1.0, 0.0, 1.0)
      + (vec3(a.w) - vec3(a.z)) * clamp(c8 - 2.0, 0.0, 1.0)
      + (vec3(b.x) - vec3(a.w)) * clamp(c8 - 3.0, 0.0, 1.0)
      + (vec3(b.y) - vec3(b.x)) * clamp(c8 - 4.0, 0.0, 1.0)
      + (vec3(b.z) - vec3(b.y)) * clamp(c8 - 5.0, 0.0, 1.0)
      + (vec3(b.w) - vec3(b.z)) * clamp(c8 - 6.0, 0.0, 1.0)
      + (vec3(k8) - vec3(b.w)) * clamp(c8 - 7.0, 0.0, 1.0);
}

// [c] through the tone LUT, `keyed` of the way toward moving its luma only
// and carrying the chroma along unchanged.
vec3 toneKeyed(vec3 c, vec4 a, vec4 b, float k8, float keyed) {
  vec3 toned = toneLut(c, a, b, k8);
  if (keyed == 0.0) return toned;
  float y = dot(c, vec3(0.2126, 0.7152, 0.0722));
  return mix(toned, c + vec3(toneLut(vec3(y), a, b, k8).x - y), keyed);
}

// The largest smin weight h = max(k - |a - b|, 0) / k met while folding the
// lens field at p (glass_model.field_blend): 0 where no shape's union is
// smoothed, i.e. outside every merge neck (the fold starts at 1e6, so a
// single shape always has blend 0). Index-free like lensField.
// Only the shapes of group [grp] count.
float lensBlend(vec2 p, float grp) {
  float d = 1e6;
  float hmax = 0.0;
  for (int i = 0; i < 24; i++) {
    if (i >= int(uGlobal.x)) break;
    vec4 ex = uExtra[i];
    if (ex.x != grp) continue;
    vec4 info = uInfo[i];
    float rs = mix(uVar[5].w, uVar[17].w, info.y);
    float di = shapeOf(p, uRects[i], info, rs, 1.0);
    if (ex.y > 0.0) hmax = max(hmax, max(ex.y - abs(d - di), 0.0) / ex.y);
    d = smin(d, di, ex.y);
  }
  return hmax;
}

// Every path ends at the closing brace: a `return` in main() beside texture
// samplers can fail to compile on Windows (flutter/flutter#190809).
void main() {
  // Output is premultiplied colour composited srcOver onto the sharp
  // backdrop: transparent outside the shape except for the shadow.
  vec2 px = FlutterFragCoord().xy;
  int count = int(uGlobal.x);
  if (count == 0) {
    fragColor = vec4(0.0);
  } else {
    // Per-shape attributes blended by proximity (for merged regions).
    // Weights are shifted by the nearest distance (online softmax) so the
    // nearest shape always weighs 1: raw exp(-dist/k) underflows to 0 beyond
    // ~87 px and wsum = 0 turned every attribute into NaN (black output).
    // The nearest shape's group owns the pixel (its smoothing, clip and
    // opacity); the outline is the union of every group's smooth union.
    float d = 1e6;
    float dg = 1e6;
    float g = -1.0;
    float dOwn = 1e6;
    vec4 own = vec4(0.0, 0.0, 1.0, 0.0);
    vec4 ownClip = vec4(-1e9, -1e9, 1e9, 1e9);
    for (int i = 0; i < 24; i++) {
      if (i >= count) break;
      vec4 ex = uExtra[i];
      if (ex.x != g) {
        d = min(d, dg);
        dg = 1e6;
        g = ex.x;
      }
      float di = shapeOf(px, uRects[i], uInfo[i], 1.0, uGlobal2.w);
      dg = smin(dg, di, ex.y);
      if (di < dOwn) {
        dOwn = di;
        own = ex;
        ownClip = uClip[i];
      }
    }
    d = min(d, dg);
    float ownK = own.y;
    float keep = own.z
        * step(ownClip.x, px.x) * step(ownClip.y, px.y)
        * step(px.x, ownClip.z) * step(px.y, ownClip.w);
    if (keep <= 0.0) {
      fragColor = vec4(0.0);
    } else {
      float wsum = 0.0;
      float clearMix = 0.0;
      float halfMin = 0.0;  // half the shorter side, for the lens size factor
      float fillScale = 0.0;  // per-shape fillOpacity factor (fill size scaling)
      float light = 0.0;  // per-shape press light (SwiftUI's pressed lift)
      vec4 tint = vec4(0.0);
      vec4 rcB = vec4(0.0);  // attribute-blended rect, for the ambient colour
      vec4 xb = vec4(0.0);  // extra frost (uBlur)
      float wk = ownK * 0.5 + 1.0;
      float dmin = 1e6;
      for (int i = 0; i < 24; i++) {
        if (i >= count) break;
        if (uExtra[i].x != own.x) continue;
        vec4 info = uInfo[i];
        float di = shapeOf(px, uRects[i], info, 1.0, uGlobal2.w);
        float e = max(di, 0.0);
        if (e < dmin) {
          float s = exp(-(dmin - e) / wk);
          wsum *= s;
          clearMix *= s;
          halfMin *= s;
          fillScale *= s;
          light *= s;
          tint *= s;
          rcB *= s;
          xb *= s;
          dmin = e;
        }
        float w = exp(-(e - dmin) / wk);
        wsum += w;
        clearMix += w * info.y;
        halfMin += w * 0.5 * min(uRects[i].z, uRects[i].w);
        fillScale += w * info.w;
        light += w * uExtra[i].w;
        tint += w * uTints[i];
        rcB += w * uRects[i];
        xb += w * uBlur[i];
      }
      clearMix /= wsum;
      halfMin /= wsum;
      fillScale /= wsum;
      light /= wsum;
      tint /= wsum;
      rcB /= wsum;
      xb /= wsum;

      vec4 A = mix(uVar[0], uVar[12], clearMix);
      vec4 B = mix(uVar[1], uVar[13], clearMix);
      vec4 C = mix(uVar[2], uVar[14], clearMix);
      vec4 D = mix(uVar[3], uVar[15], clearMix);
      vec4 E = mix(uVar[4], uVar[16], clearMix);
      vec4 F = mix(uVar[5], uVar[17], clearMix);
      vec4 G = mix(uVar[6], uVar[18], clearMix);
      vec4 H = mix(uVar[7], uVar[19], clearMix);
      vec4 I = mix(uVar[8], uVar[20], clearMix);
      vec4 J = mix(uVar[9], uVar[21], clearMix);
      vec4 K = mix(uVar[10], uVar[22], clearMix);
      vec4 L4 = mix(uVar[11], uVar[23], clearMix);
      vec4 Q4 = mix(uVar[32], uVar[33], clearMix);
      vec4 R4 = mix(uVar[34], uVar[35], clearMix);
      vec4 M = mix(uVar[24], uVar[27], clearMix);
      vec4 N = mix(uVar[25], uVar[28], clearMix);
      vec4 O = mix(uVar[26], uVar[29], clearMix);
      vec4 P = mix(uVar[30], uVar[31], clearMix);
      vec4 S = mix(uQuad[0], uQuad[2], clearMix);
      vec4 T = mix(uQuad[1], uQuad[3], clearMix);
      float hc = uGlobal2.z;

      float soft = mix(uScreen.z, uScreen.w, clearMix);
      float inside = 1.0 - smoothstep(-soft, soft, d);

      // Shadow outside the shape; full strength at the edge (max(d, 0)). It is
      // black at alpha `sh` over the untouched backdrop, and is also kept under
      // the anti-aliased edge (|d| < soft) so no bright ring appears there.
      float sr = max(C.x * 0.5, 1.0);
      // Moved down by P.w px: the shape's distance one offset up.
      float dSh = d;
      if (P.w != 0.0) {
        dSh = 1e6;
        float dShG = 1e6;
        float gSh = -1.0;
        for (int i = 0; i < 24; i++) {
          if (i >= count) break;
          vec4 ex = uExtra[i];
          if (ex.x != gSh) {
            dSh = min(dSh, dShG);
            dShG = 1e6;
            gSh = ex.x;
          }
          dShG = smin(dShG, shapeOf(px - vec2(0.0, P.w), uRects[i], uInfo[i], 1.0, uGlobal2.w), ex.y);
        }
        dSh = min(dSh, dShG);
      }
      float dOut = max(dSh, 0.0);
      float sh = C.y * exp(-(dOut * dOut) / (2.0 * sr * sr));
      // iOS 27's outline: two device pixels at 3x right outside the shape,
      // darker where the edge is upright.
      float line = clamp(1.27 - 0.53 * d * 3.0 / uGlobal.y, 0.0, 1.0);
      if (T.y + T.z > 0.0) {
        if (line > 0.0 && inside < 1.0) {
          vec2 go = vec2(lensField(px + vec2(1.0, 0.0)) - lensField(px - vec2(1.0, 0.0)),
              lensField(px + vec2(0.0, 1.0)) - lensField(px - vec2(0.0, 1.0)));
          float ol = (T.y + T.z * go.x * go.x / max(dot(go, go), 1e-6)) * line;
          sh += ol * (1.0 - sh);
        }
      }
      // A tinted shape draws it in a dark shade of its tint, over the black.
      float tl = min(mix(uTintLine.x, uTintLine.y, clearMix) * tint.a, 1.0) * line;
      vec4 shadow = vec4(tint.rgb * (0.689 * tl), sh * (1.0 - tl) + tl) * (1.0 - inside);
      if (inside <= 0.0) {
        fragColor = shadow * keep;
      } else if (uGlobal.w > 0.5) {
        // Opaque (Reduce Transparency).
        vec3 solid = mix(uOpaque.rgb, tint.rgb, tint.a);
        fragColor = (vec4(solid * inside, inside) + shadow) * keep;
      } else {
        float fxp = lensField(px + vec2(1.0, 0.0));
        float fxm = lensField(px - vec2(1.0, 0.0));
        float fyp = lensField(px + vec2(0.0, 1.0));
        float fym = lensField(px - vec2(0.0, 1.0));
        vec2 grad = vec2(fxp - fxm, fyp - fym) + vec2(1e-6);
        float gradLen = length(grad);
        vec2 nrm = grad / gradLen;
        // Elliptical normals (Q.y, iOS 26's tab lens): the lens bends along the
        // normals of the ellipse inscribed in its rect, so along a capsule's
        // flat sides the bend turns gradually towards the round ends and a
        // vertical-only lens thins its bands smoothly towards them.
        // The outline's own normal: sideways dispersion runs along its tangent
        // (iOS's tab lens fringes only at its round ends).
        vec2 nrmO = nrm;
        if (Q4.y > 0.0) {
          vec2 hr = max(rcB.zw * 0.5, vec2(1.0));
          vec2 ne = (px - (rcB.xy + hr)) / (hr * hr);
          nrm = normalize(mix(nrm, ne / max(length(ne), 1e-6), Q4.y));
        }

        // Merge necks (fidelity group 2, measured on the g2-* scenes): where the
        // lens field's smooth union is active (smin weight > 0) the lens treats
        // the blob as one surface, after liquid_glass_widgets' blended geometry:
        // depth is the field over its gradient length (a true distance) and the
        // displacement is scaled by that length, so it fades to 0 at the neck's
        // saddle instead of flipping sides (the crease a unit normal draws).
        // Outside merge necks neck = 1 and the lens is unchanged.
        float neck = 1.0;
        if (count > 1 && ownK > 0.0 && lensBlend(px, own.x) > 0.0) neck = clamp(0.5 * gradLen, 0.05, 1.0);

        // Lens v3, measured from SwiftUI (Task 15c, tool/fidelity/measure_lens.py):
        // the displacement along the normal falls off exponentially with depth
        // (length `decay`) and is cut to 0 at `band`. At the edge it is
        // strength x band (about -47 pt: the outer pixels sample deep inside, so
        // the band shows a mirrored, compressed copy of the interior). Shapes with
        // a half shorter side below the size ref get a uniformly scaled-down lens.
        float depth = -d;
        float ldepth = depth / neck;
        float band = max(A.y, 1.0);
        float decay = max(A.x, 1e-3);
        float sc = C.w > 0.0 ? min(1.0, halfMin / C.w) : 1.0;
        float cut = exp(-band / decay);
        float ls = max(decay * sc, 1e-3);
        float ex = exp(-max(ldepth, 0.0) / ls);
        float v = max(ex - cut, 0.0) / max(1.0 - cut, 1e-6);
        float lensK = A.z * (1.0 - 0.5 * hc) * band * sc;
        float lensAmt = lensK * v;
        // d(lensAmt)/d(depth), for the post-lens blur's Jacobian.
        float dLens = v > 0.0 ? -lensK * ex / ls / max(1.0 - cut, 1e-6) : 0.0;
        // iOS 27's lens: amount x t^2 with t = 1 - depth / band, both growing
        // with size. Clear glass follows a quarter circle, 1 - sqrt(1 - t^2),
        // whose slope is capped where it turns upright at the edge.
        float qMax = mix(abs(uQuad[1].w), abs(uQuad[3].w), clearMix);
        if (qMax > 0.0) {
          float qRound = mix(step(uQuad[1].w, -0.5), step(uQuad[3].w, -0.5), clearMix);
          float qa = min(S.x + S.y * halfMin, qMax) * T.x * (1.0 - 0.5 * hc);
          float qb = max(S.z + S.w * halfMin, 1.0);
          float qt = clamp(1.0 - max(ldepth, 0.0) / qb, 0.0, 1.0);
          float qs = sqrt(max(1.0 - qt * qt, 0.0));
          v = mix(qt * qt, 1.0 - qs, qRound);
          lensAmt = -qa * v;
          dLens = qa * qt / qb * mix(2.0, 1.0 / max(qs, 0.05), qRound);
        }
        // Lens edge term (Task 17d, measured: SwiftUI's lens is steeper in the
        // outer 1-2 pt): an extra inward offset I.y x exp(-depth / I.z).
        float le = I.y * exp(-max(ldepth, 0.0) / max(I.z, 1e-3));
        lensAmt -= le;
        dLens += le / max(I.z, 1e-3);
        // d/ddepth of neck x f(depth / neck) is f'(depth / neck): dLens stays.
        lensAmt *= neck;
        // Vertical-only lens (iOS 26's tab lens): with L.y > 0 the lens bends
        // less where the outline faces sideways, so a capsule's round ends stay
        // clear (weight 1 - L.y x smoothstep(0, 0.7, |nrm.x|)).
        if (L4.y > 0.0) {
          float wv = 1.0 - L4.y * smoothstep(0.0, 0.7, abs(nrm.x));
          lensAmt *= wv;
          dLens *= wv;
        }
        // iOS 27's held tab lens (measured on SwiftUI's TabView): above and
        // below the bend dies out near the outline and turns inward in its
        // last 1.5 pt, so the bar shows there again; not at the sides. It is
        // weaker sideways, and the picture is squeezed 4% towards the middle.
        float sg = mix(uSpectrum.x, uSpectrum.y, clearMix);
        vec2 sp = px + nrm * lensAmt;
        if (sg > 0.0) {
          float side = le * (1.0 - abs(nrm.y));
          lensAmt += side;
          dLens -= side / max(I.z, 1e-3);
          sp = px + nrm * vec2(0.4, 1.0) * lensAmt;
          sp.x += (px.x - rcB.x - 0.5 * rcB.z) * 0.556 * sg / max(halfMin, 1.0);
        }
        // Backdrop inset (Q.z, iOS 26.4's tab lens): the lens refracts the
        // backdrop only between the shape's top and bottom inset by Q.z (the bar
        // under an overhanging lens) and R.x px beyond (the bar's edge, its
        // shadow and the page right by it); it never reaches the page further
        // out (text there showed, sharp and colour-split). Each tap is clamped
        // on its own, so the bar's edge still fringes.
        vec2 bandY = vec2(rcB.y + Q4.z - R4.x, rcB.y + rcB.w - Q4.z + R4.x);
        // How far the tap was pulled into the band: there R.y of the split
        // across the rim is dropped (iOS's dark tab lens shows its overhang
        // near black; the split tinted it blue with the bar).
        float outBand = sp.y;
        sp = inBand(sp, bandY, Q4.z);
        outBand = clamp(abs(outBand - sp.y) * 0.5, 0.0, 1.0);

        // Frost v2, measured from SwiftUI (Task 17c, tool/fidelity/measure_frost.py):
        // a sharp core plus a wide tail, (1 - w) G(core) + w G(core + wide). The
        // texture is already blurred by the core sigma; the tail is 16 taps of it
        // on two rings (6 + 10; the 2-node Gauss-Laguerre rule for a 2-D Gaussian
        // of sigma E.x), so the input is low-passed and the sparse kernel does not
        // alias. w follows the depth of the point the lens samples (the band shows
        // the interior mirrored, with the interior's frost) relative to the half
        // shorter side, minus a size term for small shapes. Cost: 16 extra taps,
        // only where w > 0 (glass_model.py places them identically).
        // Post-lens blur (Task 17d): SwiftUI applies part of the frost after
        // refraction. The composed blur is sigma x sqrt(1 - share); the rest,
        // per variant K.z = sigma x sqrt(share) (x the frost size scale when
        // K.w > 0), is a 3x3 Gauss-Hermite rule in screen space mapped through
        // the lens's Jacobian: 1 - dL/ddepth along the normal, 1 + L x curvature
        // along the tangent (curvature of the lens field's level set,
        // Laplacian / |gradient|). Skipped below 0.25 px. The centre tap is the
        // plain lens sample `base`, reused by dispersion.
        vec3 base = tex(sp).rgb;
        vec3 col = base;
        float sPost = K.z * (K.w > 0.0 ? min(1.0, halfMin / K.w) : 1.0);
        if (sPost >= 0.25) {
          // The lens field equals the outline's field when no variant rounds it
          // and the outline has no continuous-corner zone.
          float fc = (uVar[5].w == 1.0 && uVar[17].w == 1.0 && uGlobal2.w <= 1.0)
              ? d : lensField(px);
          float lap = fxp + fxm + fyp + fym - 4.0 * fc;
          float kappa = lap / max(0.5 * gradLen, 1e-3);
          // Fidelity group 4 (measure_lens.py blur decode): SwiftUI's clear-glass
          // blur stays ~1.1-1.4 pt into the outer 4 pt of the band, so the
          // post-lens taps stretch at most O.w (postJacobianMax; 4 = before).
          float jm = max(O.w, 1e-3);
          float ja = clamp(1.0 - dLens, -jm, jm) * sPost;
          float jb = clamp(1.0 + lensAmt * kappa, -jm, jm) * sPost;
          vec2 tng = vec2(-nrm.y, nrm.x);
          col = base * 0.44444445;
          for (int i = 0; i < 3; i++) {
            float on = float(i - 1) * 1.7320508;
            float wn = i == 1 ? 0.6666667 : 0.1666667;
            for (int j = 0; j < 3; j++) {
              if (i == 1 && j == 1) continue;
              float ot = float(j - 1) * 1.7320508;
              float wt = j == 1 ? 0.6666667 : 0.1666667;
              col += (wn * wt) * tex(sp + nrm * (ja * on) + tng * (jb * ot)).rgb;
            }
          }
        }
        // Extra frost (uBlur): equal-weight samples of a 2-D Gaussian (Rayleigh
        // radii, golden-angle turns) around the lens sample, added as a
        // difference so the post-lens blur and dispersion keep their own taps.
        // The input is already blurred, so the sparse taps do not alias much:
        // 16-32 taps are within about 1-3 of 255 of an exact blur on text and
        // photos (Dart picks the count from the ratio to the input's sigma).
        float xr2 = 0.0;
        if (xb.z >= 1.0 && max(xb.x, xb.y) >= 0.25) {
          int n = int(xb.z + 0.5);
          vec3 acc = vec3(0.0);
          vec2 dir = vec2(1.0, 0.0);
          // cos and sin of the golden angle.
          mat2 turn = mat2(-0.7373688, 0.6754903, -0.6754903, -0.7373688);
          for (int i = 0; i < 32; i++) {
            if (i >= n) break;
            float r = sqrt(-2.0 * log(1.0 - (float(i) + 0.5) / float(n)));
            acc += tex(sp + dir * xb.xy * r).rgb;
            dir = turn * dir;
          }
          col += acc / float(n) - base;
          xr2 = xb.x * xb.y;
        }
        float hmw = max(halfMin, 1.0);
        float wideW = E.y + (E.z - E.y) * (depth - lensAmt) / hmw;
        if (E.w > 0.0) wideW -= F.x * max(0.0, 1.0 - hmw / E.w);
        wideW = E.x > 0.0 ? clamp(wideW, 0.0, 1.0) : 0.0;
        if (wideW > 0.0) {
          // The tail is core + wide; the input carries only part of the core.
          float wsig = sqrt(E.x * E.x + xr2);
          vec3 ring1 = vec3(0.0);
          for (int i = 0; i < 6; i++) {
            float a = float(i) * 1.0471976;
            ring1 += tex(sp + (wsig * 1.0823922) * vec2(cos(a), sin(a))).rgb;
          }
          vec3 ring2 = vec3(0.0);
          for (int i = 0; i < 10; i++) {
            float a = 0.31415927 + float(i) * 0.62831853;
            ring2 += tex(sp + (wsig * 2.6131259) * vec2(cos(a), sin(a))).rgb;
          }
          vec3 wide = ring1 * (0.8535534 / 6.0) + ring2 * (0.1464466 / 10.0);
          col = mix(col, wide, wideW);
        }
        // The dispersed red/blue taps carry the core channel's full frost offset
        // (post-lens blur + wide mix), so dispersion 0 is an exact no-op and a
        // grey backdrop stays grey (the offset must be measured after the wide
        // mix, not before it).
        if (A.w != 0.0 || Q4.x != 0.0) {
          vec3 coreOff = col - base;
          // Along the normal, plus sideways along the rim (Q.x): red and blue
          // move apart along the outline, warm at one end of a band, cool at
          // the other.
          vec2 disp = nrm * lensAmt * abs(A.w) + vec2(-nrmO.y, nrmO.x) * lensAmt * Q4.x;
          disp.y *= 1.0 - outBand * R4.y;
          float dw = v;
          col.r = mix(col.r, tex(inBand(sp + disp, bandY, Q4.z)).r + coreOff.r, dw);
          // Negative dispersion (iOS's tab lens) moves green with blue, so a
          // blue tint fringes in shades of blue instead of green.
          vec3 sm = tex(inBand(sp - disp, bandY, Q4.z)).rgb + coreOff;
          col.b = mix(col.b, sm.b, dw);
          if (A.w < 0.0) col.g = mix(col.g, sm.g, dw);
        }
        // Its colours: seven copies side by side, equally far apart in the outer
        // third; red from one end, green from the middle, blue from the other,
        // swapping ends between the top and the bottom. Each sees the whole lens
        // that much further along, not just the picture, so round the corners the
        // colours part into arcs: the rainbow around the lens. Past the outline a
        // copy is not bent. Each is two taps over what the bend squeezes into this
        // pixel. They join up further in: the lens's middle is plain. The bend also
        // parts them across the outline, blue the least bent, most where it turns
        // inward; there they are also half as bright again.
        if (sg > 0.0) {
          float gap = -clamp(3.0 * nrm.y, -1.0, 1.0) * sg
              * (1.0 - smoothstep(0.33, 0.55, ldepth / max(halfMin, 1.0)));
          float here = ldepth + pillAt(px, rcB).z;
          vec3 acc = vec3(0.0);
          for (int i = 0; i < 7; i++) {
            float k = float(i) - 3.0;
            float n = abs(k);
            // A copy's share of its end's colour (red or blue) and of green.
            vec2 w = n > 2.5 ? vec2(0.37, 0.0)
                : n > 1.5 ? vec2(0.25, 0.08)
                : n > 0.5 ? vec2(0.12, 0.165) : vec2(0.26, 0.51);
            vec2 q = px + vec2(gap * k, 0.0);
            vec3 pill = pillAt(q, rcB);
            float dq = here - pill.z;
            float dc = max(dq, 0.0);
            float eq = exp(-dc / ls);
            float vq = max(eq - cut, 0.0) / max(1.0 - cut, 1e-6);
            float lq = I.y * exp(-dc / max(I.z, 1e-3)) * abs(pill.y);
            float bend = (lensK * vq - lq) * clamp(dq / (0.33 * uGlobal.y) + 0.5, 0.0, 1.0);
            float slope = lq / max(I.z, 1e-3)
                - (vq > 0.0 ? lensK * eq / ls / max(1.0 - cut, 1e-6) : 0.0);
            bend *= 1.0 - k * (bend < 0.0 ? 0.11 : 0.025);
            vec2 at = q + pill.xy * vec2(0.4, 1.0) * bend;
            at.x += (px.x - rcB.x - 0.5 * rcB.z) * 0.556 * sg / max(halfMin, 1.0);
            vec2 foot = pill.xy * 0.35 * abs(1.0 - slope);
            vec3 c = 0.5 * (tex(inBand(at - foot, bandY, Q4.z)).rgb
                + tex(inBand(at + foot, bandY, Q4.z)).rgb);
            c *= 1.0 + 0.5 * clamp(-bend / uGlobal.y, 0.0, 1.0);
            acc += c * vec3(k <= 0.0 ? w.x : 0.0, w.y, k >= 0.0 ? w.x : 0.0);
          }
          col = acc;
        }

        // Small-shape weight: 1 at a half shorter side of O.y (smallSizeLo), 0
        // at O.z (smallSizeHi); off when smallSizeHi <= 0.
        float sw = O.z > 0.0
            ? clamp((O.z - halfMin) / max(O.z - O.y, 1e-3), 0.0, 1.0) : 0.0;
        // Average luma of the backdrop under the glass, for the ambient lifts:
        // 5 x 5 taps of the blurred texture over the blended rect.
        float sm = sw * R4.w;
        float al = 0.0;
        if (Q4.w != 0.0 || sm > 0.0) {
          for (int i = 0; i < 5; i++) {
            for (int j = 0; j < 5; j++) {
              al += dot(tex(rcB.xy + rcB.zw * (vec2(float(i), float(j)) + 0.5) * 0.2).rgb,
                  vec3(0.2126, 0.7152, 0.0722));
            }
          }
          al = max(al * 0.04 - 0.2, 0.0);
        }
        vec3 smallCol = vec3(0.0);
        if (sm > 0.0) {
          vec4 S0 = mix(uSmall[0], uSmall[4], clearMix);
          vec4 S1 = mix(uSmall[1], uSmall[5], clearMix);
          vec4 S2 = mix(uSmall[2], uSmall[6], clearMix);
          vec4 S3 = mix(uSmall[3], uSmall[7], clearMix);
          smallCol = mix(vec3(dot(col, vec3(0.2126, 0.7152, 0.0722))), col, S2.y);
          smallCol = toneKeyed(smallCol, S0, S1, S2.x, S2.z);
          float pre = dot(smallCol, vec3(0.2126, 0.7152, 0.0722));
          smallCol = mix(smallCol, S3.rgb, S3.a * fillScale);
          smallCol += S2.w * al * (1.0 - 0.6 * pre);
        }

        float luma = dot(col, vec3(0.2126, 0.7152, 0.0722));
        col = mix(vec3(luma), col, D.w);

        // Tone LUT (Task 17d, glass_model.tone_apply): 9 grey knots at inputs
        // i/8, hat-sum form, on the frosted backdrop before the fill wash (where
        // SwiftUI's flat-grey response places it); identity knots reproduce col.
        // Luma-keyed tone (item 8 round 3, Gemini term 3): P.z of the way toward
        // moving luma through the LUT and carrying the chroma along unchanged.
        col = toneKeyed(col, G, H, I.x, P.z);

        // Small-shape shadow lift (Task 17d / 8b, fitted): SwiftUI lifts the dark
        // end behind small dark glass. + I.w x size x max(0, 1 - col / K.x)^2,
        // size = max(0, 1 - halfMin / K.y).
        float liftSz = K.y > 0.0 ? max(0.0, 1.0 - halfMin / max(K.y, 1e-3)) : 0.0;
        vec3 lk = max(vec3(1.0) - col / max(K.x, 1e-3), vec3(0.0));
        col += (I.w * liftSz) * lk * lk;

        // The frosted backdrop's luma before the fill wash, for the ambient lift.
        float preFill = dot(col, vec3(0.2126, 0.7152, 0.0722));
        col = mix(col, D.rgb, B.z * fillScale);
        col *= (1.0 - B.w);

        // Ambient lift (Q.w, fitted on iOS 26.4's tab bar over grey stripes,
        // text and photos): the whole glass lightens with the average luma of
        // the backdrop under it beyond 0.2, less where the backdrop behind a
        // pixel is already light: + Q.w x max(avg - 0.2, 0) x (1 - 0.6 x luma).
        col += Q4.w * al * (1.0 - 0.6 * preFill);
        col = mix(col, smallCol, sm);

        // Small-shape tone curve (Task g13, measured on the reference simulator):
        // SwiftUI switches small shapes (half shorter side <= ~32 pt) to a
        // steeper tone response. Applied after the fill wash and dim, weighted
        // from 1 at O.y (smallSizeLo) to 0 at O.z (smallSizeHi); off when
        // smallSizeHi <= 0.
        if (sw > 0.0) col = mix(col, toneLut(col, M, N, O.x), sw);

        // iOS 27's tint is not one flat colour (measured on 23 tints): light
        // glass deepens it where the glass is dark, dark glass lightens it
        // where the glass is light, and a grey takes on some of the glass.
        vec2 shade = mix(uTintShade.xy, uTintShade.zw, clearMix);
        if (tint.a > 0.0 && shade.x + shade.y > 0.0) {
          vec3 t = tint.rgb;
          float hi = max(t.r, max(t.g, t.b));
          float lo = min(t.r, min(t.g, t.b));
          float under = clamp(dot(col, vec3(0.2126, 0.7152, 0.0722)), 0.0, 1.0);
          float hue = smoothstep(0.0, 0.1, (hi - lo) / max(hi, 1e-4));
          // Reds to violets keep their strongest channel instead of scaling.
          float warm = 1.0 - smoothstep(0.37, 0.55, t.g / max(hi, 1e-4));
          vec3 rel = (2.0 * t - hi - lo) / max(hi - lo, 1e-4);
          vec3 deep = -t + 0.135 * (t - dot(t, vec3(0.2126, 0.7152, 0.0722)))
              + 0.342 * warm * hi * rel;
          vec3 moved = shade.x * (1.0 - under) * deep
              + shade.y * under * min(1.0, hi / 0.8) * (1.0 - t);
          float grey = shade.x > 0.0 ? min(1.0, 2.0 * hi) : 4.0 * hi * (1.0 - hi);
          moved = mix(0.31 * grey * (col - 0.5), moved, hue);
          col = clamp(mix(col, t + moved, tint.a), 0.0, 1.0);
        } else {
          col = mix(col, tint.rgb, tint.a);
        }

        // Ambient colour (item 8, fitted on the regular photo scenes: the
        // residual sat where our frosted backdrop is grey but SwiftUI's glass
        // carries the backdrop's average hue): + P.x x (avg - luma(avg)), avg =
        // 5 x 5 taps of the blurred texture over the blended rect inflated by
        // P.y px; off in the small-shape class (x (1 - sw)). After the tint
        // mix: tinted glass keeps the full ambient chroma. Skipped when 0.
        float am = P.x * (1.0 - sw);
        if (am != 0.0) {
          vec2 a0 = rcB.xy - vec2(P.y);
          vec2 asz = rcB.zw + vec2(2.0 * P.y);
          vec3 acc = vec3(0.0);
          for (int i = 0; i < 5; i++) {
            for (int j = 0; j < 5; j++) {
              acc += tex(a0 + asz * (vec2(float(i), float(j)) + 0.5) * 0.2).rgb;
            }
          }
          acc *= 0.04;
          col += am * (acc - vec3(dot(acc, vec3(0.2126, 0.7152, 0.0722))));
        }

        vec2 L = vec2(cos(uGlobal.z), sin(uGlobal.z));
        float rimW = max(B.x * (1.0 + hc), 0.5);
        float rim = 1.0 - smoothstep(0.0, rimW, depth);
        float spec = rim * (max(dot(nrm, L), 0.0) + L4.x * max(dot(nrm, -L), 0.0));
        col += B.y * (1.0 + hc) * spec;

        // Isotropic rim (Task 17d, measured on clear glass): a mix toward white,
        // alpha J.x ramping to 0 at depth J.y, cut at J.z; scaled by the glass
        // luminance down to J.w (dark mode).
        float ra = J.x * clamp(1.0 - depth / max(J.y, 1e-3), 0.0, 1.0)
            * (1.0 - smoothstep(J.z - 0.5, J.z + 0.5, depth));
        float rl = dot(col, vec3(0.2126, 0.7152, 0.0722));
        ra *= J.w + (1.0 - J.w) * clamp(rl / 0.5, 0.0, 1.0);
        // Rim tint (L.z strength, L.w hue in turns; iOS 26's tab lens has a
        // teal-cyan rim): the rim's white turns towards that hue.
        vec3 rimTarget = vec3(1.0);
        if (L4.z < 0.0) {
          // Negative: a colour split by side instead (iOS 26's tab lens), its
          // direction set by the hue: 0.5 (180 deg) cool where the rim faces left
          // and warm where it faces right (dark), 0 the reverse (light).
          float sx = L4.z * nrm.x * cos(6.2831853 * L4.w);
          rimTarget = vec3(1.0 + sx, 1.0, 1.0 - sx);
        } else if (L4.z > 0.0) {
          vec3 rgb = clamp(abs(fract(L4.w + vec3(0.0, 2.0 / 3.0, 1.0 / 3.0)) * 6.0
              - 3.0) - 1.0, 0.0, 1.0);
          rimTarget = mix(vec3(1.0), rgb, L4.z);
        }
        col += (rimTarget - col) * ra;

        // SwiftUI's pressed glass lights the whole shape (R.z) and, more, the
        // area under the finger (the Gaussian below); both follow the press
        // light, not the press spring.
        col += R4.z * light;
        if (uTouch.z > 0.0) {
          vec2 dt = px - uTouch.xy;
          float gr = max(uTouch.w, 1.0);
          col += F.y * uTouch.z * exp(-dot(dt, dt) / (2.0 * gr * gr));
        }

        fragColor = (vec4(clamp(col, 0.0, 1.0) * inside, inside) * (1.0 - xb.w) + shadow) * keep;
      }
    }
  }
}
