const int AO_SAMPLES = 8;
const float AO_MAX_SCREEN = 0.06;
const float AO_NETHER_REACH = 2.0;

void main() {
    float depth = texture(ml_SceneDepth, vUv).r;
    if (ml_isSky(depth)) {
        fragColor = vec4(1.0);
        return;
    }
    vec3 p = ml_viewPos(vUv, depth);
    float reach = opt_ao_radius * (ml_inNether() ? AO_NETHER_REACH : 1.0);
    float footprint = reach * ml_Proj[1][1] * 0.5 / max(-p.z, 1.0e-3);
    float radius = reach * min(1.0, AO_MAX_SCREEN / max(footprint, 1.0e-5));
    vec3 n = ml_viewNormal(p);
    vec3 t = normalize(abs(n.z) < 0.99 ? cross(n, vec3(0.0, 0.0, 1.0)) : cross(n, vec3(0.0, 1.0, 0.0)));
    vec3 b = cross(n, t);
    float spin = ml_noise(gl_FragCoord.xy) * 6.2831853;
    float occlusion = 0.0;
    for (int i = 0; i < AO_SAMPLES; i++) {
        float fi = float(i);
        float angle = fi * 2.3999632 + spin;
        float r = sqrt((fi + 0.5) / float(AO_SAMPLES));
        vec3 h = vec3(cos(angle) * r, sin(angle) * r, sqrt(max(1.0 - r * r, 0.0)));
        float scale = mix(0.2, 1.0, fract(fi * 0.618034 + spin * 0.159));
        vec3 s = p + (t * h.x + b * h.y + n * h.z) * radius * scale;
        vec2 suv = ml_project(s);
        if (suv.x < 0.0 || suv.y < 0.0 || suv.x > 1.0 || suv.y > 1.0) continue;
        vec3 sp = ml_viewPos(suv, texture(ml_SceneDepth, suv).r);
        float range = smoothstep(0.0, 1.0, radius / max(abs(p.z - sp.z), 1.0e-3));
        occlusion += (sp.z >= s.z + 0.03 ? 1.0 : 0.0) * range;
    }
    float ao = 1.0 - occlusion / float(AO_SAMPLES);
    fragColor = vec4(vec3(pow(clamp(ao, 0.0, 1.0), 1.4)), 1.0);
}
