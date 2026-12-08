#ifndef MAGICRT_WATER_BELOW
#define MAGICRT_WATER_BELOW

#include "lib/water_medium.glsl"

vec3 shadeFromBelow(vec3 worldPos, vec3 normal, vec2 uv, bool sky) {
    WaterMedium m = cameraWater();
    vec3 v = worldPos / max(length(worldPos), 1.0e-4);
    vec3 mirror = underwaterInscatter(m, reflect(v, normal));
    vec3 toAir = refract(v, normal, WATER_IOR);
    if (dot(toAir, toAir) < 1.0e-6) return mirror;
    float fresnel = schlick(UW_F0, dot(toAir, -normal));
    vec3 above;
    if (sky) {
        vec3 d = normalize(vec3(toAir.x, max(toAir.y, 0.02), toAir.z));
        above = proceduralSky() ? skyColor(d, true) : reflectionSky(d);
    } else {
        above = texture(pass_opaque, uv).rgb;
    }
    return mix(above, mirror, fresnel);
}

vec3 belowNormal(vec3 worldPos) {
    return -waveSample(worldPos, opt_wave_strength / (1.0 + length(worldPos) * 0.15)).xyz;
}

#endif
