#ifndef TONEMAP_H
#define TONEMAP_H

#include "utils.h"

// Suave: colour pipeline of "mellow" by TheCMK (MIT), ported to Newb X.
// mellow v3.5 lib/tonemap.glsl and lib/tonemap_operators.glsl: exposure, Purkinje night shift,
// Uchimura tone curve (mellow's default operator), then saturation, vibrance and contrast.
// Type 5 is the Suave curve; types 1-4 are Newb X's own and still work.

#if NL_TONEMAP_TYPE == 5
// Uchimura 2017, "HDR theory and practice", mellow's constants (P 1, a 1, m 0.22, l 0.4, c 1.33, b 0).
#define SV_UCH_M  0.22
#define SV_UCH_C  1.33
#define SV_UCH_S0 0.532   // m + l0, l0 = (P - m) * l / a = 0.312
#define SV_UCH_S1 0.532   // m + a * l0
#define SV_UCH_CP -2.13675 // -(a * P / (P - S1)) / P

vec3 svUchimura(vec3 x) {
  vec3 w0 = vec3_splat(1.0) - smoothstep(vec3_splat(0.0), vec3_splat(SV_UCH_M), x);
  vec3 w2 = step(vec3_splat(SV_UCH_S0), x);
  vec3 w1 = vec3_splat(1.0) - w0 - w2;
  vec3 t = SV_UCH_M*pow(max(x, vec3_splat(0.0))/SV_UCH_M, vec3_splat(SV_UCH_C));
  vec3 s = 1.0 - (1.0 - SV_UCH_S1)*exp(SV_UCH_CP*(x - SV_UCH_S0));
  return t*w0 + x*w1 + s*w2;
}

// Inverse of the curve, piece by piece (the toe's blend is ignored: close enough for fog colours).
vec3 svUchimuraInv(vec3 y) {
  y = clamp(y, 0.0, 0.999);
  vec3 toe = SV_UCH_M*pow(y/SV_UCH_M, vec3_splat(1.0/SV_UCH_C));
  vec3 shoulder = SV_UCH_S0 + log((1.0 - y)/(1.0 - SV_UCH_S1))/SV_UCH_CP;
  vec3 r = mix(toe, y, step(vec3_splat(SV_UCH_M), y));
  return mix(r, shoulder, step(vec3_splat(SV_UCH_S1), y));
}

#ifdef SV_PURKINJE
// mellow's Purkinje effect: in the dark, colours lean to the eye's rod (scotopic) blue.
vec3 svPurkinje(vec3 col) {
  float x = dot(col, vec3(0.5149, 0.3244, 0.1607));
  float y = dot(col, vec3(0.3654, 0.6704, 0.0642));
  float z = dot(col, vec3(0.0248, 0.1248, 0.8504));
  float scotopic = max(y*(1.33*(1.0 + (y + z)/(x + 0.0001)) - 1.68), 0.0);
  float blend = 1.0 - smoothstep(0.0, SV_PURKINJE_MAX_LUM, scotopic);
  return mix(col, scotopic*vec3(0.6, 0.7, 1.1), SV_PURKINJE*blend);
}
#endif

vec3 svVibrance(vec3 col, float intensity) {
  float mn = min(col.r, min(col.g, col.b));
  float mx = max(col.r, max(col.g, col.b));
  float sat = (1.0 - clamp(mx - mn, 0.0, 1.0))*clamp(1.0 - mx, 0.0, 1.0)*luminance(col)*5.0;
  vec3 lightness = vec3_splat((mn + mx)*0.5);
  return mix(col, mix(lightness, col, intensity), sat);
}
#endif

vec3 colorCorrection(vec3 col) {
  #ifdef NL_EXPOSURE
    col *= NL_EXPOSURE;
  #endif

  // ref - https://64.github.io/tonemapping/
  #if NL_TONEMAP_TYPE == 5
    #ifdef SV_PURKINJE
      col = svPurkinje(col);
    #endif
    col = svUchimura(col);
  #elif NL_TONEMAP_TYPE == 3
    // extended reinhard tonemap
    const float whiteScale = 0.063;
    col = col*(1.0+col*whiteScale)/(1.0+col);
  #elif NL_TONEMAP_TYPE == 4
    // aces tonemap
    const float a = 1.04;
    const float b = 0.03;
    const float c = 0.93;
    const float d = 0.56;
    const float e = 0.14;
    col *= 0.85;
    col = clamp((col*(a*col + b)) / (col*(c*col + d) + e), 0.0, 1.0);
  #elif NL_TONEMAP_TYPE == 2
    // simple reinhard tonemap
    col = col/(1.0+col);
  #elif NL_TONEMAP_TYPE == 1
    // exponential tonemap
    col = 1.0-exp(-col*0.8);
  #endif

  // gamma correction
  col = pow(col, vec3_splat(1.0/NL_GAMMA));

  #ifdef NL_SATURATION
    col = mix(vec3_splat(luminance(col)), col, NL_SATURATION);
  #endif

  #if NL_TONEMAP_TYPE == 5
    #ifdef SV_VIBRANCE
      col = svVibrance(col, SV_VIBRANCE);
    #endif
    #ifdef SV_CONTRAST
      col = (col - 0.5)*SV_CONTRAST + 0.5;
    #endif
  #endif

  #ifdef NL_TINT
    col *= mix(NL_TINT_LOW, NL_TINT_HIGH, col);
  #endif

  return col;
}

// inv used in fogcolor for nether
vec3 colorCorrectionInv(vec3 col) {
  #ifdef NL_TINT
    col /= mix(NL_TINT_LOW, NL_TINT_HIGH, col); // not accurate inverse
  #endif

  #if NL_TONEMAP_TYPE == 5 && defined(SV_CONTRAST)
    col = (col - 0.5)/SV_CONTRAST + 0.5;
  #endif

  #ifdef NL_SATURATION
    col = mix(vec3_splat(dot(col,vec3(0.21, 0.71, 0.08))), col, 1.0/NL_SATURATION);
  #endif

  col = pow(max(col, vec3_splat(0.0)), vec3_splat(NL_GAMMA));

  #if NL_TONEMAP_TYPE == 5
    col = svUchimuraInv(col);
  #else
    // incomplete
    // extended reinhard only
    float ws = 0.7966;
    col = col*(ws + col)/(ws + col*(1.0 - ws));
  #endif

  #ifdef NL_EXPOSURE
    col /= NL_EXPOSURE;
  #endif

  return col;
}

#endif
