// Bloom, second step (eighth resolution): widens the first step to a soft halo (~80 pixels).
void main() {
    vec2 texel = 1.0 / vec2(textureSize(pass_glow_a, 0));
    vec3 acc = vec3(0.0);
    float total = 0.0;
    for (int y = -2; y <= 2; y++) {
        for (int x = -2; x <= 2; x++) {
            vec2 o = vec2(float(x), float(y));
            float w = exp(-0.25 * dot(o, o));
            acc += texture(pass_glow_a, vUv + o * texel * 2.0).rgb * w;
            total += w;
        }
    }
    fragColor = vec4(acc / total, 1.0);
}
