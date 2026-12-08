// Suave look: the final grade of the "mellow" shaders by TheCMK (MIT licence) ported to MagicLoader.
// Ported from mellow v3.5: lib/tonemap.glsl (saturation, vibrance, contrast, Purkinje), lib/tonemap_operators.glsl
// (the Uchimura curve, mellow's default tone curve) and global/outline.glsl (the depth outline).
// Not affiliated with mellow; renamed at its author's request. Licence: see LICENCIA-MELLOW.txt.

float suaveLuma(vec3 c) {
    return dot(c, vec3(0.2126, 0.7152, 0.0722));
}

vec3 suaveSaturation(vec3 color, float sat) {
    return mix(vec3(suaveLuma(color)), color, sat);
}

vec3 suaveVibrance(vec3 color, float intensity) {
    float mn = min(color.r, min(color.g, color.b));
    float mx = max(color.r, max(color.g, color.b));
    float sat = (1.0 - clamp(mx - mn, 0.0, 1.0)) * clamp(1.0 - mx, 0.0, 1.0) * suaveLuma(color) * 5.0;
    vec3 lightness = vec3((mn + mx) * 0.5);
    return mix(color, mix(lightness, color, intensity), sat);
}

vec3 suaveContrast(vec3 color, float contrast) {
    return (color - 0.5) * contrast + 0.5;
}

// Uchimura 2017, "HDR theory and practice", with mellow's constants.
vec3 suaveUchimura(vec3 x) {
    const float P = 1.0;
    const float a = 1.0;
    const float m = 0.22;
    const float l = 0.4;
    const float c = 1.33;
    const float b = 0.0;
    float l0 = ((P - m) * l) / a;
    float S0 = m + l0;
    float S1 = m + a * l0;
    float C2 = (a * P) / (P - S1);
    float CP = -C2 / P;
    vec3 w0 = vec3(1.0) - smoothstep(vec3(0.0), vec3(m), x);
    vec3 w2 = step(vec3(m + l0), x);
    vec3 w1 = vec3(1.0) - w0 - w2;
    vec3 T = m * pow(max(x, vec3(0.0)) / m, vec3(c)) + b;
    vec3 S = P - (P - S1) * exp(CP * (x - S0));
    vec3 L = m + a * (x - m);
    return T * w0 + L * w1 + S * w2;
}

// mellow's Purkinje effect: dark colours lean to the scotopic (rod) blue.
vec3 suavePurkinje(vec3 color, float nightStrength) {
    const mat3 XYZ = mat3(0.5149, 0.3654, 0.0248, 0.3244, 0.6704, 0.1248, 0.1607, 0.0642, 0.8504);
    vec3 xyz = XYZ * color;
    float scotopic = xyz.y * (1.33 * (1.0 + (xyz.y + xyz.z) / (xyz.x + 0.0001)) - 1.68);
    vec3 nightColor = max(scotopic, 0.0) * vec3(0.6, 0.7, 1.1);
    float maxLum = 0.05 + 0.05 * nightStrength;
    float blend = 1.0 - smoothstep(0.0, maxLum, scotopic);
    return mix(color, nightColor, opt_purkinje * blend);
}

// mellow's outline: where the depth around a pixel falls away behind it, the pixel is an edge.
vec3 suaveOutline(vec3 color, vec2 uv) {
    if (opt_outline < 0.5) return color;
    ivec2 size = textureSize(ml_SceneDepth, 0);
    ivec2 p = ivec2(uv * vec2(size));
    int t = int(opt_outline_thickness);
    if (any(lessThan(p - ivec2(t), ivec2(0))) || any(greaterThanEqual(p + ivec2(t), size))) return color;
    float d0 = texelFetch(ml_SceneDepth, p, 0).r;
    if (d0 >= 1.0) return color;
    float avg = 0.25 * (ml_linearDepth(texelFetch(ml_SceneDepth, p + ivec2(-t, -t), 0).r)
                      + ml_linearDepth(texelFetch(ml_SceneDepth, p + ivec2(-t, t), 0).r)
                      + ml_linearDepth(texelFetch(ml_SceneDepth, p + ivec2(t, -t), 0).r)
                      + ml_linearDepth(texelFetch(ml_SceneDepth, p + ivec2(t, t), 0).r));
    float dl = ml_linearDepth(d0);
    float diff = avg - dl;
    float edge = dl * 0.03;
    if (diff > edge * edge * opt_outline_threshold) color *= opt_outline_brightness;
    return color;
}

vec3 suaveBloom(vec2 uv) {
    return ml_textureBilinear(pass_glow_a, uv).rgb * 0.5 + ml_textureBilinear(pass_glow_b, uv).rgb;
}

vec3 suaveLook(vec3 col, vec2 uv) {
    col = suaveOutline(col, uv);
    col += suaveBloom(uv) * opt_bloom * 0.6;
    col *= opt_exposure;
    float night = 1.0 - clamp(ml_SunStrength, 0.0, 1.0);
    col = suavePurkinje(col, night);
    col = mix(col, suaveUchimura(col), opt_tone_curve);
    col = suaveSaturation(col, opt_saturation);
    col = suaveVibrance(col, opt_vibrance);
    col = suaveContrast(col, opt_contrast);
    return max(col, vec3(0.0));
}
