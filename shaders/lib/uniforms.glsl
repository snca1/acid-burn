// lib/uniforms.glsl: what Iris tells every program, and the pack's own names for it. Include first.
#include "/lib/settings.glsl"

#define patternStyle_starfish 0
#define patternStyle_geometric 1
#define patternStyle_eyes 2
#define patternStyle_fractal 3
#define tracerFilter_high 0
#define tracerFilter_low 1
#define tracerFilter_both 2
#define tracerFilter_band 3
#define tracerFilter_all 4
#define tracerLook_natural 0
#define tracerLook_rainbow 1
#define tracerLook_outlines 2
#define tracerLook_opposite 3
#define tracerLook_heat 4
#define tracerMove_still 0
#define tracerMove_zoom 1
#define tracerMove_fall 2
#define tracerMove_spiral 3
#define tracerMove_swirl 4
#define tracerBlend_through 0
#define tracerBlend_glow 1
#define tracerBlend_solid 2
#define deathEffect_grey 1
#define deathEffect_immortal 2

const float shadowIntervalSize = 2.0;
const float voxelDistance = BOX_FAR;
const float shadowDistanceRenderMul = 1.0;
const bool shadowHardwareFiltering1 = true;
const bool shadowcolor0Nearest = false;
const int noiseTextureResolution = 256;
const float wetnessHalflife = 25.0;
const float drynessHalflife = 60.0;
const float eyeBrightnessHalflife = 4.0;
const float centerDepthHalflife = 0.6;
const float ambientOcclusionLevel = 1.0;

uniform mat4 gbufferModelView, gbufferModelViewInverse, gbufferProjection, gbufferProjectionInverse;
uniform mat4 gbufferPreviousModelView, gbufferPreviousProjection;
uniform mat4 shadowModelView, shadowModelViewInverse, shadowProjection, shadowProjectionInverse;
uniform vec3 cameraPosition, previousCameraPosition, fogColor, skyColor;
uniform vec3 sunPosition, moonPosition, shadowLightPosition;
uniform float viewWidth, viewHeight, near, far, frameTime, frameTimeCounter;
uniform float rainStrength, wetness, blindness, darknessFactor, nightVision, screenBrightness, centerDepthSmooth;
uniform float currentPlayerHealth;
uniform int frameCounter, isEyeInWater, heldBlockLightValue, heldBlockLightValue2, biome_precipitation;
uniform ivec2 eyeBrightnessSmooth;
uniform bool is_on_ground, is_hurt;
uniform sampler2D noisetex;

#define resolution vec2(viewWidth, viewHeight)
#define pixelSize (1.0 / vec2(viewWidth, viewHeight))
#define time frameTimeCounter
#define rainAmount rainStrength
#define deltaTime frameTime
#define projectionMatrix gbufferProjection

// The pack's own memory (buffer 0): program/state.glsl, ambient.glsl and exposure.glsl write it,
// everything reads it. It starts at 0 and keeps its values from frame to frame.
#ifndef STATE_ACCESS
#define STATE_ACCESS readonly
#endif
layout(std430, binding = 0) STATE_ACCESS buffer State {
    float flow;         // the effects' own clock
    float intensity;    // every Acid Burn effect is multiplied by this
    float breath;       // one slow breath: in, a short hold, out (-1..1)
    float airLift;      // 0..1 on a long fall, settling after it
    float immortal;     // 1 from death to the respawn
    float wiped;        // then above 0 for a moment
    float stamp;        // 1 on the frames that are frozen into the tracers
    float jolt;         // 1 when something hurts you, settling
    float fallTime;     // seconds
    float stampClock;
    float exposureNow;  // what the picture is multiplied by
    float sunVisible;   // 0 hidden .. 1 in full view, smoothed
    float wipedRaw;
    float dive;         // 0..1: your eyes are under water
    float wetEyes;      // 1 there, and running off for a few seconds after
    float middle;       // 0..1: how much of the tracers the middle of the view shows (less while you move)
    float stillFor;     // seconds since the camera last moved or turned
    float trailLife;    // how many times longer tracers last: 1 .. tracerStill
    float fadeClock;
    float fadeStep;     // seconds of fading to do to the tracers this frame (0 on some)
    vec4 sunDirW, moonDirW, lightDirW;  // in the world
    vec4 skyAll;        // the mean light of the whole sky
    vec4 skySide[5];    // and seen from +x -x +y +z -z
    // the mood of the place you are in (lib/vibes.glsl), as it blends from one to the next
    vec4 vibe[7];
    vec4 vibeWind;      // how far the mist and the lights in it have drifted, blocks; w: how high the ground lies here
    vec4 vibeSelf;      // which place, seconds in it
    vec4 vibeNext[7];   // half way there: vibe follows this, and this follows the place
    // the potion effects on you (lib/effectlist.glsl)
    vec4 fxMuch[10];    // how strong each one is, 0..1, as it comes on and wears off
    vec4 fx[7];         // what they do together
    vec4 fxSlot[2];     // the two whose patterns show: which, how strong, how far it has moved
    vec4 fxLayer[8];    // and what those look like (four rows of the table each)
    vec4 fxWave[5];     // five kinds of waviness: how much, how far it has run
    vec4 fxMore;        // x: how fast you are moving (0..1); y: splash, 1 as your eyes go under water, running off for a few seconds
    vec4 portalHue[3];  // the colours inside a nether portal here: two that take turns, and an accent. [1].a: how much they recolour its texture
};
#define sunDirection (sunDirW.xyz)
#define moonDirection (moonDirW.xyz)
#define lightDirection (lightDirW.xyz)
#define sunHeight (sunDirW.y)
#define vibeInk (vibe[0].rgb)      // the two colours its patterns lean to, and how far
#define vibeDye (vibe[0].a)
#define vibeInk2 (vibe[1].rgb)
#define vibeGeo (vibe[1].a)        // 0: starfish .. 1: geometric
#define vibeMist (vibe[2].rgb)
#define vibeThick (vibe[2].a)      // its fog, per block
#define vibeLow (vibe[3].x)        // 1 / how high that reaches above the sea
#define vibeGlow (vibe[3].y)       // the fog's own light
#define vibeShimmer (vibe[3].z)
#define vibeAurora (vibe[3].w)
#define vibeWarp (vibe[4].x * fxWarp)       // how strongly the world breathes, how fast tracers change colour, how the view melts, how patterns show
#define vibeTrail (vibe[4].y)
#define vibeMelt (vibe[4].z * fxMelt)
#define vibePattern (vibe[4].w * (1.0 + fxPattern))
#define vibeMote (vec4(mix(vibe[5].rgb, fxInk, fxMotes / (fxMotes + vibe[5].a + 0.05)), vibe[5].a + fxMotes))         // the little lights: colour, how many
#define vibeSpeed (vibe[6].w * exp2(fxSpeed))
#include "/lib/effectlist.glsl"
#define effectOf(i) (fxMuch[(i) / 4][(i) % 4])
#define fxInk (fx[0].rgb)          // their two colours, and how much of them
#define fxDye (fx[0].a)
#define fxInk2 (fx[1].rgb)
#define fxSat (fx[2].x)            // each of these is 0 without any effect (the two marked: 1)
#define fxContrast (fx[2].y)
#define fxLight (fx[2].z)
#define fxSharp (fx[2].w)
#define fxBlur (fx[3].x)
#define fxDouble (fx[3].y)
#define fxWarp (1.0 + fx[3].z)     // 1
#define fxMelt (1.0 + fx[3].w)     // 1
#define fxTrail (fx[4].x)
#define fxSpeed (fx[4].y)
#define fxFringe (fx[4].z)
#define fxClose (fx[4].w)
#define fxStretch (fx[5].x)
#define fxSwell (fxMotes)
#define fxSway (fx[5].z)
#define fxBloom (fx[5].w)
#define fxAura (fx[6].x)
#define fxMotes (fx[6].y)
#define fxLift (fx[6].z)
#define fxPattern (fx[6].w)
#define fxPace (fxMore.x)
#define splash (fxMore.y)
// 1: no effects at all (Lighting only), so that fog and colours look like weather. 0: from the Subtle look up
#define natural (1.0 - smoothstep(0.0, 0.3, acid))

// where every frame moves the picture by a part of a pixel (for TAA), in uv
vec2 jitterAt(int n) {
#ifdef TAA
    const vec2 h[8] = vec2[8](vec2(.5, .333), vec2(.25, .667), vec2(.75, .111), vec2(.125, .444),
                              vec2(.625, .778), vec2(.375, .222), vec2(.875, .556), vec2(.0625, .889));
    return (h[n % 8] - 0.5) / vec2(viewWidth, viewHeight);
#else
    return vec2(0.0);
#endif
}
#define jitter jitterAt(frameCounter)

float luminance(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }
vec3 toLinear(vec3 c) { return mix(c / 12.92, pow((c + 0.055) / 1.055, vec3(2.4)), step(0.04045, c)); }

// noise: the 256 x 256 random texture, one texel to a unit
vec4 noiseAt(vec2 p) { return textureLod(noisetex, p / 256.0, 0.0); }
float smoothNoise(vec2 p) {
    vec2 i = floor(p), f = p - i;
    return noiseAt(i + f * f * (3.0 - 2.0 * f) + 0.5).r;
}
// (the hashes: after Dave Hoskins' hash without sine)
float randomOf(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}
vec3 hash3Of(vec3 p) {
    p = fract(p * vec3(0.1031, 0.1030, 0.0973));
    p += dot(p, p.yxz + 33.33);
    return fract((p.xxy + p.yxx) * p.zyx);
}
#ifdef FSH
// one random number per pixel ("interleaved gradient noise"); with TAA another each frame
// (Jorge Jimenez' interleaved gradient noise)
float pixelNoise() {
    float n = fract(52.9829189 * fract(dot(gl_FragCoord.xy, vec2(0.06711056, 0.00583715))));
#ifdef TAA
    n = fract(n + float(frameCounter % 64) * 0.618034);
#endif
    return n;
}
#endif
vec2 squareUv(vec2 uv) { return vec2(uv.x * viewWidth / viewHeight, uv.y); }
