#include "lib/fog.glsl"
#include "lib/rain.glsl"
#include "lib/water_medium.glsl"
#include "lib/look.glsl"

bool passthroughDebug() {
    return opt_debug_view > 5.5 && opt_debug_view < 6.5;
}

vec2 underwaterWobble(vec2 uv) {
    float aspect = ml_Resolution.x / ml_Resolution.y;
    float t = ml_Time;
    vec2 w = vec2(sin(23.0 * uv.y + 1.7 * t + sin(13.0 * aspect * uv.x + 0.9 * t)),
                  cos(19.0 * aspect * uv.x - 1.3 * t + sin(11.0 * uv.y + 1.1 * t)));
    return clamp(uv + 0.0018 * opt_wave_strength * w / vec2(aspect, 1.0), 0.0, 1.0);
}

void main() {
    if (passthroughDebug()) {
        fragColor = vec4(texture(ml_SceneColor, vUv).rgb, 1.0);
        return;
    }
    bool submerged = cameraSubmerged();
    float fogMix = 0.0;
    vec2 uv = submerged && (ml_Flags & ML_FLAG_HUD_AFTER) != 0 ? underwaterWobble(vUv) : vUv;
    vec4 opaque = texture(pass_opaque, uv);
    if (opt_debug_view > 0.5) {
        fragColor = vec4(opaque.rgb, 1.0);
        return;
    }
    vec4 translucent = texture(pass_translucent, uv);
    bool covered = translucent.a > 0.0;
    vec3 linearColor = covered ? translucent.rgb : opaque.rgb + texture(pass_surface_ssr, uv).rgb;
    if (submerged) {
        float distance = 1.0e4;
        if (covered) distance = translucent.a;
        else if (opaque.a > 0.5) distance = length(ml_trueViewPos(uv, texture(ml_SceneDepth, uv).r));
        vec3 transmit = waterTransmit(cameraWater(), distance);
        linearColor = linearColor * transmit + texture(pass_fog, uv).rgb * (1.0 - transmit);
        linearColor += texture(pass_volumetric, uv).rgb;
        fragColor = vec4(toDisplay(blissLook(linearColor, uv, fogMix)), 1.0);
        return;
    }
    if (covered || opaque.a > 0.5) {
        vec3 viewPos = ml_trueViewPos(uv, texture(ml_SceneDepth, uv).r);
        vec3 fogView = covered ? normalize(viewPos) * translucent.a : viewPos;
        fogMix = fogAmount(fogView);
        linearColor = mix(linearColor, texture(pass_fog, uv).rgb, fogMix);
    }
    if (ml_inNether()) {
        fragColor = vec4(toDisplay(blissLook(linearColor, uv, fogMix)), 1.0);
        return;
    }
    linearColor += texture(pass_sun, uv).rgb + texture(pass_volumetric, uv).rgb;
    linearColor = applyWeatherOverlay(linearColor, uv, lightningFlash());
    fragColor = vec4(toDisplay(blissLook(linearColor, uv, fogMix)), 1.0);
}
