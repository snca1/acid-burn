// lib/settings.glsl: every setting of the pack, with its default and its choices
#define lookPreset 1 // [0 1 2 3 4 5 6]
#define acid 1.0 // [0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0 1.05 1.1 1.15 1.2 1.25 1.3 1.35 1.4 1.45 1.5 1.55 1.6 1.65 1.7 1.75 1.8 1.85 1.9 1.95 2.0]
#define surge 0.5 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define acidSpeed 1.0 // [0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0 2.1 2.2 2.3 2.4 2.5 2.6 2.7 2.8 2.9 3.0]
#define airBoost 0.6 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5]
#define healthBoost 0.5 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define patternStyle 0 // [0 1 2 3]
#define groundPattern 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define skyPattern 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define mobPattern 0.35 // [0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0]
#define handPattern 0.2 // [0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0]
#define littlePatterns 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define patternSize 1.0 // [0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0 2.1 2.2 2.3 2.4 2.5 2.6 2.7 2.8 2.9 3.0]
#define patternGlow 1.0 // [0.0 0.25 0.5 0.75 1.0 1.25 1.5 1.75 2.0 2.25 2.5 2.75 3.0 3.25 3.5 3.75 4.0]
#define worldBreath 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define textureBreath 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define plantBreath 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define groundBreath 0.5 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define screenMelt 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define biomeVibes 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5]
#define biomeColours 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5]
#define biomeFog 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0 2.1 2.2 2.3 2.4 2.5 2.6 2.7 2.8 2.9 3.0]
#define floatingLights 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define auroras 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define vibeTime 8.0 // [2.0 4.0 6.0 8.0 12.0 20.0 30.0]
#define PORTAL_FRACTAL
#define portalDrift 0.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0 2.1 2.2 2.3 2.4 2.5 2.6 2.7 2.8 2.9 3.0]
#define portalDepth 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0 2.1 2.2 2.3 2.4 2.5]
#define portalClear 0.7 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define portalBend 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0 2.1 2.2 2.3 2.4 2.5 2.6 2.7 2.8 2.9 3.0]
#define portalWave 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define portalGlow 1.0 // [0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0 2.1 2.2 2.3 2.4 2.5 2.6 2.7 2.8 2.9 3.0]
#define potionEffects 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define potionGood 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5]
#define potionBad 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5]
#define potionPatterns 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define potionTry 0 // [0 1 2 3 4 5 6 7 8 9 10 11 12 13 14 15 16 17 18 19 20 21 22 23 24 25 26 27 28 29 30 31 32 33 34 35 36 37 38]
#define potionTryLevel 1 // [1 2 3 4 5]
#define tracers 0.8 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define tracerRate 15 // [2 4 6 8 10 12 15 20 25 30]
#define tracerFade 0.37 // [0.1 0.2 0.3 0.37 0.5 0.75 0.94 1.25 1.5 2.0 3.0]
#define tracerStill 10.0 // [1.0 2.0 3.0 4.0 5.0 6.0 7.0 8.0 9.0 10.0 11.0 12.0 13.0 14.0 15.0 16.0 17.0 18.0 19.0 20.0]
#define tracerFilter 3 // [0 1 2 3 4]
#define tracerThreshold 0.35 // [0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0 1.05 1.1 1.15 1.2 1.25 1.3 1.35 1.4 1.45 1.5 1.55 1.6 1.65 1.7 1.75 1.8 1.85 1.9 1.95 2.0]
#define tracerLow 0.12 // [0.0 0.02 0.04 0.06 0.08 0.1 0.12 0.14 0.16 0.18 0.2 0.22 0.24 0.26 0.28 0.3 0.32 0.34 0.36 0.38 0.4 0.42 0.44 0.46 0.48 0.5 0.52 0.54 0.56 0.58 0.6 0.62 0.64 0.66 0.68 0.7 0.72 0.74 0.76 0.78 0.8 0.82 0.84 0.86 0.88 0.9 0.92 0.94 0.96 0.98 1.0]
#define tracerEdge 0.35 // [0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0]
#define tracerBlend 0 // [0 1 2]
#define tracerSolid 0.5 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define tracerTint 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0 2.1 2.2 2.3 2.4 2.5]
#define tracerLook 0 // [0 1 2 3 4]
#define tracerMove 0 // [0 1 2 3 4 5]
#define tracerMoveSpeed 1.0 // [0.2 0.4 0.6 0.8 1.0 1.2 1.4 1.6 1.8 2.0 2.2 2.4 2.6 2.8 3.0 3.2 3.4 3.6 3.8 4.0]
#define tracerSplit 0.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define tracerGlow 1.0 // [0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0 2.1 2.2 2.3 2.4 2.5 2.6 2.7 2.8 2.9 3.0]
#define tracerSoft 0.5 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define TRACER_DETAIL
#define tracerColour 0.7 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define deathEffect 2 // [0 1 2]
#define deathRate 12 // [2 4 6 8 10 12 15 20 30]
#define deathStrength 1.0 // [0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define deathColour 0.8 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define hueDrift 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define colourBoost 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define fringes 0.6 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0 2.1 2.2 2.3 2.4 2.5 2.6 2.7 2.8 2.9 3.0]
#define rainbowShadows 0.8 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define aura 0.6 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define eyelids 0.5 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define oilFilm 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define fogColour 0.6 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define cloudColour 0.6 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5]
#define sunStrength 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0 2.1 2.2 2.3 2.4 2.5 2.6 2.7 2.8 2.9 3.0]
#define skyStrength 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0 2.1 2.2 2.3 2.4 2.5 2.6 2.7 2.8 2.9 3.0]
#define torchStrength 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0 2.1 2.2 2.3 2.4 2.5 2.6 2.7 2.8 2.9 3.0]
#define caveLight 1.0 // [0.0 0.25 0.5 0.75 1.0 1.25 1.5 1.75 2.0 2.25 2.5 2.75 3.0 3.25 3.5 3.75 4.0 4.25 4.5 4.75 5.0]
#define HAND_LIGHT
#define glowStrength 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0 2.1 2.2 2.3 2.4 2.5 2.6 2.7 2.8 2.9 3.0]
#define GLOWING_ORES
#define oreGlow 1.0 // [0.2 0.4 0.6 0.8 1.0 1.2 1.4 1.6 1.8 2.0 2.2 2.4 2.6 2.8 3.0]
#define cornerShading 1.2 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define CORNERS
#define cornerSamples 9 // [4 6 9 12 16]
#define bounceStrength 0.7 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define shine 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define blockLight 0 // [0 1 2]
#define lightDistance 64 // [32 48 64 96 128 192 256]
#define COLOURED_LIGHT
#define spreadReach 1.0 // [0.25 0.5 0.75 1.0 1.5 2.0 3.0 5.0]
#define spreadColour 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define rayLamps 127 // [1 2 3 4 6 8 12 16 24 32 127]
#define raySoftness 0.5 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define rayShadow 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define rayFill 0.2 // [0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6]
#define PROBE_SHADOWS
#define probeStrength 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0 2.1 2.2 2.3 2.4 2.5 2.6 2.7 2.8 2.9 3.0]
#define probeSun 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define probeGlow 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0 2.1 2.2 2.3 2.4 2.5 2.6 2.7 2.8 2.9 3.0]
#define probeRays 8 // [4 8 16 32]
#define probeReach 48 // [16 24 32 48 64]
#define probeSettle 0.7 // [0.2 0.4 0.7 1.0 1.5 2.5]
#define SHADOWS
#define ENTITY_SHADOWS
const int shadowMapResolution = 3072; // [1024 2048 3072 4096 6144 8192]
const float shadowDistance = 128.0; // [64.0 96.0 128.0 160.0 192.0 256.0]
#define shadowSamples 12 // [4 8 12 16 24 32]
#define shadowSoftness 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0 2.1 2.2 2.3 2.4 2.5 2.6 2.7 2.8 2.9 3.0]
const float sunPathRotation = -30.0; // [-60.0 -45.0 -30.0 -15.0 0.0 15.0 30.0 45.0 60.0]
#define REFLECTIONS
#define reflectionStrength 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define reflectionSteps 20 // [8 12 16 20 28 36 48]
#define puddles 0.7 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define puddleRipples 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define waterWaves 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define waterBreath 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define waterTwist 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
//#define RELIEF
#define reliefDepth 0.2 // [0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5]
#define waterMurk 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0 2.1 2.2 2.3 2.4 2.5 2.6 2.7 2.8 2.9 3.0]
#define waterWarp 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define waterFog 1.0 // [0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0 2.1 2.2 2.3 2.4 2.5 2.6 2.7 2.8 2.9 3.0]
#define waterRays 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0 2.1 2.2 2.3 2.4 2.5 2.6 2.7 2.8 2.9 3.0]
#define causticStrength 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define cloudAmount 0.45 // [0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0]
#define cloudLife 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define CLOUD_SHADOWS
#define cloudShade 0.7 // [0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define cloudScale 2 // [2 3 4]
#define cloudSteps 28 // [8 12 16 20 24 28 36 48 64]
#define cloudSpeed 1.0 // [0.0 0.5 1.0 1.5 2.0 2.5 3.0 3.5 4.0 4.5 5.0 5.5 6.0 6.5 7.0 7.5 8.0]
#define haze 0.35 // [0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0]
#define fogAmount 0.2 // [0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0]
#define fogHeight 20.0 // [5.0 10.0 15.0 20.0 30.0 40.0 60.0]
#define sunRays 0.4 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define fogScale 2 // [2 3 4]
#define fogSteps 12 // [4 6 8 10 12 16 24 32]
#define halo 0.6 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define TAA
//#define FAST_TAA
#define fringeSamples 7 // [3 5 7 9 13]
#define blurSamples 20 // [8 12 20 28]
#define sharpness 0.3 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define autoExposure 0.6 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define eyeAdapt 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5]
#define adaptSpeed 1.0 // [0.2 0.4 0.6 0.8 1.0 1.2 1.4 1.6 1.8 2.0 2.2 2.4 2.6 2.8 3.0 3.2 3.4 3.6 3.8 4.0]
#define highlightSoft 1.0 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define exposureBias 0.0 // [-3.0 -2.75 -2.5 -2.25 -2.0 -1.75 -1.5 -1.25 -1.0 -0.75 -0.5 -0.25 0.0 0.25 0.5 0.75 1.0 1.25 1.5 1.75 2.0 2.25 2.5 2.75 3.0]
#define BLOOM
#define bloomStrength 0.6 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0]
#define bloomThreshold 0.9 // [0.0 0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5 1.6 1.7 1.8 1.9 2.0 2.1 2.2 2.3 2.4 2.5 2.6 2.7 2.8 2.9 3.0 3.1 3.2 3.3 3.4 3.5 3.6 3.7 3.8 3.9 4.0]
#define bloomSpread 0.7 // [0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9]
//#define MOTION_BLUR
#define motionBlurStrength 0.4 // [0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0 1.1 1.2 1.3 1.4 1.5]
//#define DEPTH_OF_FIELD
#define focusBlur 0.5 // [0.1 0.2 0.3 0.4 0.5 0.6 0.7 0.8 0.9 1.0]
#define vignette 0.25 // [0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0]
#define toneCurve 1 // [0 1 2]
#define saturation 1.05 // [0.0 0.05 0.1 0.15 0.2 0.25 0.3 0.35 0.4 0.45 0.5 0.55 0.6 0.65 0.7 0.75 0.8 0.85 0.9 0.95 1.0 1.05 1.1 1.15 1.2 1.25 1.3 1.35 1.4 1.45 1.5 1.55 1.6 1.65 1.7 1.75 1.8 1.85 1.9 1.95 2.0]
#define contrast 1.0 // [0.7 0.75 0.8 0.85 0.9 0.95 1.0 1.05 1.1 1.15 1.2 1.25 1.3 1.35 1.4]
#define whitePoint 6500 // [3500 4000 4500 5000 5500 6000 6500 7000 7500 8000 8500 9000 9500]
const float set_acid = float(acid);
#undef acid
const float set_bloomStrength = float(bloomStrength);
#undef bloomStrength
const float set_floatingLights = float(floatingLights);
#undef floatingLights
const float set_groundBreath = float(groundBreath);
#undef groundBreath
const float set_groundPattern = float(groundPattern);
#undef groundPattern
const float set_hueDrift = float(hueDrift);
#undef hueDrift
const float set_plantBreath = float(plantBreath);
#undef plantBreath
const float set_screenMelt = float(screenMelt);
#undef screenMelt
const float set_skyPattern = float(skyPattern);
#undef skyPattern
const float set_surge = float(surge);
#undef surge
const float set_textureBreath = float(textureBreath);
#undef textureBreath
const float set_tracerFade = float(tracerFade);
#undef tracerFade
const float set_tracerRate = float(tracerRate);
#undef tracerRate
const float set_tracers = float(tracers);
#undef tracers
const float set_worldBreath = float(worldBreath);
#undef worldBreath
#if lookPreset == 0
#define acid (set_acid * 0.0)
#define bloomStrength set_bloomStrength
#define floatingLights set_floatingLights
#define groundBreath set_groundBreath
#define groundPattern set_groundPattern
#define hueDrift set_hueDrift
#define plantBreath set_plantBreath
#define screenMelt set_screenMelt
#define skyPattern set_skyPattern
#define surge set_surge
#define textureBreath set_textureBreath
#define tracerFade set_tracerFade
#define tracerRate set_tracerRate
#define tracers set_tracers
#define worldBreath set_worldBreath
#elif lookPreset == 1
#define acid (set_acid * 0.35)
#define bloomStrength set_bloomStrength
#define floatingLights set_floatingLights
#define groundBreath set_groundBreath
#define groundPattern set_groundPattern
#define hueDrift set_hueDrift
#define plantBreath set_plantBreath
#define screenMelt set_screenMelt
#define skyPattern set_skyPattern
#define surge set_surge
#define textureBreath set_textureBreath
#define tracerFade set_tracerFade
#define tracerRate set_tracerRate
#define tracers set_tracers
#define worldBreath set_worldBreath
#elif lookPreset == 2
#define acid set_acid
#define bloomStrength set_bloomStrength
#define floatingLights set_floatingLights
#define groundBreath set_groundBreath
#define groundPattern set_groundPattern
#define hueDrift set_hueDrift
#define plantBreath set_plantBreath
#define screenMelt set_screenMelt
#define skyPattern set_skyPattern
#define surge set_surge
#define textureBreath set_textureBreath
#define tracerFade set_tracerFade
#define tracerRate set_tracerRate
#define tracers set_tracers
#define worldBreath set_worldBreath
#elif lookPreset == 3
#define acid (set_acid * 0.75)
#define bloomStrength (set_bloomStrength * 1.6)
#define floatingLights (set_floatingLights * 1.6)
#define groundBreath set_groundBreath
#define groundPattern (set_groundPattern * 0.6)
#define hueDrift (set_hueDrift * 1.4)
#define plantBreath set_plantBreath
#define screenMelt (set_screenMelt * 1.2)
#define skyPattern (set_skyPattern * 0.8)
#define surge set_surge
#define textureBreath set_textureBreath
#define tracerFade (set_tracerFade * 2.0)
#define tracerRate set_tracerRate
#define tracers set_tracers
#define worldBreath (set_worldBreath * 1.3)
#elif lookPreset == 4
#define acid (set_acid * 0.6)
#define bloomStrength set_bloomStrength
#define floatingLights set_floatingLights
#define groundBreath set_groundBreath
#define groundPattern set_groundPattern
#define hueDrift set_hueDrift
#define plantBreath set_plantBreath
#define screenMelt set_screenMelt
#define skyPattern set_skyPattern
#define surge set_surge
#define textureBreath set_textureBreath
#define tracerFade (set_tracerFade * 2.54)
#define tracerRate (set_tracerRate * 0.667)
#define tracers (set_tracers * 1.25)
#define worldBreath set_worldBreath
#elif lookPreset == 5
#define acid (set_acid * 1.2)
#define bloomStrength set_bloomStrength
#define floatingLights set_floatingLights
#define groundBreath (set_groundBreath * 1.6)
#define groundPattern (set_groundPattern * 0.8)
#define hueDrift set_hueDrift
#define plantBreath (set_plantBreath * 1.5)
#define screenMelt (set_screenMelt * 1.9)
#define skyPattern set_skyPattern
#define surge set_surge
#define textureBreath (set_textureBreath * 1.6)
#define tracerFade set_tracerFade
#define tracerRate set_tracerRate
#define tracers set_tracers
#define worldBreath (set_worldBreath * 1.7)
#elif lookPreset == 6
#define acid (set_acid * 1.8)
#define bloomStrength set_bloomStrength
#define floatingLights set_floatingLights
#define groundBreath set_groundBreath
#define groundPattern (set_groundPattern * 1.4)
#define hueDrift set_hueDrift
#define plantBreath set_plantBreath
#define screenMelt set_screenMelt
#define skyPattern (set_skyPattern * 1.4)
#define surge (set_surge * 1.6)
#define textureBreath set_textureBreath
#define tracerFade (set_tracerFade * 2.03)
#define tracerRate set_tracerRate
#define tracers set_tracers
#define worldBreath set_worldBreath
#endif
// the box of voxels (lib/voxel.glsl), by lightDistance
#if lightDistance == 32
#define BOX_SIZE ivec3(64, 64, 64)
#define BOX_FAR 32.0
#define LIST_MOST 127
#define PROBE_TURNS 1
#define SPREAD_TURNS 1
#define SPREAD_GROUPS ivec3(8, 8, 8)
#define FOUND_GROUPS ivec3(9, 9, 9)
#define LIST_GROUPS ivec3(4, 4, 4)
#define PROBE_GROUPS ivec3(8, 8, 8)
#elif lightDistance == 48
#define BOX_SIZE ivec3(96, 64, 96)
#define BOX_FAR 48.0
#define LIST_MOST 127
#define PROBE_TURNS 1
#define SPREAD_TURNS 1
#define SPREAD_GROUPS ivec3(12, 8, 12)
#define FOUND_GROUPS ivec3(13, 9, 13)
#define LIST_GROUPS ivec3(6, 4, 6)
#define PROBE_GROUPS ivec3(12, 8, 12)
#elif lightDistance == 64
#define BOX_SIZE ivec3(128, 64, 128)
#define BOX_FAR 64.0
#define LIST_MOST 127
#define PROBE_TURNS 1
#define SPREAD_TURNS 1
#define SPREAD_GROUPS ivec3(16, 8, 16)
#define FOUND_GROUPS ivec3(17, 9, 17)
#define LIST_GROUPS ivec3(8, 4, 8)
#define PROBE_GROUPS ivec3(16, 8, 16)
#elif lightDistance == 96
#define BOX_SIZE ivec3(192, 96, 192)
#define BOX_FAR 96.0
#define LIST_MOST 127
#define PROBE_TURNS 4
#define SPREAD_TURNS 2
#define SPREAD_GROUPS ivec3(24, 12, 24)
#define FOUND_GROUPS ivec3(25, 13, 25)
#define LIST_GROUPS ivec3(12, 6, 12)
#define PROBE_GROUPS ivec3(24, 12, 24)
#elif lightDistance == 128
#define BOX_SIZE ivec3(256, 128, 256)
#define BOX_FAR 128.0
#define LIST_MOST 63
#define PROBE_TURNS 8
#define SPREAD_TURNS 4
#define SPREAD_GROUPS ivec3(32, 16, 32)
#define FOUND_GROUPS ivec3(33, 17, 33)
#define LIST_GROUPS ivec3(16, 8, 16)
#define PROBE_GROUPS ivec3(32, 16, 32)
#elif lightDistance == 192
#define BOX_SIZE ivec3(384, 128, 384)
#define BOX_FAR 192.0
#define LIST_MOST 63
#define PROBE_TURNS 12
#define SPREAD_TURNS 8
#define SPREAD_GROUPS ivec3(48, 16, 48)
#define FOUND_GROUPS ivec3(49, 17, 49)
#define LIST_GROUPS ivec3(24, 8, 24)
#define PROBE_GROUPS ivec3(48, 16, 48)
#elif lightDistance == 256
#define BOX_SIZE ivec3(512, 128, 512)
#define BOX_FAR 256.0
#define LIST_MOST 63
#define PROBE_TURNS 16
#define SPREAD_TURNS 8
#define SPREAD_GROUPS ivec3(64, 16, 64)
#define FOUND_GROUPS ivec3(65, 17, 65)
#define LIST_GROUPS ivec3(32, 8, 32)
#define PROBE_GROUPS ivec3(64, 16, 64)
#endif
#ifdef PORTAL_FRACTAL
#endif
#ifdef TRACER_DETAIL
#endif
#ifdef HAND_LIGHT
#endif
#ifdef GLOWING_ORES
#endif
#ifdef CORNERS
#endif
#ifdef COLOURED_LIGHT
#endif
#ifdef PROBE_SHADOWS
#endif
#ifdef SHADOWS
#endif
#ifdef ENTITY_SHADOWS
#endif
#ifdef REFLECTIONS
#endif
#ifdef RELIEF
#endif
#ifdef CLOUD_SHADOWS
#endif
#ifdef TAA
#endif
#ifdef FAST_TAA
#endif
#ifdef BLOOM
#endif
#ifdef MOTION_BLUR
#endif
#ifdef DEPTH_OF_FIELD
#endif
