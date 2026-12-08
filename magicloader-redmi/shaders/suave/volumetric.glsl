#include "lib/lighting.glsl"
#include "lib/water_medium.glsl"

const int VL_STEPS = 12;
const float UW_SHAFT_REACH = 48.0;
const float UW_SHAFT_ANISOTROPY = 0.6;
const float UW_SHAFT_GAIN = 0.5;
const float VL_DENSITY = 0.006;
const float VL_GAIN = 0.6;
const float VL_ANISOTROPY = 0.45;
const float VL_SHADOW_BIAS = 0.002;
const float VL_SKY_DISTANCE = 1.0e6;

float litAt(vec3 worldPos) {
    vec3 s = (ml_ShadowMatrix * vec4(worldPos, 1.0)).xyz * 0.5 + 0.5;
    if (any(lessThan(s, vec3(0.0))) || any(greaterThan(s, vec3(1.0)))) return 1.0;
    return texture(ml_ShadowMap, vec3(s.xy, s.z - VL_SHADOW_BIAS));
}

vec3 underwaterShafts(vec2 uv) {
    WaterMedium m = cameraWater();
    float depth = texture(ml_SceneDepth, uv).r;
    vec3 dir = viewRayWorld(uv);
    float sceneDistance = ml_isSky(depth) ? VL_SKY_DISTANCE : length(ml_viewPos(uv, depth));
    float surface = waterSurfaceY();
    float toSurface = dir.y > 1.0e-3 ? surface / dir.y : VL_SKY_DISTANCE;
    float end = min(min(sceneDistance, toSurface), min(1.2 * underwaterVisibility(), UW_SHAFT_REACH));
    vec3 u = sunInWater();
    bool mapped = ml_ShadowTexel > 0.0 && sunShadowWeight() > 0.0;
    float stepLength = end / float(VL_STEPS);
    float t = stepLength * fract(ml_noise(gl_FragCoord.xy) + float(uint(ml_Frame) % 16u) * 0.618034);
    vec3 sum = vec3(0.0);
    for (int i = 0; i < VL_STEPS; i++) {
        vec3 q = dir * t;
        float above = max(surface - q.y, 0.0);
        float lit = mapped ? litAt(q) : 1.0;
        sum += waterTransmit(m, t + above / u.y) * lit * mix(1.0, causticShaft(q, above), 0.7);
        t += stepLength;
    }
    float phase = atmoMiePhase(dot(dir, u), UW_SHAFT_ANISOTROPY) * 12.566371;
    return keyLight() * sunIntoWater() * m.scatter * phase * sum * stepLength * opt_volumetric * UW_SHAFT_GAIN
        / 0.3;
}

void main() {
    if (ml_inNether()) {
        fragColor = vec4(0.0);
        return;
    }
    if (cameraSubmerged()) {
        fragColor = vec4(opt_volumetric > 0.0 ? underwaterShafts(vUv) : vec3(0.0), 1.0);
        return;
    }
    if (opt_volumetric <= 0.0 || ml_ShadowTexel <= 0.0 || sunShadowWeight() <= 0.0) {
        fragColor = vec4(0.0);
        return;
    }
    float depth = texture(ml_SceneDepth, vUv).r;
    vec3 dir = viewRayWorld(vUv);
    float sceneDistance = ml_isSky(depth) ? VL_SKY_DISTANCE : length(ml_viewPos(vUv, depth));
    float end = min(sceneDistance, shadowRange());
    float stepLength = end / float(VL_STEPS);
    float t = stepLength * fract(ml_noise(gl_FragCoord.xy) + float(uint(ml_Frame) % 16u) * 0.618034);
    float lit = 0.0;
    for (int i = 0; i < VL_STEPS; i++) {
        lit += litAt(dir * t);
        t += stepLength;
    }
    lit /= float(VL_STEPS);
    float density = VL_DENSITY * opt_volumetric * (1.0 + currentWeather().overcast);
    float amount = 1.0 - exp(-density * end);
    float anisotropy = ml_inEnd() ? END_VOLUMETRIC_ANISOTROPY : VL_ANISOTROPY;
    float phase = atmoMiePhase(dot(dir, ml_SunDir), anisotropy) * 12.566371;
    vec3 light = ml_inEnd() ? END_LIGHT_HUE * END_VOLUMETRIC_GAIN : sunHue() * sunShadowWeight() * VL_GAIN;
    fragColor = vec4(light * lit * amount * phase, 1.0);
}
