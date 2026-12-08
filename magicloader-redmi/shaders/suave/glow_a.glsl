// Bloom, first step (quarter resolution): the bright part of the lit frame, blurred over ~20 pixels.
// The same frame resolve.glsl shows: translucent where it covers, else opaque.
vec3 glowSource(vec2 uv) {
    vec4 translucent = texture(pass_translucent, uv);
    vec3 c = translucent.a > 0.0 ? translucent.rgb : texture(pass_opaque, uv).rgb;
    float l = dot(c, vec3(0.2126, 0.7152, 0.0722));
    return c * smoothstep(opt_bloom_threshold, opt_bloom_threshold + 0.6, l);
}

void main() {
    vec2 texel = 1.0 / vec2(textureSize(pass_opaque, 0));
    vec3 acc = vec3(0.0);
    float total = 0.0;
    for (int y = -2; y <= 2; y++) {
        for (int x = -2; x <= 2; x++) {
            vec2 o = vec2(float(x), float(y));
            float w = exp(-0.35 * dot(o, o));
            acc += glowSource(vUv + o * texel * 4.0) * w;
            total += w;
        }
    }
    fragColor = vec4(acc / total, 1.0);
}
