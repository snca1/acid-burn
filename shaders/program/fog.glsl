// program/fog.glsl -> colortex10, half size (from MXB Acid's air/fog.glsl): fog and the light in it.
// The air in front of each surface is walked in steps: how thick the fog is there, whether the sun
// reaches that point, what the lamps nearby add, and what is left of it on its way to you.
// Under water: the sun's shafts, coming down from the surface in the colours of the oil on it, through
// clouds of murk that drift and fold in the current.
#include "/lib/uniforms.glsl"
#include "/lib/pass.glsl"
#ifdef FSH
#include "/lib/space.glsl"
#include "/lib/hyper.glsl"
#include "/lib/sky.glsl"
#include "/lib/shadow.glsl"
#define READS_FLOOD
#include "/lib/voxel.glsl"
/* RENDERTARGETS: 10 */
layout(location = 0) out vec4 outFog;
// Little lights adrift in the air: pollen, fireflies, spores, snow, embers, whatever the place has. The
// air is cut into cells that drift with the mist, some with a light in it, and the ray goes from cell
// to cell. (each stays well inside its own, so none is ever cut off)
// (mote: their colour, how many; wind: how far they have drifted; wide: how big one is)
vec3 motesAlong(vec3 dir, float dist, vec4 mote, vec3 wind, float size, float wide) {
    if (mote.a <= 0.005) return vec3(0.0);
    const float most = 26.0;
    vec3 from = (cameraPosition - wind) / size, cell = floor(from), sum = vec3(0.0);
    vec3 d = vec3(abs(dir.x) < 1e-5 ? 1e-5 : dir.x, abs(dir.y) < 1e-5 ? 1e-5 : dir.y, abs(dir.z) < 1e-5 ? 1e-5 : dir.z);
    vec3 way = sign(d), each = abs(1.0 / d), next = (cell + max(way, 0.0) - from) / d;
    float reach = min(dist, most) / size, pixel = 4.0 / (gbufferProjection[1][1] * viewHeight), t = 0.0;
    for (int i = 0; i < 26 && t < reach; ++i) {
        vec3 h = hash3Of(cell);
        float on = smoothstep(h.x, h.x + 0.12, mote.a * 0.42);
        if (on > 0.0) {
            vec3 to = cell + 0.5 + 0.26 * sin(flow * (0.35 + 0.5 * h.yzx) + h.zxy * 40.0) - from;
            float along = dot(to, dir), far_ = along * size;
            if (along > 0.0 && along < reach) {
                float off = max(dot(to, to) - along * along, 0.0), seen = max(wide, far_ * pixel) / size;
                float shape = exp(-off / (seen * seen)) * (wide * wide) / (seen * seen * size * size) + 0.05 * exp(-off / 0.0055);
                float beat = 0.35 + 0.65 * smoothstep(-0.5, 0.9, sin(flow * (0.6 + h.y) + h.z * 60.0));
                sum += mix(mote.rgb, rainbow(h.y + flow * 0.04), 0.25 * min(intensity * 3.0, 1.0)) * shape * beat * on
                    * smoothstep(0.8, 2.5, far_) * (1.0 - smoothstep(most * 0.6, most, far_));
            }
        }
        vec3 s = step(next, min(next.yzx, next.zxy));
        t = min(next.x, min(next.y, next.z));
        cell += s * way; next += s * each;
    }
    return sum * (0.16 + 1.6 * luminance(skyLight()) * eyeOpen());
}
vec4 shaftsAlong(vec3 dir, float dist) {
    const float most = 48.0;
    int steps = fogSteps * 2;
    vec3 fogged = vec3(0.0);
    float reach = min(dist, most), start = pixelNoise(), last = 0.0, c = dot(dir, sunUnderWater());
    // (strongest looking up toward the sun, but there from every side)
    // the murk's own light: the water's blue green, leaning to the place, with the oil's colours folded into it
    float clean = 1.0 - 0.7 * min(2.0 * max(effectOf(FX_WATER_BREATHING), effectOf(FX_CONDUIT_POWER)), 1.0), murk = waterMurk * clean, through = 1.0;
    vec3 glow = mix(vec3(0.020, 0.088, 0.100), vibeMist * 0.085 / max(luminance(vibeMist), 0.1), 0.25 * vibeDye)
        * ((lightColor() * 0.4 + skyLight()) * (0.12 + 0.88 * eyeOpen()) + 0.035);
    float oily = clamp(oilFilm * intensity * 0.62, 0.0, 0.9);
    vec3 sum = vec3(0.0), lamps = vec3(0.0), direct = lightColor() * (phaseOf(c, 0.6) * 0.55 + 0.075) * waterRays * 0.075;
    for (int i = 0; i < steps; ++i) {
        float f = (float(i) + start) / float(steps), g = float(i + 1) / float(steps);
        float t = reach * f * sqrt(f), end = reach * g * sqrt(g), ds = end - last, deep;
        last = end;
        vec3 at = dir * t, place = at + cameraPosition, l = sunAt(at, deep);
        float dense = 0.5;
        if (murk > 0.0) {
            // (a current bends it, so that it hangs in folds and curls, not in puffs)
            vec3 q = place * vec3(0.060, 0.105, 0.060) + vec3(time * 0.013, -time * 0.008, time * 0.010);
            q += 0.75 * sin(q.zxy * 1.9 + flow * vec3(0.13, 0.09, 0.11)) + 0.30 * sin(q.yzx * 4.3 - flow * vec3(0.10, 0.15, 0.12));
            float bank = solidNoise(q) * 0.66 + solidNoise(q * 2.9 + 7.0) * 0.34;
            dense = smoothstep(0.38, 0.64, bank);
            // (thinner right in front of you, and thicker the deeper it lies)
            float thick = murk * (0.010 + 0.230 * dense * dense) * smoothstep(0.0, 5.0, t) * (1.0 + 0.5 * smoothstep(2.0, -22.0, at.y));
            float a = exp(-thick * ds);
            vec3 c2 = glow * mix(0.22, 1.25, smoothstep(-14.0, 13.0, at.y)) * (0.45 + 0.75 * dense);
            vec3 hue = rainbow(bank * 2.1 + dot(place, vec3(0.013, 0.021, 0.009)) - flow * 0.035);
            c2 = mix(c2, luminance(c2) * hue * hue * 3.4, oily);  // (squared: deep colours, not pastels)
            fogged += through * (1.0 - a) * (c2 + l * direct * 0.9);
            through *= a;
            if (through < 0.02) break;
        }
        l *= through * mix(1.0, 0.55 + 1.1 * dense, min(murk, 1.0));  // (a shaft shows most where there is something in the water)
        if (l.r + l.g + l.b > 0.0) {
            vec2 q = shaftOf(place);
            l *= shaftLight(q) * shaftColour(q) * cloudGate(place).rgb;
            // (what the water takes on the way down and on to you: red first, but not so fast that no
            // red shaft is left)
            sum += l * exp(-(deep * 0.6 + t) * vec3(0.070, 0.045, 0.040) * waterFog) * ds;
        }
#ifdef COLOURED_LIGHT
        lamps += floodAt(at).rgb * exp(-t * vec3(0.24, 0.075, 0.055) * waterFog) * 0.025 * torchStrength * ds * through;
#endif
    }
    return vec4(sum * direct + lamps + fogged, through);
}
// a shaft of sun between the clouds: broken up by them, and each in a colour of its own
vec3 beamAt(vec3 place) {
#ifdef DIM_OVERWORLD
    vec2 g = beamOf(place);
    float n = smoothNoise(g * 0.0065 + flow * 0.01) + 0.4 * smoothNoise(g * 0.017 - flow * 0.013);
    return cloudGate(place).rgb * mix(vec3(1.0), rainbow(n * 1.5 - flow * 0.02) * 1.9, clamp(0.95 * intensity * cloudColour * cloudLife, 0.0, 0.85));
#else
    return vec3(1.0);
#endif
}
vec4 fogAlong(vec2 uv) {
    float open = eyeOpen(), ground = fogAmount * fogAmount * 0.05 + rainAmount * 0.004, clear = sunRays * 0.0012 * mix(2.5, 1.0, open);
#ifndef DIM_OVERWORLD
    ground = fogAmount * fogAmount * 0.10; clear = 0.0010;
#endif
    bool under = isEyeInWater == 1;
    if (ground + clear + vibeThick + vibeMote.a <= 0.0 && !under || isEyeInWater > 1) return vec4(0.0, 0.0, 0.0, 1.0);
    float z = depthAt(uv);
    vec3 dir = directionAt(uv);
    float dist = skyDepth(z) ? 1e4 : length(worldOf(viewOf(uv, z)));
    if (under) return shaftsAlong(dir, dist);
    float reach = min(dist, min(far, 220.0));
    float start = pixelNoise(), through = 1.0, c = dot(dir, lightDirection), last = 0.0;
    // (natural fog also glows softly all round the sun)
    vec3 direct = lightColor() * (phaseOf(c, 0.72) * 0.45 + 0.03 + natural * 0.35 * phaseOf(c, 0.35)) * 2.6, ambient = skyLight() * 0.75 * open, sum = vec3(0.0);
    for (int i = 0; i < fogSteps; ++i) {
        // (steps that grow: finer near the camera)
        float f = (float(i) + start) / float(fogSteps), g = float(i + 1) / float(fogSteps);
        float t = reach * f * sqrt(f), end = reach * g * sqrt(g), ds = end - last;
        last = end;
        vec3 at = dir * t, p = at + cameraPosition;
        float h = max(p.y - 62.0, 0.0);
#ifndef DIM_OVERWORLD
        h = 0.0;
#endif
        vec3 q = p * vec3(0.05, 0.13, 0.05) + vec3(time * 0.06, -time * 0.02, time * 0.03);
        float bank = solidNoise(q) * 0.65 + solidNoise(q * 2.6 + 9.0) * 0.35;
        // (a step longer than the banks are wide would only show them as grain)
        float blend_ = natural * smoothstep(5.0, 22.0, ds);
        bank = mix(bank, 0.5, blend_);
        float thick = clear + ground * exp(-h / fogHeight) * smoothstep(0.2, 0.75, bank) * 1.7;
        // the place's own mist
        float banks = vibeThick > 0.0 ? solidNoise((p - vibeWind.xyz) * vec3(0.035, 0.07, 0.035)) * 0.7 + bank * 0.3 : 0.0;
        banks = mix(banks, 0.5, blend_ * 0.7);
        float own = vibeThick * 1.4 * exp(-max(p.y - vibeWind.w, 0.0) * vibeLow) * (0.15 + 1.7 * smoothstep(0.25, 0.75, banks));
        // (natural fog leaves the ground around you clear, and gathers with distance)
        own *= mix(1.0, 0.25 + 1.0 * smoothstep(4.0, 70.0, t), natural);
        thick += own;
        own /= max(thick, 1e-6);
        thick *= 1.0 - inVoid(p.y);  // (nothing hangs in the void: you look through it at the sky beneath)
        float a = exp(-thick * ds);
        vec3 l = direct * sunAt(at) * beamAt(p) + ambient;
        l = l * mix(vec3(1.0), vibeMist / max(luminance(vibeMist), 0.2), own * 0.8) + vibeMist * vibeGlow * own;
        // clouds of colour drifting through it
        float k = clamp(intensity * fogColour * 0.6, 0.0, 0.9);
        l *= mix(vec3(1.0), rainbow(bank * 0.9 + dot(p.xz, vec2(0.011, 0.007)) - flow * 0.04) * 1.9, k);
#ifdef COLOURED_LIGHT
        l += floodAt(at).rgb * 2.5 * torchStrength;
#endif
        sum += through * (1.0 - a) * l;
        through *= a;
    }
#ifdef DIM_OVERWORLD
    // on to where the clouds' own shafts come down, far off over the land
    const float most = 1500.0;
    if (sunRays * open > 0.001 && dist > reach && dir.y > -0.03 && isEyeInWater == 0) {
        vec3 far_ = vec3(0.0);
        last = reach;
        for (int i = 0; i < 10; ++i) {
            float f = (float(i) + start) / 10.0, t = mix(reach, most, f * sqrt(f)), g = float(i + 1) / 10.0, end = mix(reach, most, g * sqrt(g));
            if (t > dist) break;
            far_ += beamAt(cameraPosition + dir * t) * exp(-t / 900.0) * (end - last);
            last = end;
        }
        sum += through * far_ * direct * sunRays * 0.0016 * open * (1.0 - 0.7 * rainAmount) * smoothstep(-0.03, 0.14, dir.y);  // (from nothing at the horizon, or the edge of the land would show)
    }
#endif
    return vec4(sum + motesAlong(dir, dist, vibeMote, vibeWind.xyz, 2.6, 0.030), through);
}
void main() { outFog = fogAlong(uv); if (any(isnan(outFog))) outFog = vec4(0.0, 0.0, 0.0, 1.0); }
#endif
