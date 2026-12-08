#version 300 es
// Stub of MagicLoader 0.1.2's pack prelude, rebuilt from the engine's strings, for offline compile checks only.
precision highp float;
precision highp int;
precision highp sampler2DShadow;
in vec2 vUv;
layout(location = 0) out vec4 fragColor;
uniform sampler2D ml_SceneColor; uniform sampler2D ml_SceneDepth; uniform sampler2DShadow ml_ShadowMap;
uniform sampler2D ml_ShadowDepth; uniform sampler2D ml_OpaqueColor; uniform sampler2D ml_OpaqueDepth;
uniform sampler2D ml_TranslucentColor; uniform sampler2D ml_TranslucentTint; uniform sampler2D ml_TranslucentNormal;
uniform sampler2D ml_TranslucentLight; uniform sampler2D ml_TranslucentDepth; uniform sampler2D ml_TerrainColor;
uniform sampler2D ml_TerrainTint; uniform sampler2D ml_TerrainNormal; uniform sampler2D ml_TerrainLight;
uniform sampler2D ml_LodColor; uniform sampler2D ml_LodNormal; uniform sampler2D ml_LodDepth;
uniform sampler2D ml_ReflectionColor; uniform sampler2D ml_ReflectionTint; uniform sampler2D ml_ReflectionNormal;
uniform sampler2D ml_ReflectionLight; uniform sampler2D ml_ReflectionDepth;
uniform mat4 ml_Proj, ml_InvProj, ml_View, ml_InvView, ml_ViewProj, ml_InvViewProj, ml_PrevView, ml_PrevProj,
             ml_PrevViewProj, ml_ShadowMatrix, ml_LodProj, ml_LodInvProj;
uniform vec3 ml_SunDir; uniform float ml_SunStrength; uniform float ml_ShadowTexel; uniform float ml_ShadowTexelWorld;
uniform vec4 ml_FogColor; uniform vec4 ml_FogControl; uniform vec2 ml_Resolution; uniform vec2 ml_PassSize;
uniform vec2 ml_TexelSize; uniform float ml_Time; uniform int ml_Frame; uniform float ml_Near;
uniform vec3 ml_CameraOffset16; uniform vec3 ml_CameraPos; uniform vec3 ml_PrevCameraPos; uniform float ml_FrameTime;
uniform vec4 ml_ViewPositionAndTime; uniform float ml_DepthBias; uniform float ml_TerrainDistance; uniform vec2 ml_LodRange;
uniform float ml_TimeOfDay; uniform float ml_TimeCustom; uniform int ml_Weather; uniform int ml_EyeInWater;
uniform float ml_GameDaylight; uniform int ml_Flags; uniform vec4 ml_ReflectionPlane; uniform vec4 ml_ReflectionParams;
uniform vec4 ml_Water; uniform vec4 ml_WaterColor;
const int ML_FLAG_HUD_AFTER = 1; const int ML_FLAG_NETHER = 2; const int ML_FLAG_END = 4;
const int ML_WEATHER_GAME = 0; const int ML_WEATHER_CLEAR = 1; const int ML_WEATHER_CLOUDY = 2;
const int ML_WEATHER_RAIN = 3; const int ML_WEATHER_STORM = 4;
const float DISPLAY_GAMMA = 2.2; const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);
const int TONEMAP_REINHARD = 0; const int TONEMAP_ACES = 1; const int TONEMAP_AGX = 2; const int TONEMAP_PBR_NEUTRAL = 3;
vec3 toLinear(vec3 d) { return pow(max(d, vec3(0.0)), vec3(DISPLAY_GAMMA)); }
vec3 toDisplay(vec3 l) { return pow(clamp(l, 0.0, 1.0), vec3(1.0 / DISPLAY_GAMMA)); }
vec3 expandHdr(vec3 l, float s) { return l; }
vec3 reinhard(vec3 x) { return x; } vec3 acesFitted(vec3 x) { return x; } vec3 agxContrast(vec3 x) { return x; }
vec3 agx(vec3 x) { return x; } vec3 pbrNeutral(vec3 x) { return x; } vec3 tonemap(vec3 x, int op) { return x; }
float ml_luma(vec3 c) { return dot(c, LUMA); }
bool ml_infiniteProjection() { return false; }
vec3 ml_viewPos(vec2 uv, float d) { return vec3(uv, d); }
vec3 ml_trueViewPos(vec2 uv, float d) { return vec3(uv, d); }
bool ml_inNether() { return false; } bool ml_inEnd() { return false; }
bool ml_reflectionActive() { return false; }
vec2 ml_reflectionUv(vec2 uv) { return uv; } vec2 ml_reflectionMainUv(vec2 uv) { return uv; }
vec3 ml_reflectedPoint(vec2 uv, float d) { return vec3(0.0); }
vec4 ml_textureBilinear(sampler2D t, vec2 uv) { return texture(t, uv); }
bool ml_isLodCoverage(float c) { return false; } bool ml_lodActive() { return false; }
vec3 ml_lodViewPos(vec2 uv, float d) { return vec3(0.0); } bool ml_isLod(vec2 uv) { return false; }
vec3 ml_worldPos(vec2 uv, float d) { return vec3(0.0); } float ml_linearDepth(float d) { return d; }
bool ml_isSky(float d) { return d >= 1.0; } bool ml_isTranslucent(vec2 uv) { return false; }
vec3 ml_anchoredPos(vec3 p) { return p; } vec3 ml_viewNormal(vec3 p) { return p; } vec3 ml_worldNormal(vec3 p) { return p; }
vec3 ml_depthPos(vec2 uv) { return vec3(0.0); } vec3 ml_normalAt(vec2 uv) { return vec3(0.0); }
vec3 ml_blockNormal(vec2 uv) { return vec3(0.0); } vec2 ml_project(vec3 p) { return p.xy; } vec2 ml_reproject(vec3 p) { return p.xy; }
float ml_noise(vec2 p) { return 0.0; } float ml_shadow(vec3 p, vec3 n, float s) { return 1.0; }
