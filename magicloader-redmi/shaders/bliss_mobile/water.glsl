#include "lib/sky.glsl"
#include "lib/ssr.glsl"
#include "lib/translucent_gbuffer.glsl"
#include "lib/water_medium.glsl"

const float SSR_MAX_DISTANCE = 110.0;

float screenEdgeFade(vec2 uv) {
    vec2 edge = min(uv, 1.0 - uv);
    return smoothstep(0.0, 0.08, min(edge.x, edge.y));
}

void main() {
    if (opt_water < 0.5 || cameraSubmerged() || !translucentCovered(vUv) ||
        !waterTint(texture(ml_TranslucentTint, vUv).rgb)) {
        fragColor = vec4(0.0);
        return;
    }
    vec3 viewPos = ml_viewPos(vUv, texture(ml_TranslucentDepth, vUv).r);
    vec3 flatNormal = normalize(texture(ml_TranslucentNormal, vUv).xyz * 2.0 - 1.0);
    vec3 worldPos = (ml_InvView * vec4(viewPos, 1.0)).xyz;
    vec3 normal = flatNormal.y > 0.9 ? waveSample(worldPos, waveStrengthAt(length(viewPos))).xyz : flatNormal;
    vec3 viewNormal = mat3(ml_View) * normal;
    vec3 ray = reflect(normalize(viewPos), viewNormal);
    float confidence = 0.0;
    vec3 reflected = vec3(0.0);
    float planar = texture(pass_reflect, vUv).a;
    if (planar < 0.99) {
        vec4 hit = traceReflection(viewPos + viewNormal * 0.02, ray, ml_noise(gl_FragCoord.xy));
        if (hit.w > 0.5) {
            float facing = 1.0 - smoothstep(0.1, 0.6, ray.z);
            float reach = 1.0 - smoothstep(SSR_MAX_DISTANCE * 0.6, SSR_MAX_DISTANCE, hit.z);
            float c = screenEdgeFade(hit.xy) * facing * reach * (1.0 - planar);
            reflected += texture(pass_opaque, hit.xy).rgb * c;
            confidence += c;
        }
    }
    fragColor = vec4(reflected, 1.0 + confidence);
}
