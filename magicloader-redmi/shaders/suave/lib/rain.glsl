#ifndef MAGICRT_RAIN
#define MAGICRT_RAIN

#include "lib/time.glsl"

float hash21(vec2 p) {
    vec3 q = fract(p.xyx * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

float rainLayer(vec2 p, float columns, float rows, float speed, float seed) {
    vec2 g = vec2(p.x * columns, p.y * rows);
    float column = floor(g.x);
    float r = hash11(column * 1.37 + seed);
    float y = g.y + ml_Time * speed * (0.8 + 0.4 * r) + r * 13.0;
    float exists = step(0.55, hash21(vec2(column, floor(y)) + seed));
    float x = fract(g.x) - 0.5 - (r - 0.5) * 0.6;
    float segment = fract(y);
    float body = smoothstep(0.0, 0.25, segment) * (1.0 - smoothstep(0.25, 0.6, segment));
    return (1.0 - smoothstep(0.0, 0.08, abs(x))) * body * exists;
}

float rainStreaks(vec2 uv) {
    Weather w = currentWeather();
    float amount = w.rain * opt_rain_streaks;
    if (amount <= 0.0) return 0.0;
    float tilt = 0.18 + 0.12 * w.storm;
    vec2 p = vec2(uv.x * ml_Resolution.x / ml_Resolution.y, uv.y);
    p = vec2(p.x * cos(tilt) - p.y * sin(tilt), p.x * sin(tilt) + p.y * cos(tilt));
    float near = rainLayer(p, 90.0, 3.0, 6.0, 0.0);
    float far = rainLayer(p, 170.0, 5.0, 9.0, 7.31) * 0.6;
    return clamp((near + far) * amount, 0.0, 1.6);
}

vec3 applyWeatherOverlay(vec3 linearColor, vec2 uv, float flash) {
    float streak = rainStreaks(uv);
    if (streak > 0.0) {
        float light = ml_luma(ambientLight()) + 0.03;
        linearColor = mix(linearColor, vec3(0.62, 0.66, 0.72) * (light * 1.6 + 0.02), streak * 0.12);
    }
    return linearColor * (1.0 + flash * 1.2) + flash * vec3(0.04, 0.045, 0.055);
}

#endif
