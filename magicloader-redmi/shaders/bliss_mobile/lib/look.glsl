// Bliss Mobile look: the last steps of Bliss (Chocapic13' Shaders edit, by X0nk) ported to MagicLoader.
// Ported from Bliss v2.1.2: dimensions/composite11.fsh (bloom, "bloomy fog", Purkinje night vision, vignette)
// and dimensions/composite12.fsh (saturation and crosstalk). Bliss's own tone curve, ToneMap_AgX_minimal,
// is the same AgX as MagicLoader's Image tab: choose AgX there to finish the picture as Bliss does.
// Credits: Chocapic13 (base shaders), X0nk (Bliss). Licence: see LICENCIA-BLISS.md.

vec3 blissBloom(vec2 uv) {
    return ml_textureBilinear(pass_glow_a, uv).rgb * 0.35 + ml_textureBilinear(pass_glow_b, uv).rgb;
}

// Bliss: color + lumaColDiff * (-luminance * CROSSTALK + SATURATION)
vec3 blissSaturationCrosstalk(vec3 color) {
    float luminance = dot(color, vec3(0.2126, 0.7152, 0.0722));
    return color + (color - luminance) * (-luminance * opt_crosstalk + opt_saturation);
}

// fogMix: how much of this pixel is fog (0 clear, 1 all fog), from the fog pass.
vec3 blissLook(vec3 col, vec2 uv, float fogMix) {
    float vignette = 1.5 - dot(uv - 0.5, uv - 0.5) * 2.0;
    vec3 bloom = blissBloom(uv);
    float rain = ml_Weather >= ML_WEATHER_RAIN ? 1.0 : 0.0;

    // Bloom scattered over the picture, and fog that glows with it ("bloomy fog").
    float lightScat = clamp(opt_bloom * 0.5, 0.0, 1.0) * mix(1.0, vignette, opt_vignette);
    float vlAbs = clamp(fogMix * opt_bloomy_fog * 0.75 * (1.0 + rain), 0.0, 1.0);
    col = (mix(col, bloom, vlAbs) + bloom * lightScat) * opt_exposure;

    // Purkinje: in the dark the eye's rods take over and the picture turns a dim blue.
    float lum = dot(col, vec3(0.15, 0.3, 0.55));
    float lum2 = dot(col, vec3(0.85, 0.7, 0.45));
    float rodLum = lum2 * 200.0;
    float rodCurve = clamp(mix(1.0, rodLum / (2.5 + rodLum), opt_purkinje), 0.0, 1.0);
    col = mix(lum * vec3(0.4, 0.7, 1.0) * opt_purkinje_mult, col, rodCurve);

    col = blissSaturationCrosstalk(col);

    // Darker corners, as a lens.
    vec2 d = uv - 0.5;
    col *= mix(1.0, clamp(1.0 - dot(d, d) * 1.2, 0.0, 1.0), opt_vignette);
    return max(col, vec3(0.0));
}
