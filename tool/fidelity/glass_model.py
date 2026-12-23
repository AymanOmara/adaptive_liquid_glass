"""NumPy port of shaders/liquid_glass.frag (shader model v2, spec §15, with lens v3 from Task 15c).

`render(background, scene, constants, scale)` returns what the Flutter renderer
draws for a static fidelity scene: the background blurred by the composed
`ImageFilter.blur`, run through the glass shader, and composited
(premultiplied srcOver) onto the sharp background inside the backdrop clip.

All maths is in the encoded (gamma) sRGB values the engine works in, on the
physical-pixel grid, with FlutterFragCoord at pixel centres (x + 0.5).
"""
import functools
import json
import pathlib

import numpy as np
from scipy.ndimage import convolve1d, map_coordinates

# Impeller's blur kernel (measured in Task 15c by least squares on device
# captures): a Gaussian of the requested sigma, truncated at radius
# round((sigma - 0.5) * sqrt(3)) px and renormalised. The truncation is what
# made the effective blur look 0.81-0.95x narrower (the Task 17 blurScale
# table, now retired). `render(..., blur_scale=k)` still scales sigma for
# experiments; the default is 1.


def impeller_kernel(sigma_px):
    r = max(1, int(round((sigma_px - 0.5) * np.sqrt(3))))
    x = np.arange(-r, r + 1)
    k = np.exp(-0.5 * (x / sigma_px) ** 2)
    return k / k.sum()


_STANDARD_PATH = pathlib.Path(__file__).with_name("standard_constants.json")


@functools.lru_cache(maxsize=1)
def _standard():
    return json.loads(_STANDARD_PATH.read_text())


# Task 17d keys added after the 17c constants files; files without them
# render exactly as before (GlassVariantConstants' Dart defaults). The g13
# small-shape tone curve keys follow the same rule.
VARIANT_DEFAULTS = {
    "toneKnots": [i / 8 for i in range(9)],
    "smallToneKnots": [i / 8 for i in range(9)],
    "smallSizeLo": 0.0,
    "smallSizeHi": 0.0,
    "smallMaterial": None,
    "postJacobianMax": 4.0,
    "ambientMix": 0.0,
    "ambientReach": 0.0,
    "shadowOffsetY": 0.0,
    "dispersionTangent": 0.0,
    "lensEllipse": 0.0,
    "backdropInset": 0.0,
    "ambientLift": 0.0,
    "backdropReach": 0.0,
    "bandSplitDrop": 0.0,
    "glowStrength": 0.25,
    "pressLift": 0.0,
    "postBlurShare": 0.0,
    "normalRadiusScale": 1.0,
    "lensEdge": 0.0,
    "lensEdgeDecay": 0.6,
    "rimMix": 0.0,
    "rimMixWidth": 1.5,
    "rimMixCut": 1.0,
    "rimMixLumaFloor": 1.0,
    "toneLift": 0.0,
    "blurAspectPower": 0.0,
    "rimBack": 0.35,
    "toneLiftKnee": 0.5,
    "toneLiftSizeRef": 0.0,
    # Item 8 round 3 (Gemini terms, docs/superpowers/notes/
    # gemini-fidelity-answer.md), each off at its default.
    "linearLight": 0.0,      # 1: saturation, fill, dim, tint, ambient in linear light
    "vibrancyK": 0.0,        # compressive vibrancy: gain 1 / (1 + k |C|)
    "toneLumaMix": 0.0,      # tone LUT keyed on luma (0 = per channel); shader P.z
    "ambientGate": 0.0,      # ambient x mix(1, (1 - tint) x K_family x ratio^p, gate)
    "ambientGatePower": 0.0,  # p: merge ratio = union area / bbox area
    "mergeSizeMix": 0.0,     # merged groups: size terms from R_eff = sqrt(A_union / pi)
    "edgeSharpMix": 0.0,     # clear edge: mix toward the sharp backdrop, k_sharp
    "edgeSharpSigma": 1.3,   # pt, band weight exp(-(depth / sigma)^2)
}


# A set that changes one of these without a smallMaterial drops the base's, as
# GlassVariantConstants.fromJson does.
MATERIAL_KEYS = {"saturation", "toneKnots", "smallToneKnots", "toneLumaMix", "fillColor",
                 "fillOpacity", "ambientLift", "toneLift", "dim"}


def resolve_constants(constants):
    """`constants` with every missing key filled from standard_constants.json,
    with GlassConstants.fromJson's partial-override semantics (per variant set,
    per motion key, and top-level scalars)."""
    std = _standard()
    out = {}
    for k, v in std.items():
        given = constants.get(k)
        if isinstance(v, dict):
            out[k] = {**v, **(given or {})}
            if k in ("regular", "clear", "regularDark", "clearDark"):
                out[k] = {**VARIANT_DEFAULTS, **out[k]}
                if given and "smallMaterial" not in given and MATERIAL_KEYS & given.keys():
                    out[k]["smallMaterial"] = None
        else:
            out[k] = v if given is None else given
    # Model-only experiment keys (`_name`) pass through; Dart has no such keys.
    out.update({k: v for k, v in constants.items() if k.startswith("_")})
    return out


LIGHT_ANGLE = -3 * np.pi / 4  # LiquidGlassThemeData default (up-left)
LUMA = np.array([0.2126, 0.7152, 0.0722])


def variant_key(shape, brightness):
    base = "clear" if shape["variant"] == "clear" else "regular"
    return base + ("Dark" if brightness == "dark" else "")


def parse_hex(v):
    if isinstance(v, (int, np.integer)):
        v = int(v) & 0xFFFFFF
        return np.array([(v >> 16) & 255, (v >> 8) & 255, v & 255]) / 255.0
    h = v.lstrip("#")[-6:]
    return np.array([int(h[i:i + 2], 16) for i in (0, 2, 4)]) / 255.0


def parse_tint(v):
    """Scene tint "#RRGGBBAA" -> (rgb, alpha)."""
    if v is None:
        return None
    h = v.lstrip("#")
    rgba = [int(h[i:i + 2], 16) / 255.0 for i in (0, 2, 4, 6)]
    return np.array(rgba[:3]), rgba[3]


def shape_radius(s):
    if s["shape"] in ("capsule", "circle"):
        return min(s["w"], s["h"]) / 2
    return float(s["radius"])


# --- SDF ------------------------------------------------------------------


def sd_superellipse_box(px, py, hx, hy, r, n):
    r = min(r, hx, hy)
    qx = np.abs(px) - hx + r
    qy = np.abs(py) - hy + r
    mx = np.maximum(qx, 0.0)
    my = np.maximum(qy, 0.0)
    corner = (mx ** n + my ** n) ** (1.0 / n)
    return corner + np.minimum(np.maximum(qx, qy), 0.0) - r


# Continuous corners (A1, after liquid_glass_widgets' sdfSquircle and Apple's
# continuous corners): the corner curve starts `cornerZone` x r from the
# corner (capped at half the shorter side) and is a Lame curve whose exponent
# makes it pass through the circular arc's 45 degree point, so it turns into
# the circle (n = 2) when the zone clamps to r (pills). cornerZone <= 1 keeps
# the fixed cornerExponent with zone = r (the pre-A1 outline).
CORNER_45 = 1.0 - np.sqrt(0.5)  # 0.29289322: the arc's 45 degree inset / r


def corner_params(r, hx, hy, n, zone):
    """(zone radius, exponent) for sd_superellipse_box, as the shader's
    shapeOf computes them."""
    r = min(r, hx, hy)
    if zone <= 1.0 or r <= 0.0:
        return r, n
    z = min(zone * r, hx, hy)
    if z <= r:
        return r, 2.0
    return z, -1.0 / np.log2(np.clip(1.0 - CORNER_45 * r / z, 0.5, 0.9999))


def smin(a, b, k):
    if k <= 0:
        return np.minimum(a, b)
    h = np.maximum(k - np.abs(a - b), 0.0) / k
    return np.minimum(a, b) - h * h * k * 0.25


def shape_dists(shapes, x, y):
    out = []
    for s in shapes:
        rx, ry, rw, rh = s["rect"]
        hx, hy = rw * 0.5, rh * 0.5
        r, n = corner_params(s["radius"], hx, hy, s["n"], s.get("zone", 1.0))
        out.append(sd_superellipse_box(x - (rx + hx), y - (ry + hy), hx, hy, r, n))
    return out


def field(shapes, x, y, k):
    d = np.full(np.shape(x), 1e6)
    for di in shape_dists(shapes, x, y):
        d = smin(d, di, k)
    return d


def field_blend(shapes, x, y, k):
    """(field, blend): the smooth union and the largest smin weight
    h = max(k - |a - b|, 0) / k met while folding it (0 where no shape's
    union is smoothed, i.e. outside every merge neck)."""
    d = np.full(np.shape(x), 1e6)
    hmax = np.zeros(np.shape(x))
    for di in shape_dists(shapes, x, y):
        if k > 0:
            hmax = np.maximum(hmax, np.maximum(k - np.abs(d - di), 0.0) / k)
        d = smin(d, di, k)
    return d, hmax


# --- lens v3 (measured, Task 15c) ---------------------------------------------


def lens_v3(depth, half_min, amp, decay, band, size_ref):
    """Normal displacement (px, negative = samples inward) at `depth` px inside
    the outline, as decoded from SwiftUI (tool/fidelity/measure_lens.py):

        s  = min(1, half_min / size_ref)   (1 when size_ref <= 0)
        v  = max(exp(-depth / (decay s)) - exp(-band / decay), 0) / (1 - exp(-band / decay))
        dn = -amp * s * v

    i.e. an exponential falloff cut to zero at `band`, and a geometrically
    similar (uniformly scaled) profile on shapes whose half of the shorter
    side is below `size_ref`. All lengths in the same unit (px here)."""
    depth = np.maximum(np.asarray(depth, dtype=np.float64), 0.0)  # as the shader
    half_min = np.asarray(half_min, dtype=np.float64)
    if np.ndim(size_ref) == 0 and size_ref <= 0:
        s = np.ones_like(half_min)
    else:
        s = np.where(np.asarray(size_ref) > 0,
                     np.minimum(1.0, half_min / np.maximum(size_ref, 1e-6)), 1.0)
    ls = np.maximum(decay * s, 1e-3)
    e = np.exp(-np.maximum(band, 1e-3) / np.maximum(decay, 1e-3))
    v = np.maximum(np.exp(-depth / ls) - e, 0.0) / np.maximum(1.0 - e, 1e-6)
    return -amp * s * v


# --- blur -------------------------------------------------------------------


@functools.lru_cache(maxsize=64)
def _blurred_cached(bg_id, sigma_px, box, aspect=1.0):
    bg = _BG[bg_id]
    return _blur_box(bg, sigma_px, box, aspect)


_BG = {}


def _blur_box(bg, sigma_px, box, aspect=1.0):
    """Blurs `bg` (edge clamped) with impeller_kernel (sigma x aspect along x,
    sigma / aspect along y) and returns the window `box`."""
    x0, y0, x1, y1 = box
    h, w = bg.shape[:2]
    kx = impeller_kernel(sigma_px * aspect) if sigma_px > 0 else np.ones(1)
    ky = impeller_kernel(sigma_px / aspect) if sigma_px > 0 else np.ones(1)
    m = max(kx.size, ky.size) // 2 + 2
    ys = np.clip(np.arange(y0 - m, y1 + m), 0, h - 1)
    xs = np.clip(np.arange(x0 - m, x1 + m), 0, w - 1)
    win = bg[np.ix_(ys, xs)]
    if sigma_px > 0:
        win = convolve1d(convolve1d(win, ky, axis=0, mode="nearest"), kx, axis=1, mode="nearest")
    return win[m:m + (y1 - y0), m:m + (x1 - x0)]


def blurred_window(bg, sigma_px, box, aspect=1.0):
    key = id(bg)
    _BG[key] = bg
    return _blurred_cached(key, round(float(sigma_px), 4), tuple(int(v) for v in box),
                           round(float(aspect), 6))


# --- frost v2 (Task 17c) -------------------------------------------------------
#
# SwiftUI's frost is a sharp core plus a wide tail whose weight grows with the
# sampled point's depth (measure_frost.py): (1 - w) G(core) + w G(core (+) wide).
# The composed ImageFilter.blur is the core; the shader adds the wide part as
# 16 taps of the already blurred texture on two rings, the 2-node
# Gauss-Laguerre rule for a 2-D Gaussian of sigma `frostWideSigma`.

_SQ2 = np.sqrt(2.0)
FROST_RINGS = ((6, 0.0, np.sqrt(2 * (2 - _SQ2)), (2 + _SQ2) / 4),
               (10, np.pi / 10, np.sqrt(2 * (2 + _SQ2)), (2 - _SQ2) / 4))


def frost_taps(sigma_px):
    """(16, 3) array of tap (dx, dy, weight) for a wide Gaussian of
    `sigma_px`, exactly as the shader's two loops place them."""
    out = []
    for n, phase, radius, weight in FROST_RINGS:
        for i in range(n):
            a = phase + i * 2 * np.pi / n
            out.append((radius * sigma_px * np.cos(a), radius * sigma_px * np.sin(a), weight / n))
    return np.array(out)


# 3-point Gauss-Hermite rule for a unit Gaussian: nodes 0, +-sqrt(3).
POST_TAPS = ((-np.sqrt(3.0), 1.0 / 6.0), (0.0, 2.0 / 3.0), (np.sqrt(3.0), 1.0 / 6.0))


def frost_wide_mix(sample_depth, half_min, v):
    """Weight of the wide frost at a pixel whose lens sample lies
    `sample_depth` inside a shape of half shorter side `half_min` (same
    unit): mix(edge, centre, sample_depth / half_min) minus
    frostWideSizeDrop x (1 - half_min / frostWideSizeRef) below the size ref,
    clamped to [0, 1]."""
    e, c = float(v["frostWideMixEdge"]), float(v["frostWideMixCentre"])
    ref, drop = float(v["frostWideSizeRef"]), float(v["frostWideSizeDrop"])
    hm = np.maximum(half_min, 1.0)
    w = e + (c - e) * sample_depth / hm
    if ref > 0:
        w = w - drop * np.maximum(0.0, 1.0 - hm / ref)
    return np.clip(w, 0.0, 1.0)


def shape_area(s):
    """Area (pt^2) of a scene shape: its rect minus the rounded corners."""
    r = min(shape_radius(s), 0.5 * min(s["w"], s["h"]))
    return s["w"] * s["h"] - (4.0 - np.pi) * r * r


def merge_size_k(scene, constants):
    """(mergeSizeMix, R_eff pt, K_family) of a scene (item 8 round 3).
    For a merged group (spacing set, two or more shapes) R_eff =
    sqrt(sum of member areas / pi) and K = area / union bbox area;
    otherwise (0, 0, 1). The mix is the largest member's mergeSizeMix."""
    shapes = scene["shapes"]
    if not scene.get("spacing") or len(shapes) < 2:
        return 0.0, 0.0, 1.0
    area = sum(shape_area(s) for s in shapes)
    bw = max(s["x"] + s["w"] for s in shapes) - min(s["x"] for s in shapes)
    bh = max(s["y"] + s["h"] for s in shapes) - min(s["y"] for s in shapes)
    m = max(float(constants[variant_key(s, scene["brightness"])]["mergeSizeMix"])
            for s in shapes)
    return m, float(np.sqrt(area / np.pi)), float(min(1.0, area / (bw * bh)))


def size_half_min(shape, scene, constants):
    """Half the shorter side (pt) the size terms (frost sigma, fill, frost
    tail, tone curves) use: the shape's own, mixed toward the merged group's
    R_eff by mergeSizeMix (item 8 round 3; 0 = per shape, as shipped)."""
    hm = 0.5 * min(shape["w"], shape["h"])
    if scene is None:
        return hm
    m, r_eff, _ = merge_size_k(scene, constants)
    return hm + m * (r_eff - hm) if m else hm


def fill_size_factor(shape, v, half_min=None):
    """Per-shape fillOpacity factor as packGlassUniforms writes uInfo.w
    (Task 17b): 1 - fillSizeDrop * (1 - min(1, halfMin / fillSizeRef)), 1 when
    fillSizeRef <= 0. `shape` in logical px (scene units)."""
    ref = float(v["fillSizeRef"])
    if ref <= 0:
        return 1.0
    if half_min is None:
        half_min = 0.5 * min(shape["w"], shape["h"])
    return 1.0 - float(v["fillSizeDrop"]) * (1.0 - min(1.0, half_min / ref))


POST_SHARE_MAX = 0.9


def group_blur_sigma(scene, constants):
    """Frost sigma (pt) of the group's one composed blur, as the renderer
    picks it (Task 17b): per drawn shape `blurSigma * min(1, halfMin /
    blurSizeRef)` (halfMin = half the shorter side; blurSizeRef <= 0 means no
    scaling) times sqrt(1 - postBlurShare) (Task 17d: that share of the
    variance is applied by the shader after the lens), and the largest of
    those."""
    out = 0.0
    for s in scene["shapes"]:
        v = constants[variant_key(s, scene["brightness"])]
        ref = float(v["blurSizeRef"])
        k = min(1.0, size_half_min(s, scene, constants) / ref) if ref > 0 else 1.0
        share = min(max(float(v.get("postBlurShare", 0.0)), 0.0), POST_SHARE_MAX)
        out = max(out, float(v["blurSigma"]) * k * np.sqrt(1.0 - share))
    return out


def group_blur_aspect(scene, constants):
    """sigmaX / sigma of the group's blur: (h / w) ^ blurAspectPower of the
    member with the largest sigma (first on ties), as the renderer picks it
    (Task 17d)."""
    best, aspect = -1.0, 1.0
    for s in scene["shapes"]:
        v = constants[variant_key(s, scene["brightness"])]
        sig = group_blur_sigma({"shapes": [s], "brightness": scene["brightness"]}, constants)
        if sig > best:
            best = sig
            p = float(v.get("blurAspectPower", 0.0))
            aspect = (s["h"] / s["w"]) ** p if p != 0 else 1.0
    return aspect


# --- render -----------------------------------------------------------------

# The fit scores only compare.py's region (shape bounds + 12 pt), so it renders
# just that window; `render` pads by 3 x the shadow radius instead.
SCORE_PAD_PT = 12
# Blurred texture kept around the window for lens/dispersion taps, rounded up
# to this many px so the blur cache survives small lens changes.
TAP_BUCKET_PX = 64
AMBIENT_GRID = 5  # ambient colour taps per side (item 8)


def _sample(tex, x0, y0, sx, sy):
    """Bilinear, edge-clamped sample of window `tex` (origin x0, y0) at
    physical fragment coordinates (sx, sy)."""
    cy = sy - 0.5 - y0
    cx = sx - 0.5 - x0
    return np.stack([map_coordinates(tex[..., c], [cy, cx], order=1, mode="nearest")
                     for c in range(3)], -1)


def scene_shapes(scene, constants, scale):
    out = []
    for s in scene["shapes"]:
        circular = s["shape"] in ("capsule", "circle")
        out.append({
            "rect": (s["x"] * scale, s["y"] * scale, s["w"] * scale, s["h"] * scale),
            "radius": shape_radius(s) * scale,
            "n": 2.0 if circular else float(constants["cornerExponent"]),
            # A per-shape exponent (circular shapes) disables the zone.
            "zone": 1.0 if circular else float(constants.get("cornerZone", 1.0)),
            "circular": circular,
            "clear": 1.0 if s["variant"] == "clear" else 0.0,
            "tint": parse_tint(s.get("tint")),
        })
    return out


def _uvar(constants, brightness, scale):
    """Per-variant uniform blocks exactly as packGlassUniforms writes them."""
    res = []
    for base in ("regular", "clear"):
        v = constants[base + ("Dark" if brightness == "dark" else "")]
        knots = np.asarray(v["toneKnots"], np.float64)
        small = np.asarray(v["smallToneKnots"], np.float64)
        res.append({
            "A": np.array([v["lensDecay"] * scale, v["lensBand"] * scale,
                           v["lensStrength"], v["dispersion"]]),
            "B": np.array([v["rimWidth"] * scale, v["rimIntensity"],
                           v["fillOpacity"], v["dim"]]),
            "C": np.array([v["shadowRadius"] * scale, v["shadowOpacity"],
                           v["tintStrength"], v["lensSizeRef"] * scale]),
            "D": np.concatenate([parse_hex(v["fillColor"]), [v["saturation"]]]),
            "E": np.array([v["frostWideSigma"] * scale, v["frostWideMixEdge"],
                           v["frostWideMixCentre"], v["frostWideSizeRef"] * scale]),
            "F": np.array([v["frostWideSizeDrop"], v["glowStrength"],
                           min(max(v["postBlurShare"], 0.0), POST_SHARE_MAX),
                           v["normalRadiusScale"]]),
            # Tone LUT: grey, output values at inputs i/8 (Task 17d).
            "G": knots[0:4].copy(),
            "H": knots[4:8].copy(),
            "I": np.array([knots[8], v["lensEdge"] * scale,
                           v["lensEdgeDecay"] * scale, v["toneLift"]]),
            "J": np.array([v["rimMix"], v["rimMixWidth"] * scale,
                           v["rimMixCut"] * scale, v["rimMixLumaFloor"]]),
            "K": np.array([v["toneLiftKnee"], v["toneLiftSizeRef"] * scale,
                           v["blurSigma"] * np.sqrt(min(max(v["postBlurShare"], 0.0),
                                                        POST_SHARE_MAX)) * scale,
                           v["blurSizeRef"] * scale]),
            "L": np.array([v["rimBack"], 0.0, 0.0, 0.0]),
            # Small-shape tone LUT (Task g13): grey output values at inputs
            # i/8, plus the size window in px.
            "M": small[0:4].copy(),
            "N": small[4:8].copy(),
            "O": np.array([small[8], v["smallSizeLo"] * scale,
                           v["smallSizeHi"] * scale, v["postJacobianMax"]]),
            # Ambient colour (item 8): mix and reach px; P.z luma-keyed tone
            # mix (item 8 round 3, shipped in the shader).
            "P": np.array([v["ambientMix"], v["ambientReach"] * scale, v["toneLumaMix"], v.get("shadowOffsetY", 0.0) * scale]),
            # Item 8 round 3 (model experiments, off by default).
            "Q": np.array([v["linearLight"], v["vibrancyK"], 0.0, v["ambientGate"]]),
            "R": np.array([v["mergeSizeMix"], v["edgeSharpMix"], v["edgeSharpSigma"] * scale,
                           v["ambientGatePower"]]),
        })
    return res


def srgb_to_linear(c):
    c = np.clip(c, 0.0, None)
    return np.where(c <= 0.04045, c / 12.92, ((c + 0.055) / 1.055) ** 2.4)


def linear_to_srgb(c):
    c = np.clip(c, 0.0, None)
    return np.where(c <= 0.0031308, c * 12.92, 1.055 * c ** (1 / 2.4) - 0.055)


def tone_apply(col, k):
    """Piecewise-linear tone LUT with inputs at i/8 and per-pixel knot
    values `k` (9, N): the hat-sum form of the shader's `Tone()`.
    `col` is (3, N); returns (3, N)."""
    seg = (k[1:] - k[:-1])[:, None, :]                                    # (8,1,N)
    x = np.clip(col * 8.0 - np.arange(8).reshape(8, 1, 1), 0.0, 1.0)      # (8,3,N)
    return k[0] + (seg * x).sum(0)


def _work_box(scene, scale, W, H, pad):
    x0 = min(s["x"] for s in scene["shapes"]) - pad
    y0 = min(s["y"] for s in scene["shapes"]) - pad
    x1 = max(s["x"] + s["w"] for s in scene["shapes"]) + pad
    y1 = max(s["y"] + s["h"] for s in scene["shapes"]) + pad
    return (max(0, int(round(x0 * scale))), max(0, int(round(y0 * scale))),
            min(W, int(round(x1 * scale))), min(H, int(round(y1 * scale))))


@functools.lru_cache(maxsize=256)
def _geometry(scene_json, corner_exponent, merge_factor, scale, W, H, pad,
              nrs_regular=1.0, nrs_clear=1.0, corner_zone=1.0, lens_zone=None):
    """Everything that depends only on the shapes, cornerExponent,
    cornerZone, mergeFactor and the per-variant normalRadiusScale: field,
    lens normals, lens-field curvature, attribute weights. The lens field keeps
    circular corners like the shader (Task A1: a zone on it scored worse);
    `lens_zone` (experiments only, `_lensZone` in the constants) gives it a
    zone factor."""
    scene = json.loads(scene_json)
    shapes = scene_shapes(scene, {"cornerExponent": corner_exponent,
                                  "cornerZone": corner_zone}, scale)
    spacing = scene.get("spacing")
    k = (merge_factor * spacing * scale) if spacing else 0.0
    bx0, by0, bx1, by1 = _work_box(scene, scale, W, H, pad)
    ys, xs = np.mgrid[by0:by1, bx0:bx1]
    px = xs + 0.5
    py = ys + 0.5

    # Attribute blend (the shader's online softmax equals a plain softmax).
    dists = shape_dists(shapes, px, py)
    d = np.full(px.shape, 1e6)
    for di in dists:
        d = smin(d, di, k)
    wk = k * 0.5 + 1.0
    es = [np.maximum(di, 0.0) for di in dists]
    emin = np.minimum.reduce(es)
    ws = [np.exp(-(e - emin) / wk) for e in es]
    wsum = sum(ws)
    weights = [w / wsum for w in ws]

    # Half the shorter side, blended like the other attributes (lens size).
    half_min = sum(w * 0.5 * min(s["rect"][2], s["rect"][3]) for w, s in zip(weights, shapes))

    # Lens normals (Task 17d, measured: SwiftUI displaces along the normals
    # of a rounder rect): +-1 px central differences of the lens field, the
    # smooth union of each shape with its radius x normalRadiusScale (capped
    # at half the shorter side), with circular corners. Scale 1 with
    # cornerZone 1 is the outline's own field.
    lens = [{**s_, "radius": min(s_["radius"] * (nrs_clear if s_["clear"] else nrs_regular),
                                 0.5 * min(s_["rect"][2], s_["rect"][3])),
             "zone": 1.0 if lens_zone is None or s_["circular"] else float(lens_zone)}
            for s_ in shapes]
    fxp, fxm = field(lens, px + 1, py, k), field(lens, px - 1, py, k)
    fyp, fym = field(lens, px, py + 1, k), field(lens, px, py - 1, k)
    nx = fxp - fxm + 1e-6
    ny = fyp - fym + 1e-6
    nl = np.sqrt(nx * nx + ny * ny)
    # Curvature of the lens field's level set: Laplacian / |grad| (px^-1).
    fc, blend = field_blend(lens, px, py, k)
    lap = fxp + fxm + fyp + fym - 4.0 * fc
    kappa = lap / np.maximum(0.5 * nl, 1e-3)
    return {"box": (bx0, by0, bx1, by1), "px": px, "py": py, "d": d,
            "nx": nx / nl, "ny": ny / nl, "kappa": kappa, "weights": weights,
            "shapes": shapes, "half_min": half_min, "glen": 0.5 * nl, "blend": blend}


def _smoothstep(e0, e1, x):
    t = np.clip((x - e0) / (e1 - e0), 0.0, 1.0)
    return t * t * (3 - 2 * t)


def render_window(background, scene, constants, scale=3.0, blur_scale=None,
                  light_angle=LIGHT_ANGLE, pad_pt=SCORE_PAD_PT):
    """Renders the shapes' bounds inflated by `pad_pt`; returns
    (image, (x0, y0, x1, y1)) in screen px."""
    constants = resolve_constants(constants)
    bg = background
    H, W = bg.shape[:2]
    brightness = scene["brightness"]
    spacing = scene.get("spacing")
    merge_factor = float(constants["mergeFactor"])
    br_ = "Dark" if brightness == "dark" else ""
    # Background, ID and appearance do not affect geometry. Excluding them
    # lets the scene matrix share its large field arrays across backdrops.
    geometry_scene = {"shapes": scene["shapes"], "spacing": scene.get("spacing")}
    g = _geometry(json.dumps(geometry_scene, sort_keys=True), float(constants["cornerExponent"]),
                  merge_factor, float(scale), W, H, float(pad_pt),
                  float(constants["regular" + br_]["normalRadiusScale"]),
                  float(constants["clear" + br_]["normalRadiusScale"]),
                  float(constants["cornerZone"]), constants.get("_lensZone"))
    bx0, by0, bx1, by1 = g["box"]
    shapes, weights = g["shapes"], g["weights"]

    # Tint strength per shape uses that shape's variant set (as the packer).
    tint = 0.0
    clear_mix = 0.0
    fill_scale = 0.0  # uInfo.w: per-shape fill size factor, blended
    # Size terms' half shorter side (px), blended; = g["half_min"] unless
    # mergeSizeMix moves a merged group toward its R_eff (the lens keeps
    # the per-shape size, measured).
    hm_size = 0.0
    for w, s, src in zip(weights, shapes, scene["shapes"]):
        v = constants[variant_key(src, brightness)]
        hs = size_half_min(src, scene, constants)
        hm_size = hm_size + w * hs * scale
        fill_scale = fill_scale + w * fill_size_factor(src, v, hs)
        if s["tint"] is not None:
            rgb, a = s["tint"]
            tint = tint + w[..., None] * np.concatenate([rgb, [v["tintStrength"] * a]])
        clear_mix = clear_mix + w * s["clear"]
    if merge_size_k(scene, constants)[0] == 0:
        hm_size = g["half_min"]  # bit-exact with the shipped path
    tint = np.broadcast_to(tint, g["d"].shape + (4,)) if np.ndim(tint) else np.zeros(g["d"].shape + (4,))

    uv = _uvar(constants, brightness, scale)
    if np.all(clear_mix == 0) or np.all(clear_mix == 1):
        u = uv[1] if np.all(clear_mix == 1) else uv[0]
        A, B, C, D, E, F, G, H, I, J, K, L, M, N, O, P, Q, R = (u[n] for n in "ABCDEFGHIJKLMNOPQR")
    else:
        cm = np.asarray(clear_mix)[..., None]
        A, B, C, D, E, F, G, H, I, J, K, L, M, N, O, P, Q, R = (
            uv[0][n] * (1 - cm) + uv[1][n] * cm for n in "ABCDEFGHIJKLMNOPQR")
    A, B, C, D, E, F, I, J, K, L, M, N, O, P, Q, R = (
        np.broadcast_to(x, g["d"].shape + (4,))
        for x in (A, B, C, D, E, F, I, J, K, L, M, N, O, P, Q, R))

    d, nx, ny, px, py = g["d"], g["nx"], g["ny"], g["px"], g["py"]
    inside = 1.0 - _smoothstep(-0.75, 0.75, d)
    sr = np.maximum(C[..., 0] * 0.5, 1.0)
    d_out = np.maximum(d, 0.0)
    sh = C[..., 1] * np.exp(-(d_out * d_out) / (2.0 * sr * sr))
    shadow_a = sh * (1.0 - inside)

    # Lens v3 (shader: "Lens v3"); lens_v3 returns strength x band x s x v.
    depth = -d
    # Merge necks (fidelity group 2, measured on the g2-* scenes): where the
    # lens field's smooth union is active (smin weight > 0) the lens treats
    # the blob as one surface, after liquid_glass_widgets' blended geometry:
    # depth is the field over its gradient length (a true distance) and the
    # displacement is scaled by that length, so it fades to 0 at the neck's
    # saddle instead of flipping sides (the crease a unit normal draws).
    # Outside merge necks neck = 1 and the lens is unchanged.
    neck = np.where(g["blend"] > 0, np.clip(g["glen"], 0.05, 1.0), 1.0)
    ldepth = depth / neck
    band = np.maximum(A[..., 1], 1.0)
    decay = np.maximum(A[..., 0], 1e-3)
    size_ref = C[..., 3]
    sc = np.where(size_ref > 0, np.minimum(1.0, g["half_min"] / np.maximum(size_ref, 1e-6)), 1.0)
    cut = np.exp(-band / decay)
    t = np.maximum(np.exp(-np.maximum(ldepth, 0.0) / np.maximum(decay * sc, 1e-3)) - cut,
                   0.0) / np.maximum(1.0 - cut, 1e-6)  # profile weight v (also weights dispersion)
    lens_amt = A[..., 2] * band * sc * t  # == lens_v3(depth, half_min, -strength*band, ...)
    # d(lens_amt)/d(depth), for the post-lens blur's Jacobian.
    dlens = np.where(t > 0, -A[..., 2] * band * sc * np.exp(
        -np.maximum(ldepth, 0.0) / np.maximum(decay * sc, 1e-3)) / np.maximum(
        decay * sc, 1e-3) / np.maximum(1.0 - cut, 1e-6), 0.0)
    # Lens edge term (Task 17d, measured: SwiftUI's lens is steeper in the
    # outer 1-2 pt): an extra inward offset lensEdge x exp(-depth / decay).
    le = I[..., 1] * np.exp(-np.maximum(ldepth, 0.0) / np.maximum(I[..., 2], 1e-3))
    lens_amt = lens_amt - le
    dlens = dlens + le / np.maximum(I[..., 2], 1e-3)
    # d/ddepth of neck x f(depth / neck) is f'(depth / neck): dlens stays.
    lens_amt = lens_amt * neck
    spx = px + nx * lens_amt
    spy = py + ny * lens_amt
    dxp = nx * lens_amt * A[..., 3]
    dyp = ny * lens_amt * A[..., 3]

    sigma = group_blur_sigma(scene, constants)
    if blur_scale is None:
        blur_scale = 1.0
    # Frost v2: weight of the wide taps from the sampled point's depth.
    hm = np.maximum(hm_size, 1.0)
    wide_w = E[..., 1] + (E[..., 2] - E[..., 1]) * (depth - lens_amt) / hm
    wide_w = wide_w - np.where(E[..., 3] > 0, F[..., 0] * np.maximum(
        0.0, 1.0 - hm / np.maximum(E[..., 3], 1e-6)), 0.0)
    wide_w = np.where(E[..., 0] > 0, np.clip(wide_w, 0.0, 1.0), 0.0)
    wide_r = FROST_RINGS[1][2] * float(np.max(E[..., 0]))
    reach = float(np.max(np.abs(lens_amt) * (1.0 + np.abs(A[..., 3])))) + wide_r + 2.0
    reach = int(np.ceil(reach / TAP_BUCKET_PX)) * TAP_BUCKET_PX
    tx0, ty0 = bx0 - reach, by0 - reach
    tex = blurred_window(bg, sigma * scale * blur_scale,
                         (tx0, ty0, bx1 + reach, by1 + reach),
                         group_blur_aspect(scene, constants))

    sharp = bg[by0:by1, bx0:bx1]
    m = inside > 0  # the shader returns the shadow only where inside <= 0
    # Post-lens blur (Task 17d): the share of the frost variance that SwiftUI
    # applies after refraction. The composed blur is sigma x sqrt(1 - share);
    # here a 3x3 Gauss-Hermite rule of the per-variant K.z = blurSigma x
    # sqrt(share) (x the frost size scale when K.w > 0) in screen space,
    # mapped through the lens's Jacobian (normal: 1 - dL/ddepth, tangent:
    # 1 + L x curvature); skipped below 0.25 px. The centre tap is `base`.
    base = _sample(tex, tx0, ty0, spx[m], spy[m])
    col = base.copy()
    Km = K[m]
    hm_ = np.broadcast_to(hm_size, g["d"].shape)[m]
    sp_post = Km[:, 2] * np.where(Km[:, 3] > 0, np.minimum(
        1.0, hm_ / np.maximum(Km[:, 3], 1e-6)), 1.0) * blur_scale
    pm = sp_post >= 0.25
    if np.any(pm):
        sp_ = sp_post[pm]
        # Jacobian clamp O.w = postJacobianMax (fidelity group 4: SwiftUI's
        # clear blur stays ~1.1-1.4 pt into the outer 4 pt of the band).
        jmax = np.maximum(O[..., 3][m][pm], 1e-3)
        ja = np.clip(1.0 - dlens[m][pm], -jmax, jmax)
        jb = np.clip(1.0 + lens_amt[m][pm] * g["kappa"][m][pm], -jmax, jmax)
        nxm, nym = nx[m][pm], ny[m][pm]
        sxm, sym = spx[m][pm], spy[m][pm]
        acc = base[pm] * (4.0 / 9.0)
        for i, (on, wn) in enumerate(POST_TAPS):
            for j, (ot, wt) in enumerate(POST_TAPS):
                if i == 1 and j == 1:
                    continue
                a_ = ja * on * sp_
                b_ = jb * ot * sp_
                acc = acc + (wn * wt) * _sample(tex, tx0, ty0, sxm + nxm * a_ - nym * b_,
                                                sym + nym * a_ + nxm * b_)
        col[pm] = acc
    wm = wide_w[m]
    if np.any(wm > 0):
        unit = frost_taps(1.0)
        sxm = E[..., 0][m]
        wide = 0.0
        for dx, dy, wt in unit:
            wide = wide + wt * _sample(tex, tx0, ty0, spx[m] + dx * sxm, spy[m] + dy * sxm)
        col = col + (wide - col) * wm[:, None]
    # Clear edge over text (item 8 round 3, Gemini term 6, model only: the
    # shader has no sharp backdrop texture): mix toward the un-blurred
    # backdrop at the lens sample by edgeSharpMix x exp(-(depth / sigma)^2).
    Rm = R[m]
    if np.any(Rm[:, 1] != 0):
        we = Rm[:, 1] * np.exp(-(np.maximum(depth[m], 0.0) / np.maximum(Rm[:, 2], 1e-3)) ** 2)
        sharp_s = _sample(bg, 0, 0, spx[m], spy[m])
        col = col + (sharp_s - col) * we[:, None]
    # Dispersion replaces red/blue by single taps; carry the core channel's
    # full frost offset (post-lens blur + wide mix) over to them, so
    # dispersion 0 is an exact no-op and a grey backdrop stays grey. The
    # offset is measured after the wide mix, matching the shader.
    core_off = col - base
    tm = t[m]
    r2 = _sample(tex, tx0, ty0, spx[m] + dxp[m], spy[m] + dyp[m])[:, 0]
    b2 = _sample(tex, tx0, ty0, spx[m] - dxp[m], spy[m] - dyp[m])[:, 2]
    col[:, 0] += (r2 + core_off[:, 0] - col[:, 0]) * tm
    col[:, 2] += (b2 + core_off[:, 2] - col[:, 2]) * tm

    frosted = col
    Dm, Bm, tim = D[m], B[m], tint[m]
    # Item 8 round 3 (Gemini terms 1-3). Linear light (Q.x >= 0.5): the
    # colour stage below runs on linear values; the tone LUTs keep their
    # encoded-domain curves (applied between enc / dec) and the result is
    # re-encoded before the rim. Off: enc / dec are the identity.
    Qm = Q[m]
    lin = (Qm[:, 0] >= 0.5)[:, None]
    any_lin = bool(np.any(lin))
    dec = (lambda x: np.where(lin, srgb_to_linear(x), x)) if any_lin else (lambda x: x)
    enc = (lambda x: np.where(lin, linear_to_srgb(x), x)) if any_lin else (lambda x: x)
    col = dec(col)
    luma = (col * LUMA).sum(-1, keepdims=True)
    vk = Qm[:, 1:2]
    if np.any(vk != 0):
        # Compressive vibrancy: chroma gain (S - 1) x 1 / (1 + k |C|).
        cv = col - luma
        gain = 1.0 / (1.0 + vk * np.sqrt((cv * cv).sum(-1, keepdims=True)))
        col = luma + cv * (1.0 + (Dm[:, 3:4] - 1.0) * gain)
    else:
        col = luma + (col - luma) * Dm[:, 3:4]
    col = enc(col)
    # Tone LUT (Task 17d): grey knots blended across variants like the other
    # uniform blocks. Physically Apple's tone sits on the blurred backdrop
    # before the fill wash (flat-exact placement; the post-fill placement
    # distorted content contrast).
    kr = np.concatenate([uv[0]["G"][:4], uv[0]["H"][:4], uv[0]["I"][:1]])
    kc = np.concatenate([uv[1]["G"][:4], uv[1]["H"][:4], uv[1]["I"][:1]])
    cm1 = np.broadcast_to(np.asarray(clear_mix), g["d"].shape)[m]
    knots = kr[:, None] * (1 - cm1) + kc[:, None] * cm1
    tl = P[m][:, 2:3]
    if np.any(tl != 0):
        # Luma-keyed tone: the LUT moves luma, chroma rides along.
        y = (col * LUMA).sum(-1, keepdims=True)
        keyed = col + tone_apply(np.repeat(y.T, 3, 0), knots).T - y
        col = tone_apply(col.T, knots).T
        col = col + (keyed - col) * tl
    else:
        col = tone_apply(col.T, knots).T
    # Small-shape shadow lift (Task 17d / 8b, fitted: SwiftUI lifts the dark
    # end behind small dark glass): + toneLift x size x max(0, 1 - c/knee)^2,
    # size = max(0, 1 - halfMin / toneLiftSizeRef).
    Km = K[m]
    hmm = np.broadcast_to(hm_size, g["d"].shape)[m]
    lsz = np.where(Km[:, 1] > 0, np.maximum(0.0, 1.0 - hmm / np.maximum(Km[:, 1], 1e-3)), 0.0)
    lk = np.maximum(1.0 - col / np.maximum(Km[:, 0:1], 1e-3), 0.0)
    col = col + (I[..., 3][m] * lsz)[:, None] * lk * lk
    col = dec(col)
    fsm = np.broadcast_to(fill_scale, g["d"].shape)[m][:, None]
    col = col + (dec(Dm[:, :3]) - col) * (Bm[:, 2:3] * fsm)
    col = col * (1.0 - Bm[:, 3:4])
    # Small shapes' own material (GlassSmallMaterial), over the same size
    # window: saturation, luma-keyed tone, fill, then a lift by the average
    # luma under the shape. Unmixed variants only; tab bars' ambientLift is
    # not modelled.
    sets = [constants[n + ("Dark" if scene["brightness"] == "dark" else "")]
            for n in ("regular", "clear")]
    for v, share in zip(sets, (1.0 - cm1, cm1)):
        s = v.get("smallMaterial")
        if not s:
            continue
        w = share * np.clip((v["smallSizeHi"] * scale - hmm)
                            / max((v["smallSizeHi"] - v["smallSizeLo"]) * scale, 1e-3), 0.0, 1.0)
        if not np.any(w > 0):
            continue
        rects = np.stack([np.asarray(s_["rect"], np.float64) for s_ in shapes])
        rc = sum(np.broadcast_to(w_, g["d"].shape)[m][:, None] * r_
                 for w_, r_ in zip(weights, rects))
        avg = 0.0
        for i in range(AMBIENT_GRID):
            for j in range(AMBIENT_GRID):
                avg = avg + _sample(tex, tx0, ty0, rc[:, 0] + rc[:, 2] * (i + 0.5) / AMBIENT_GRID,
                                    rc[:, 1] + rc[:, 3] * (j + 0.5) / AMBIENT_GRID)
        lift = np.maximum((avg / AMBIENT_GRID ** 2 * LUMA).sum(-1, keepdims=True) - 0.2, 0.0)
        kn = np.repeat(np.asarray(s["toneKnots"], np.float64)[:, None], len(frosted), 1)
        y = (frosted * LUMA).sum(-1, keepdims=True)
        sc_ = y + (frosted - y) * s["saturation"]
        y = (sc_ * LUMA).sum(-1, keepdims=True)
        keyed = sc_ + tone_apply(np.repeat(y.T, 3, 0), kn).T - y
        toned = tone_apply(sc_.T, kn).T
        toned = toned + (keyed - toned) * s["toneLumaMix"]
        pre = (toned * LUMA).sum(-1, keepdims=True)
        sc_ = toned + (parse_hex(s["fillColor"]) - toned) * s["fillOpacity"] * fsm
        sc_ = sc_ + s["ambientLift"] * lift * (1.0 - 0.6 * pre)
        col = col + (dec(sc_) - col) * w[:, None]
    # Small-shape tone curve (Task g13, measured on the reference simulator):
    # shapes whose half shorter side is at most ~32 pt use a second, steeper
    # tone LUT after the fill wash and dim, weighted from 1 at smallSizeLo
    # to 0 at smallSizeHi (px, both from O blended); off when smallSizeHi
    # <= 0.
    Om = O[m]
    sm = Om[:, 2] > 0
    small_w = np.zeros(len(Om))
    if np.any(sm):
        Om_s = Om[sm]
        w = np.clip((Om_s[:, 2] - hmm[sm]) / np.maximum(Om_s[:, 2] - Om_s[:, 1], 1e-3),
                    0.0, 1.0)
        small_w[sm] = w
        kn = np.concatenate([M[m][sm], N[m][sm], Om_s[:, :1]], axis=1).T  # (9, n)
        full = enc(col).copy()
        full[sm] = tone_apply(full[sm].T, kn).T
        lut = dec(full)[sm]
        col[sm] = col[sm] + (lut - col[sm]) * w[:, None]
    col = col + (dec(tim[:, :3]) - col) * tim[:, 3:4]
    # Ambient colour (item 8, fitted on the regular photo scenes): SwiftUI's
    # large glass picks up the chroma of the backdrop's average over the
    # shape (its rect inflated by P.y px): + P.x x (avg - luma(avg)),
    # off in the small-shape class (x (1 - small weight)). Added after
    # the tint mix (tinted glass keeps the full ambient chroma). The average is
    # 5 x 5 taps of the blurred texture over the attribute-blended rect.
    Pm = P[m]
    am = Pm[:, 0] * (1.0 - small_w)
    gate = Qm[:, 3]
    if np.any(gate != 0):
        # Gated ambient (Gemini term 4, coordinator's form): x (1 - tint) x
        # K_family x ratio^p; K_family 1 for regular / clear, 0 for tinted
        # glass; ratio = union area / bbox area for a merge (1 otherwise).
        ratio = merge_size_k(scene, constants)[2]
        ta = np.clip(tim[:, 3], 0.0, 1.0)
        kfam = np.where(ta > 0, 0.0, 1.0)
        gf = (1.0 - ta) * kfam * ratio ** np.maximum(Rm[:, 3], 0.0)
        am = am * (1.0 + gate * (gf - 1.0))
    if np.any(am != 0):
        rects = np.stack([np.asarray(s_["rect"], np.float64) for s_ in shapes])  # (n, 4)
        rc = sum(np.broadcast_to(w_, g["d"].shape)[m][:, None] * r_
                 for w_, r_ in zip(weights, rects))
        e = Pm[:, 1]
        ax0, ay0 = rc[:, 0] - e, rc[:, 1] - e
        aw, ah = rc[:, 2] + 2 * e, rc[:, 3] + 2 * e
        emax = float(np.max(e))
        abox = (int(np.floor(rects[:, 0].min() - emax)) - 4, int(np.floor(rects[:, 1].min() - emax)) - 4,
                int(np.ceil((rects[:, 0] + rects[:, 2]).max() + emax)) + 4,
                int(np.ceil((rects[:, 1] + rects[:, 3]).max() + emax)) + 4)
        atex = blurred_window(bg, sigma * scale * blur_scale, abox,
                              group_blur_aspect(scene, constants))
        acc = 0.0
        for i in range(AMBIENT_GRID):
            for j in range(AMBIENT_GRID):
                fx = (i + 0.5) / AMBIENT_GRID
                fy = (j + 0.5) / AMBIENT_GRID
                acc = acc + _sample(atex, abox[0], abox[1], ax0 + aw * fx, ay0 + ah * fy)
        acc = acc / AMBIENT_GRID ** 2
        acc = dec(acc)
        al = (acc * LUMA).sum(-1, keepdims=True)
        col = col + am[:, None] * (acc - al)
    col = enc(col)

    lx, ly = np.cos(light_angle), np.sin(light_angle)
    rim_w = np.maximum(Bm[:, 0], 0.5)
    rim = 1.0 - _smoothstep(0.0, rim_w, depth[m])
    ndl = nx[m] * lx + ny[m] * ly
    # Back-side rim strength rimBack (Task 9: the device rim is a fixed
    # light that is about as bright facing away from the light as toward it).
    spec = rim * (np.maximum(ndl, 0.0) + L[..., 0][m] * np.maximum(-ndl, 0.0))
    col = col + (Bm[:, 1] * spec)[:, None]
    # Isotropic rim (Task 17d, measured on clear glass): a mix toward white,
    # alpha rimMix ramping to 0 at rimMixWidth, cut at rimMixCut; scaled by
    # backdrop luminance down to rimMixLumaFloor (dark mode).
    Jm = J[m]
    dm = depth[m]
    ra = Jm[:, 0] * np.clip(1.0 - dm / np.maximum(Jm[:, 1], 1e-3), 0.0, 1.0) * (
        1.0 - _smoothstep(Jm[:, 2] - 0.5, Jm[:, 2] + 0.5, dm))
    lum = (col * LUMA).sum(-1)
    ra = ra * (Jm[:, 3] + (1.0 - Jm[:, 3]) * np.clip(lum / 0.5, 0.0, 1.0))
    col = np.clip(col + (1.0 - col) * ra[:, None], 0.0, 1.0)

    out_rgb = np.zeros(sharp.shape)
    out_rgb[m] = col * inside[m][:, None]  # premultiplied glass
    out_a = inside + shadow_a  # black shadow, alpha sh, outside the shape
    comp = out_rgb + sharp * (1.0 - out_a)[..., None]

    # Backdrop clip (RenderGlassBackdrop): union inflated by the margin; the
    # sharp background shows outside it.
    sets = [constants[n] for n in ("regular", "clear", "regularDark", "clearDark")]
    margin = max(v["shadowRadius"] for v in sets) * 2 + \
        max(1.0, merge_factor) * (spacing or 0.0) + 2
    cx0 = int(round((min(s["x"] for s in scene["shapes"]) - margin) * scale)) - bx0
    cy0 = int(round((min(s["y"] for s in scene["shapes"]) - margin) * scale)) - by0
    cx1 = int(round((max(s["x"] + s["w"] for s in scene["shapes"]) + margin) * scale)) - bx0
    cy1 = int(round((max(s["y"] + s["h"] for s in scene["shapes"]) + margin) * scale)) - by0
    clipped = sharp.copy()
    sl = (slice(max(cy0, 0), max(cy1, 0)), slice(max(cx0, 0), max(cx1, 0)))
    clipped[sl] = comp[sl]
    # The engine stores 8-bit colour.
    return np.round(np.clip(clipped, 0, 1) * 255.0) / 255.0, g["box"]


def render(background, scene, constants, scale=3.0, blur_scale=None, light_angle=LIGHT_ANGLE):
    """Returns `background` with the scene's glass drawn as Flutter does."""
    constants = resolve_constants(constants)
    sets = [constants[n] for n in ("regular", "clear", "regularDark", "clearDark")]
    pad = max(SCORE_PAD_PT, 3 * max(v["shadowRadius"] for v in sets))
    win, (x0, y0, x1, y1) = render_window(background, scene, constants, scale,
                                          blur_scale, light_angle, pad)
    out = background.copy()
    out[y0:y1, x0:x1] = win
    return out
