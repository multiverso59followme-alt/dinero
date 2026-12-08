#include "lib/terrain_light.glsl"
#include "lib/ssr.glsl"
#include "lib/water_medium.glsl"

const float PBR_SSR_ROUGH_LOW = 0.1;
const float PBR_SSR_ROUGH_HIGH = 0.55;
const float PBR_SSR_REACH = 72.0;
const float PBR_SSR_BLUR = 0.1;
const int PBR_SSR_STEPS = 32;
const float PBR_SSR_FIRST_STEP = 0.25;
const float PBR_SSR_GROWTH = 1.12;
const float PBR_SSR_THICKNESS = 0.35;

float pbrScreenFade(vec2 uv) {
    vec2 edge = min(uv, 1.0 - uv);
    return smoothstep(0.0, 0.08, min(edge.x, edge.y));
}

vec3 pbrHitColor(vec2 uv, float rough, float distance) {
    vec3 sum = texture(pass_opaque, uv).rgb;
    float radius = (rough - PBR_SSR_ROUGH_LOW) * PBR_SSR_BLUR * min(distance / 8.0, 1.0);
    if (radius <= 0.0) return sum;
    vec2 r = vec2(radius * ml_Resolution.y / ml_Resolution.x, radius);
    sum += texture(pass_opaque, clamp(uv + r * vec2(1.0, 0.4), vec2(0.0), vec2(1.0))).rgb;
    sum += texture(pass_opaque, clamp(uv + r * vec2(-0.4, 1.0), vec2(0.0), vec2(1.0))).rgb;
    sum += texture(pass_opaque, clamp(uv + r * vec2(-1.0, -0.4), vec2(0.0), vec2(1.0))).rgb;
    sum += texture(pass_opaque, clamp(uv + r * vec2(0.4, -1.0), vec2(0.0), vec2(1.0))).rgb;
    return sum / 5.0;
}

vec4 pbrTrace(vec3 origin, vec3 dir) {
    float stepLength = PBR_SSR_FIRST_STEP;
    float prevT = 0.0;
    float t = 0.05 + stepLength * 0.5;
    for (int i = 0; i < PBR_SSR_STEPS; i++) {
        vec3 q = origin + dir * t;
        if (q.z > -ml_Near) break;
        vec2 uv;
        float gap = rayDepthGap(origin, dir, t, uv);
        if (!insideScreen(uv)) break;
        if (gap > 0.0 && gap < max(PBR_SSR_THICKNESS, stepLength * 1.2)) {
            return vec4(refineHit(origin, dir, prevT, t), t, 1.0);
        }
        prevT = t;
        stepLength *= PBR_SSR_GROWTH;
        t += stepLength;
    }
    return vec4(0.0);
}

void main() {
    fragColor = vec4(0.0);
    if (opt_pbr < 0.5 || opt_pbr_reflections < 0.5) return;
    if (texture(ml_TerrainTint, vUv).a >= PBR_SSR_ROUGH_HIGH) return;
    float depth = texture(ml_SceneDepth, vUv).r;
    if (ml_isSky(depth) || cameraSubmerged()) return;
    TerrainSample t = readTerrain(vUv, false);
    if (!t.covered || !t.pbr) return;
    vec3 viewPos = ml_trueViewPos(vUv, depth);
    vec3 rayDir = viewRayWorld(vUv);
    vec3 viewNormal = mat3(ml_View) * t.normal;
    vec3 ray = reflect(normalize(viewPos), viewNormal);
    vec4 hit = pbrTrace(viewPos + viewNormal * 0.03, ray);
    if (hit.w < 0.5) return;
    float facing = 1.0 - smoothstep(0.1, 0.6, ray.z);
    float reach = 1.0 - smoothstep(PBR_SSR_REACH * 0.6, PBR_SSR_REACH, hit.z);
    float weight = pbrScreenFade(hit.xy) * facing * reach * (1.0 - smoothstep(PBR_SSR_ROUGH_LOW, PBR_SSR_ROUGH_HIGH, t.rough));
    if (weight <= 0.0) return;
    vec3 n = t.normal;
    float nDotV = max(dot(n, -rayDir), 0.04);
    TerrainLight l = terrainLight(n, t.light, t.foliage, 1.0, 1.0);
    vec3 env = pbrEnvLight(t.rough, t.light.y, reflect(rayDir, n), l.ambient + l.block, t.albedo) * mix(1.0, texture(pass_ao, vUv).r, opt_ao_strength);
    vec3 reflectance = pbrEnvBrdf(pbrF0(t.albedo, t.metal), t.rough, nDotV) * pbrSpecularShare(t.rough, t.metal) * pbrSpecularTint(t.albedo, t.rough, t.metal);
    fragColor = vec4(reflectance * (pbrHitColor(hit.xy, t.rough, hit.z) - env) * weight, 1.0);
}
