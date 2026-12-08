#ifndef MAGICRT_WATER_SHADE
#define MAGICRT_WATER_SHADE

#include "lib/water_common.glsl"
#include "lib/terrain_light.glsl"
#include "lib/translucent_gbuffer.glsl"
#include "lib/fog.glsl"

const float WATER_F0 = 0.02;
const float WATER_ROUGHNESS = 0.06;
const float WATER_SKY_RIPPLE = 0.3;
const float REFRACTION_STRENGTH = 0.1;
const float REFRACTION_FALLOFF = 0.08;
const float ABSORPTION_BASE = 0.03;
const float ABSORPTION_TINT = 0.6;
const float INSCATTER_GAIN = 0.55;
const float INSCATTER_SUN = 0.5;
const float MAX_THICKNESS = 64.0;
const float SHORE_WIDTH = 0.35;
const float FOAM_GAIN = 0.6;
const float WATER_REFLECTION_SATURATION = 1.35;
const float WATER_REFLECTION_TINT = 0.22;

vec4 sampleWaterReflection(vec2 uv) {
    ivec2 size = textureSize(pass_water, 0);
    vec2 p = uv * vec2(size) - 0.5;
    ivec2 base = ivec2(floor(p));
    vec2 f = fract(p);
    vec4 sum = vec4(0.0);
    float weightSum = 0.0;
    for (int i = 0; i < 4; i++) {
        ivec2 o = ivec2(i & 1, i >> 1);
        vec4 s = texelFetch(pass_water, clamp(base + o, ivec2(0, 0), size - 1), 0);
        vec2 wxy = mix(1.0 - f, f, vec2(o));
        float w = wxy.x * wxy.y * step(0.5, s.a);
        sum += s * w;
        weightSum += w;
    }
    if (weightSum < 1.0e-4) return vec4(0.0);
    sum /= weightSum;
    return vec4(sum.rgb, sum.a - 1.0);
}

vec2 refractionUv(vec2 uv, vec3 normal, float distance) {
    vec2 offset = (mat3(ml_View) * vec3(normal.x, 0.0, normal.z)).xy * REFRACTION_STRENGTH
        / (1.0 + distance * REFRACTION_FALLOFF);
    vec2 target = clamp(uv + offset, 0.0, 1.0);
    return translucentCovered(target) ? target : uv;
}

float ggx(float nDotH, float alpha) {
    float a2 = alpha * alpha;
    float d = nDotH * nDotH * (a2 - 1.0) + 1.0;
    return a2 / (3.1415927 * d * d);
}

vec3 waterSpecular(vec3 normal, vec3 toCamera, float visibility, float reflectionHit, float roughness) {
    vec3 l = keyLightDir();
    float nDotL = dot(normal, l);
    if (nDotL <= 0.0 || ml_inNether()) return vec3(0.0);
    vec3 h = normalize(l + toCamera);
    float nDotV = max(dot(normal, toCamera), 0.05);
    float spec = ggx(max(dot(normal, h), 0.0), roughness) * schlick(WATER_F0, dot(h, toCamera)) / (4.0 * nDotV);
    float occlusion = (1.0 - 0.7 * reflectionHit) * (1.0 - currentWeather().overcast * 0.9);
    return keyLight() * min(spec, 60.0) * visibility * occlusion;
}

vec3 waterAbsorption(vec3 waterColor) {
    return (1.0 - waterColor) * ABSORPTION_TINT * mix(2.0, 0.25, opt_water_clarity) + ABSORPTION_BASE;
}

float surfaceVisibility(vec3 worldPos) {
    if (sunShadowWeight() <= 0.0 || ml_ShadowTexel <= 0.0) return 1.0;
    return sunVisibility(worldPos, vec3(0.0, 1.0, 0.0));
}

vec3 waterSkyReflection(vec3 dir) {
    vec3 plain = reflectionSky(dir);
    if (ml_inNether()) return plain;
    vec3 view = mat3(ml_View) * normalize(vec3(dir.x, max(dir.y, 0.02), dir.z));
    if (view.z > -0.02) return plain;
    vec2 uv = ml_project(view);
    vec2 edge = min(uv, 1.0 - uv);
    float seen = smoothstep(0.0, 0.08, min(edge.x, edge.y));
    if (seen <= 0.0) return plain;
    vec4 clouds = texture(pass_cloud_acc, uv);
    clouds.a = clamp(clouds.a, 0.0, 1.0);
    vec3 sky = proceduralSky() ? texture(pass_skydome, uv).rgb : plain;
    return mix(plain, sky * (1.0 - clouds.a) + clouds.rgb, seen);
}

vec3 shadeWater(TranslucentSample t, vec3 surfaceView, vec2 uv) {
    vec3 worldPos = (ml_InvView * vec4(surfaceView, 1.0)).xyz;
    float distance = length(surfaceView);
    bool top = t.normal.y > 0.9;
    float slopeVariance = 0.0;
    vec4 wave = waveSampleFiltered(worldPos, top ? waveStrengthAt(distance) : 0.0, slopeVariance);
    float glintRoughness = min(sqrt(WATER_ROUGHNESS * WATER_ROUGHNESS + 0.7 * slopeVariance), 0.45);
    vec3 normal = top ? wave.xyz : t.normal;
    vec3 toCamera = -worldPos / max(distance, 1.0e-4);
    float visibility = surfaceVisibility(worldPos);
    TerrainLight light = terrainLight(vec3(0.0, 1.0, 0.0), t.light, false, 1.0, visibility);

    vec2 refrUv = refractionUv(uv, normal, distance);
    vec3 seabedView = ml_trueViewPos(refrUv, texture(ml_OpaqueDepth, refrUv).r);
    float thickness = clamp(length(seabedView) - distance, 0.0, MAX_THICKNESS);
    vec3 waterColor = toLinear(t.tint);
    vec3 transmit = exp(-waterAbsorption(waterColor) * thickness);
    vec3 inscatter = gradeModelLight(waterColor * (light.ambient + light.direct * INSCATTER_SUN + light.block +
                                                   MIN_LIGHT) * INSCATTER_GAIN);
    vec3 under = texture(pass_opaque, refrUv).rgb * transmit + inscatter * (1.0 - transmit);

    float skyOpen = t.light.y * t.light.y;
    vec4 ssr = sampleWaterReflection(uv);
    vec4 planar = texture(pass_reflect, uv);
    float reflectionHit = clamp(max(ssr.a, 0.0) + planar.a, 0.0, 1.0);
    vec3 skyNormal = top ? normalize(mix(vec3(0.0, 1.0, 0.0), normal, WATER_SKY_RIPPLE)) : normal;
    vec3 reflection = waterSkyReflection(reflect(-toCamera, skyNormal)) * skyOpen * (1.0 - reflectionHit) + ssr.rgb +
                      planar.rgb;
    vec3 hue = waterColor / max(ml_luma(waterColor), 1.0e-3);
    reflection = mix(vec3(ml_luma(reflection)), reflection, WATER_REFLECTION_SATURATION) *
                 mix(vec3(1.0), clamp(hue, 0.0, 2.0), WATER_REFLECTION_TINT);
    reflection = max(reflection, 0.0);
    float fresnel = schlick(WATER_F0, dot(skyNormal, toCamera)) * opt_water_reflection;
    vec3 color = mix(under, reflection, fresnel);
    color += waterSpecular(normal, toCamera, visibility, reflectionHit, glintRoughness) * skyOpen;

    float shore = 1.0 - smoothstep(0.0, SHORE_WIDTH, thickness);
    float pattern = smoothstep(-0.01, 0.03, wave.w + shore * 0.04);
    vec3 foam = (light.ambient + light.direct + light.block + MIN_LIGHT) * 0.8;
    return mix(color, foam, shore * pattern * opt_water_foam * FOAM_GAIN);
}

#endif
