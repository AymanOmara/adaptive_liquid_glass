#version 460 core
// iOS's vibrant tab labels: each glyph pixel keeps the hue of the glass
// behind it and takes the glyph's lightness, which follows the glass's
// lightness a little. A backdrop filter: the input is the glass under the
// glyphs, uGlyphs the glyphs rasterised.
#include <flutter/runtime_effect.glsl>

uniform vec2 uSize;     // set by the engine: the backdrop, physical px
uniform vec4 uBox;      // the glyph image's origin and size, physical px
uniform vec4 uTone;     // kind (w): 0 label (x lightness gain, y reference
                        // lightness, z chroma gain), 1 tint (x gain, y
                        // reference), 2 pill (x scale, y gamma, z lift),
                        // 3 tint moved by one lightness (x gain, y
                        // reference, z weight of the brightest channel),
                        // 4 pill by lightness (x scale, y lightness gain,
                        // z lift)
uniform float uBlur;    // kind 4: how far (sigma, physical px) the glass is
                        // softened inside the pill
uniform sampler2D uTexture;
uniform sampler2D uGlyphs;

out vec4 fragColor;

float lum(vec3 c) { return dot(c, vec3(0.3, 0.59, 0.11)); }

vec2 flip(vec2 uv) {
  // Engines before Flutter 3.46 stored GLES render targets bottom-up.
#if defined(IMPELLER_TARGET_OPENGLES) && !defined(IMPELLER_OPENGLES_UNFLIPPED_DEPRECATED)
  uv.y = 1.0 - uv.y;
#endif
  return uv;
}

const int kTaps = 32;

// The glass at px, softened with what lies inside the pill only: the rim
// and the unshaded glass around it must not bleed in. The taps lie on a
// golden-angle spiral, as dense as a Gaussian.
vec3 softened(vec2 px, vec3 own) {
  const mat2 turn = mat2(-0.737369, 0.675490, -0.675490, -0.737369);
  vec2 dir = vec2(1.0, 0.0);
  vec3 sum = vec3(0.0);
  float weight = 0.0;
  for (int i = 0; i < kTaps; i++) {
    float r = uBlur * sqrt(-2.0 * log(1.0 - (float(i) + 0.5) / float(kTaps)));
    vec2 p = px + dir * r;
    dir = turn * dir;
    vec2 guv = (p - uBox.xy) / uBox.zw;
    if (any(lessThan(guv, vec2(0.0))) || any(greaterThan(guv, vec2(1.0)))) continue;
    vec4 t = texture(uTexture, flip(p / uSize));
    float w = step(0.001, t.a) * texture(uGlyphs, guv).a;
    sum += w * t.rgb / max(t.a, 0.001);
    weight += w;
  }
  return weight > 0.0 ? sum / weight : own;
}

void main() {
  vec2 px = FlutterFragCoord().xy;
  vec4 c = texture(uTexture, flip(px / uSize));
  vec2 guv = (px - uBox.xy) / uBox.zw;
  vec4 g = vec4(0.0);
  if (all(greaterThanEqual(guv, vec2(0.0))) && all(lessThanEqual(guv, vec2(1.0)))) {
    // An image, not a render target: never stored bottom-up.
    g = texture(uGlyphs, guv);
  }
  if (g.a <= 0.0) {
    fragColor = c;
  } else {
    vec3 gc = g.rgb / g.a;
    vec3 bc = c.a > 0.0 ? c.rgb / c.a : vec3(0.0);
    if (uTone.w > 3.5) {
      if (uBlur > 0.0) bc = softened(px, bc);
      vec3 p = clamp(uTone.x * bc + vec3(uTone.y * lum(bc) + uTone.z), 0.0, 1.0);
      fragColor = mix(c, vec4(p, 1.0), g.a);
    } else if (uTone.w > 2.5) {
      float l = mix(lum(bc), max(bc.r, max(bc.g, bc.b)), uTone.z);
      vec3 t = clamp(gc + vec3(uTone.x * (l - uTone.y)), 0.0, 1.0);
      fragColor = mix(c, vec4(t, 1.0), g.a);
    } else if (uTone.w > 1.5) {
      vec3 p = clamp(uTone.x * pow(bc, vec3(uTone.y)) + vec3(uTone.z), 0.0, 1.0);
      fragColor = mix(c, vec4(p, 1.0), g.a);
    } else if (uTone.w > 0.5) {
      vec3 t = clamp(gc + uTone.x * (bc - vec3(uTone.y)), 0.0, 1.0);
      fragColor = mix(c, vec4(t, 1.0), g.a);
    } else {
      float lb = lum(bc);
      float l = lum(gc) + uTone.x * (lb - uTone.y);
      vec3 v = clamp(vec3(l) + uTone.z * (bc - vec3(lb)), 0.0, 1.0);
      fragColor = mix(c, vec4(v, 1.0), g.a);
    }
  }
}
