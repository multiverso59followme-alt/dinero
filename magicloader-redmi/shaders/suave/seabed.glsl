#include "lib/translucent_gbuffer.glsl"

const float NO_SURFACE = -1.0e4;

void main() {
    vec4 normal = texture(ml_TranslucentNormal, vUv);
    bool covered = normal.a > 0.5;
    float surfaceY = NO_SURFACE;
    if (covered && opt_water > 0.5 && waterTint(texture(ml_TranslucentTint, vUv).rgb) &&
        normalize(normal.xyz * 2.0 - 1.0).y >= 0.9) {
        float depth = texture(ml_TranslucentDepth, vUv).r;
        surfaceY = (ml_InvView * vec4(ml_viewPos(vUv, depth), 1.0)).y;
    }
    fragColor = vec4(covered ? 1.0 : 0.0, surfaceY, texture(pass_cloud_shadow, vUv).r, 1.0);
}
