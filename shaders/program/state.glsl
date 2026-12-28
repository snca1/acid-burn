// program/state.glsl (compute 1): the pack's state, once at the start of each frame
// (lib/uniforms.glsl, "State"; from the [values] of MXB Acid's pack.ini).
#define STATE_ACCESS
#define EFFECT_TABLE
#include "/lib/uniforms.glsl"
#include "/lib/vibes.glsl"
layout(local_size_x = 1) in;
const ivec3 workGroups = ivec3(1, 1, 1);
float follow(float now, float to, float up, float down, float dt) { return mix(now, to, 1.0 - exp(-dt / (to > now ? up : down))); }
// the potion effects on you: their levels come from the companion mod (Shader Potion Effects); without it Iris only knows about four
uniform vec4 acidEffects0, acidEffects1, acidEffects2, acidEffects3, acidEffects4, acidEffects5, acidEffects6, acidEffects7, acidEffects8, acidEffects9;
uniform float acidEffectsMod;
uniform bool is_invisible;
void potions(float dt) {
    vec4 got[10] = vec4[10](acidEffects0, acidEffects1, acidEffects2, acidEffects3, acidEffects4, acidEffects5, acidEffects6, acidEffects7, acidEffects8, acidEffects9);
    vec4 sum[7], dye = vec4(0.0), dye2 = vec4(0.0);
    float left = 1.0, waves[5], runs[5];
    for (int i = 0; i < 7; ++i) sum[i] = vec4(0.0);
    for (int i = 0; i < 5; ++i) { waves[i] = 0.0; runs[i] = 0.0; }
    int first = -1, second = -1;  // the two strongest
    for (int i = 0; i < 40; ++i) {
        float level = max(got[i / 4][i % 4], 0.0);
        if (acidEffectsMod < 0.5) level = i == FX_NIGHT_VISION ? float(nightVision > 0.0) : i == FX_BLINDNESS ? float(blindness > 0.0) : i == FX_DARKNESS ? float(darknessFactor > 0.0) : i == FX_INVISIBILITY ? float(is_invisible) : 0.0;
        if (potionTry == i + 1) level = float(potionTryLevel);
        bool bad = i >= FX_FIRST_BAD && i != FX_OTHER_GOOD;
        // I: 45 %, II: 70 %, III: 83 %, IV: 91 % ...
        float to = (1.0 - pow(0.55, level)) * potionEffects * (bad ? potionBad : potionGood), now_ = fxMuch[i / 4][i % 4];
        if (!(now_ >= 0.0)) now_ = 0.0;
        now_ = follow(now_, to, 0.7, 1.0, dt);
        if (now_ < 0.002 && to <= 0.0) now_ = 0.0;
        fxMuch[i / 4][i % 4] = now_;
        if (now_ <= 0.0) continue;
        int row = i * FX_ROWS;
        vec4 ink = effectTable[row], wave = effectTable[row + 9];
        dye += vec4(ink.rgb, 1.0) * ink.a * now_;
        dye2 += vec4(effectTable[row + 1].rgb, 1.0) * ink.a * now_;
        left *= max(1.0 - ink.a * now_, 0.0);
        for (int j = 2; j < 7; ++j) sum[j] += effectTable[row + j] * now_;
        // (which way it goes: as the stronger ones have it)
        int kind = int(wave.x);
        waves[kind] += wave.y * now_; runs[kind] += wave.y * now_ * wave.z;
        if (to > 0.0) {
            if (first < 0 || now_ > fxMuch[first / 4][first % 4]) { second = first; first = i; }
            else if (second < 0 || now_ > fxMuch[second / 4][second % 4]) second = i;
        }
    }
    // (many at once: they add up, but you can always still play)
    fx[0] = vec4(dye.a > 0.0 ? dye.rgb / dye.a : fx[0].rgb, min(1.0 - left, 0.6));
    fx[1] = vec4(dye.a > 0.0 ? dye2.rgb / dye2.a : fx[1].rgb, 0.0);
    fx[2] = clamp(sum[2], vec4(-0.9, -0.4, -0.7, -1.0), vec4(1.2, 0.5, 0.4, 1.5));
    fx[3] = clamp(sum[3], vec4(0.0, 0.0, -0.8, -0.8), vec4(0.7, 1.0, 2.2, 2.6));
    fx[4] = clamp(sum[4], vec4(0.0, -1.3, 0.0, -1.0), vec4(3.0, 1.2, 3.0, 1.0));
    fx[5] = clamp(sum[5], vec4(0.0), vec4(1.0));
    fx[6] = clamp(sum[6], vec4(0.0, 0.0, -2.0, 0.0), vec4(3.0, 1.2, 3.0, 1.5));
    for (int i = 0; i < 5; ++i) {
        float run = waves[i] > 0.0 ? runs[i] / waves[i] : 0.0;
        if (!(abs(fxWave[i].y) < 1e5)) fxWave[i].y = 0.0;
        fxWave[i] = vec4(min(waves[i], 1.8), fxWave[i].y + run * dt * acidSpeed, 0.0, 0.0);
    }
    // two patterns show at a time, those of the two strongest. One that has to make room sinks away first
    for (int s = 0; s < 2; ++s) {
        int is = int(fxSlot[s].x) - 1, other = int(fxSlot[1 - s].x) - 1;  // (0: none)
        bool stays = is >= 0 && (is == first || is == second);
        if (!stays && (is < 0 || fxSlot[s].y < 0.01)) {
            is = first != other ? first : second;
            if (is == other) is = -1;
            fxSlot[s] = vec4(float(is + 1), 0.0, 0.0, 0.0);
            stays = is >= 0;
        }
        if (is < 0) { fxSlot[s] = vec4(0.0); continue; }
        fxSlot[s].y = follow(fxSlot[s].y, stays ? fxMuch[is / 4][is % 4] * potionPatterns : 0.0, 0.8, 0.6, dt);
        for (int j = 0; j < 4; ++j) fxLayer[s * 4 + j] = effectTable[is * FX_ROWS + (j < 2 ? j : j + 5)];
        float gone = fxSlot[s].z + fxLayer[s * 4 + 3].x * dt * acidSpeed;
        fxSlot[s].z = fxLayer[s * 4 + 2].x > 0.5 ? fract(gone) : gone;  // (the bands repeat after 1)
    }
    float pace = length(cameraPosition - previousCameraPosition) / max(dt, 1e-3);
    fxMore.x = !(fxMore.x >= 0.0) || pace > 200.0 ? 0.0 : follow(fxMore.x, clamp(pace / 9.0, 0.0, 1.0), 0.3, 0.4, dt);
}
// the colours inside nether portals, for each kind of place in the Nether; purple everywhere else
void portalColours(int here, float dt) {
    vec3 a = vec3(0.42, 0.05, 1.00), b = vec3(0.80, 0.08, 0.82), c = vec3(1.00, 0.05, 0.10);   // purple, pink; red
#ifdef DIM_NETHER
    a = vec3(1.00, 0.06, 0.02); b = vec3(1.00, 0.24, 0.01); c = vec3(1.00, 0.72, 0.15);         // wastes: red, orange; gold
    if (here == V_SOUL) { a = vec3(0.04, 0.24, 1.00); b = vec3(0.02, 0.80, 0.72); c = vec3(0.65, 0.95, 1.00); }     // blue, teal; ice
    if (here == V_CRIMSON) { a = vec3(1.00, 0.03, 0.05); b = vec3(0.36, 0.01, 0.09); c = vec3(0.08, 0.30, 1.00); }  // red, burgundy; blue
    if (here == V_WARPED) { a = vec3(0.03, 0.30, 1.00); b = vec3(0.48, 0.06, 1.00); c = vec3(1.00, 0.40, 0.03); }   // blue, purple; orange
    if (here == V_BASALT) { a = vec3(0.34, 0.30, 0.46); b = vec3(0.13, 0.12, 0.17); c = vec3(1.00, 0.25, 0.03); }   // ash, charcoal; lava
#endif
    float nether = 0.0;
#ifdef DIM_NETHER
    nether = 1.0;
#endif
    float k = portalHue[0].a > 0.5 ? 1.0 - exp(-dt * 1.2) : 1.0;
    portalHue[0] = vec4(mix(portalHue[0].rgb, a, k), 1.0);
    portalHue[1] = vec4(mix(portalHue[1].rgb, b, k), nether);
    portalHue[2] = vec4(mix(portalHue[2].rgb, c, k), 1.0);
}
void main() {
    float dt = clamp(frameTime, 0.0, 0.1);
    if (!(flow >= 0.0) || flow > 1e6) flow = 0.0;

    potions(dt);
    // --- the mood of the place: it comes over you slowly, and grows the longer you stay
    int here = vibeHere();
    portalColours(here, dt);
    if (int(vibeSelf.x) != here || !(vibeSelf.y >= 0.0)) {
        vibeSelf.xy = vec2(float(here), 0.0);
    }
    vibeSelf.y = min(vibeSelf.y + dt, 1e5);
    float settled = biomeVibes * (0.75 + 0.25 * smoothstep(0.0, 90.0, vibeSelf.y)), lively = clamp(acid * 1.6, 0.0, 1.0);
    // strong: what is part of the effects (how things move, patterns). calm: colours, fog and little lights, which a place
    // has without any effects too (Lighting only)
    float strong = settled * lively, calm = settled * max(lively, mix(0.85, 0.5, smoothstep(0.0, 0.35, acid)));
#ifdef DIM_OVERWORLD
    // (caves have no biome of their own, mostly: under ground, out of the light)
    float cave = smoothstep(56.0, 40.0, cameraPosition.y) * smoothstep(0.35, 0.0, float(eyeBrightnessSmooth.y) / 240.0);
    if (here == V_LUSH || here == V_DRIP || here == V_DEEP || here == V_SULFUR || here == V_CAVE) cave = 0.0;
#else
    float cave = 0.0;
#endif
    // never quite the same twice: its colours, mist and lights come and go over a few minutes
    float slow = vibeSelf.y * 0.045, tide = (sin(slow) * 0.6 + sin(slow * 0.43 + 1.7) * 0.4) * mix(0.4, 1.0, lively);
    float ease_ = 1.0 - exp(-dt * 5.0 / vibeTime);
    if (!(vibe[4].x > 0.0)) ease_ = 1.0;  // (the very first frame)
    vec4 now[7];
    for (int i = 0; i < 7; ++i) now[i] = mix(vibeTable[here * 7 + i], vibeTable[V_CAVE * 7 + i], cave);
    vec3 other = now[1].rgb;
    now[1].rgb = mix(now[1].rgb, now[0].rgb, max(-tide, 0.0) * 0.45);
    now[0].rgb = mix(now[0].rgb, other, max(tide, 0.0) * 0.45);
    now[0].a = clamp(now[0].a * biomeColours * calm, 0.0, 0.95);
    now[1].a = clamp((now[1].a + 0.22 * tide) * strong, 0.0, 1.0);
    // (without the effects its mist is only a tint of what the light gives it)
#ifdef DIM_NETHER
    now[2].rgb = mix(now[2].rgb, vec3(luminance(now[2].rgb)), 0.20 * natural);
#else
    now[2].rgb = mix(now[2].rgb, vec3(luminance(now[2].rgb)), 0.38 * natural);
    now[0].a *= 1.0 - 0.25 * natural;
#endif
    now[2].a *= biomeFog * calm * (1.0 + 0.45 * tide);
    now[3].y *= biomeFog * calm;
    now[3].zw *= vec2(strong, calm * auroras);
    now[4] = max(mix(vec4(1.0), now[4], strong), 0.2);
    now[5].a = clamp(now[5].a * floatingLights * calm * (0.85 + 0.25 * tide), 0.0, 1.5);
    now[6].w = max(mix(1.0, now[6].w, strong), 0.25);
    // (one after the other: it sets in gently, and settles gently)
    for (int i = 0; i < 7; ++i) {
        vibeNext[i] = mix(vibeNext[i], now[i], ease_);
        vibe[i] = mix(vibe[i], vibeNext[i], ease_);
    }
    if (any(isnan(vibeWind))) vibeWind = vec4(0.0);
    vibeWind.xyz += (vibe[6].xyz + vec3(0.0, fxLift * 1.2, 0.0)) * dt * acidSpeed;
    // (low mist lies on the land you are on, not at one height in the whole world: it follows you slowly)
    vibeWind.w = !(vibeWind.w > -1000.0) || abs(vibeWind.w - cameraPosition.y) > 60.0 ? cameraPosition.y - 1.6 : follow(vibeWind.w, cameraPosition.y - 1.6, 4.0, 4.0, dt);

    flow += dt * acidSpeed * vibeSpeed;

    dive = follow(dive >= 0.0 ? dive : 0.0, isEyeInWater == 1 ? 1.0 : 0.0, 0.30, 0.18, dt);
    if (dive < 0.002) dive = 0.0;
    // (going in: wetEyes is 1 there, and below it from the first frame out of the water)
    splash = isEyeInWater == 1 && wetEyes < 1.0 ? 1.0 : clamp(splash - dt / 2.8, 0.0, 1.0);
    wetEyes = isEyeInWater == 1 ? 1.0 : clamp(wetEyes - dt / 2.8, 0.0, 1.0);

    // falling, gliding: not a jump, and not hovering
    float down = (previousCameraPosition.y - cameraPosition.y) / max(dt, 1e-3);
    bool falls = !is_on_ground && isEyeInWater == 0 && down > 3.0 && down < 200.0;
    fallTime = falls ? min(fallTime + dt, 10.0) : max(fallTime - dt * 6.0, 0.0);
    airLift = follow(airLift, clamp((fallTime - 0.25) * 1.5, 0.0, 1.0), 0.15, 1.2, dt);
    jolt = follow(jolt, is_hurt ? 1.0 : 0.0, 0.04, 0.45, dt);

    // (health is below 0 where there is none: creative, spectator)
    bool dead = currentPlayerHealth >= 0.0 && currentPlayerHealth < 0.001;
    immortal = dead && deathEffect == deathEffect_immortal ? 1.0 : 0.0;
    wipedRaw = follow(wipedRaw, immortal, 0.001, 0.4, dt);
    wiped = (1.0 - immortal) * wipedRaw;
    float weak = currentPlayerHealth >= 0.0 ? 1.0 - smoothstep(0.10, 0.45, currentPlayerHealth) : 0.0;

    intensity = acid * (1.0 - surge * 0.4 * (0.5 + 0.5 * sin(flow * 0.19) * cos(flow * 0.071)))
        * (1.0 + airBoost * airLift) * (1.0 + healthBoost * weak);
    breath = sin(flow * 0.9 + 0.5 * sin(flow * 0.9));

    stampClock += dt * float(immortal > 0.5 ? deathRate : tracerRate);
    stamp = stampClock >= 1.0 ? 1.0 : 0.0;
    stampClock = fract(stampClock);

    // tracers last longer while the camera stands still. (a slow turn of the mouse doesn't show in
    // every frame, so it has to rest a moment first; the first move ends it at once)
    mat3 turned = mat3(gbufferModelView) - mat3(gbufferPreviousModelView);
    float moved = length(cameraPosition - previousCameraPosition);
    float turn = max(length(turned[0]), max(length(turned[1]), length(turned[2])));
    stillFor = moved > 1e-4 || turn > 2e-5 ? 0.0 : min(stillFor + dt, 10.0);
    trailLife = stillFor < 0.15 ? 1.0 : follow(clamp(trailLife, 1.0, tracerStill), tracerStill, 0.25, 0.25, dt);
    middle = follow(clamp(middle, 0.0, 1.0), smoothstep(0.1, 0.8, stillFor), 0.5, 0.35, dt);
    // (fading goes in steps: what a single frame takes off can be less than colortex6 can hold, and
    // then nothing would ever fade)
    fadeClock += dt / min(trailLife * exp2(fxTrail), max(tracerStill, 30.0));
    fadeStep = fadeClock >= 1.0 / 120.0 ? fadeClock : 0.0;
    if (fadeStep > 0.0) fadeClock = 0.0;

    mat3 out_ = mat3(gbufferModelViewInverse);
    sunDirW = vec4(normalize(out_ * sunPosition), 0.0);
    moonDirW = vec4(normalize(out_ * moonPosition), 0.0);
    lightDirW = vec4(normalize(out_ * shadowLightPosition), 0.0);
}
