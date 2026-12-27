// lib/lighting.glsl: a surface lit: sun, sky, block light, the pattern as a dye, glow. For
// program/light.glsl (everything solid) and program/water.glsl (glass and other see-through things).
#define READS_FLOOD
#ifdef VOXEL_LIGHT
#define READS_VOXELS
#define READS_LAMPS
#define READS_PROBES
#endif
#include "/lib/voxel.glsl"
#include "/lib/move.glsl"

// the highlight of a surface as rough as rough (GGX)
float glintOf(vec3 n, vec3 v, vec3 l, float rough, float f0) {
    vec3 h = normalize(v + l);
    float nl = max(dot(n, l), 0.0), nv = max(dot(n, v), 1e-3), nh = max(dot(n, h), 0.0), vh = max(dot(v, h), 0.0);
    float a = max(rough * rough, 0.004), aa = a * a, d = nh * nh * (aa - 1.0) + 1.0;
    float k = a * 0.5, g = 0.25 / ((nl * (1.0 - k) + k) * (nv * (1.0 - k) + k));
    return min(aa / (3.14159265 * d * d) * g * (f0 + (1.0 - f0) * pow(1.0 - vh, 5.0)) * nl, 40.0);
}

#if defined VOXEL_LIGHT && defined HARD_LAMPS
// Lamps that cast shadows: all that reach this place, or the rayLamps strongest. Each gives what the game's light
// would be if it were alone, and never more than the game says there is (map: the light map's 0..1), where it is seen.
// (soft: the light without a direction)
vec3 hardLamps(vec3 q, vec3 n, float map, vec3 soft, float turn, bool plant) {
    ivec3 cell = ivec3(floor(q + n * 0.05));
    if (!inVoxels(cell)) return soft;
    int list = listCell(cell >> 2), many = int(lists[list]);
    float all_ = 0.0, least = 0.0;
#if rayLamps < 127
    // The strongest that is left out counts nothing, and the others only by how much they are stronger: so nothing
    // jumps where another one takes its place
    float top[rayLamps + 1];
    for (int k = 0; k <= rayLamps; ++k) top[k] = 0.0;
#endif
    for (int i = 1; i <= many; ++i) {
        uint e = lists[list + i];
        float w = lampLevel(clamp(levelAt(entryLevel(e), length(vec3(entryBox(e)) + 0.5 - q)), 0.0, map));
        all_ += w;
#if rayLamps < 127
        for (int k = 0; k <= rayLamps; ++k) if (w > top[k]) { float t = top[k]; top[k] = w; w = t; }
#endif
    }
#if rayLamps < 127
    least = top[rayLamps];
#endif
    if (all_ <= 1e-6) return soft;
    // (a point of the lamp, another for each pixel and frame: that makes the shadow's edge soft)
    vec3 r = (fract(turn * vec3(1.0, 7.31, 13.7) + vec3(0.0, 0.41, 0.73)) - 0.5) * raySoftness;
    vec3 sum = vec3(0.0), from = q + n * 0.06;
    float rest = all_, seen = 0.0, most = 0.0;
    for (int i = 1; i <= many; ++i) {
        uint e = lists[list + i];
        ivec3 b = entryBox(e);
        vec3 mid = vec3(b) + 0.5;
        float own = lampLevel(clamp(levelAt(entryLevel(e), length(mid - q)), 0.0, map)) - least;
        if (own <= all_ * 0.002) continue;
        own *= 1.0 - 0.8 * entryLake(e);  // (the rest of it is soft)
        rest -= own;
        uint x = voxelAt(b);
        vec3 at = mid + r * (isFull(x) || kindOf(x) == kLava ? 0.9 : 0.35), to = at - from;
        float facing = plant ? 0.8 : dot(n, to) / max(length(to), 1e-3);
        if (facing <= 0.0) continue;
        if (!plant && ownShut(from, at, n)) continue;
        vec3 way = wayTo(from, at);
        float gets = own * strengthOf(way);
        if (gets <= 0.0) continue;
        seen += gets; most = max(most, gets);
        sum += lampHue(colourOf(x)) * own * way * min(0.45 + 0.8 * facing, 1.15) * smoothstep(0.0, 0.08, facing);
    }
    // Many lamps are brighter than one, but at most twice as bright: the game's light does not add up at all
    if (seen > 0.0) { float n = seen / most; sum *= (2.0 - exp(1.0 - n)) / n; }
    vec3 hard = sum * 1.15 + soft * max(rest, 0.0) / all_;
    #ifdef PROBES
    return mix(soft, mix(hard, soft, 0.07), rayShadow);  // (the probes light the shadows)
    #else
    return mix(soft, mix(hard, soft, rayFill), rayShadow);
    #endif
}
#endif

// light from lamps, lava and what you hold. map: the light map's 0..1
vec3 lampsAt(vec3 pos, vec3 n, float map, float turn, bool plant) {
    const vec3 warm = vec3(1.0, 0.56, 0.24);
    float m = map * map, much = m * m * m * 2.2 + m * 0.35;
    vec3 c = warm * much, still = pos - swellAt(pos);
#ifdef COLOURED_LIGHT
    vec4 f = floodAt(still + n * 0.55);
    float peak = max(f.r, max(f.g, f.b));
    vec3 hue = f.rgb / max(peak, 1e-5);
    hue = mix(vec3(luminance(hue)), hue, 1.25 * spreadColour);
    c = mix(c, max(hue, 0.0) * much * 1.15, smoothstep(0.0002, 0.004, peak) * f.a);
    #if defined VOXEL_LIGHT && defined HARD_LAMPS
    if (f.a > 0.0 && map > 0.01) c = mix(c, hardLamps(boxOf(still), n, map, c, turn, plant), f.a);
    #endif
    #ifdef GLOWING_ORES
    // (light the game knows nothing about: what ores send out. Only where no lamp reaches)
    c += f.rgb * f.a * (1.0 - smoothstep(0.0, 0.30, map));
    #endif
#endif
#ifdef HAND_LIGHT
    float held = float(max(heldBlockLightValue, heldBlockLightValue2));
    if (held > 0.0) {
        float d = length(pos - gbufferModelViewInverse[3].xyz);
        float h = clamp(held / 15.0 - d / 15.0, 0.0, 1.0);
        c += warm * h * h * h * 1.5 * (0.4 + 0.6 * max(dot(n, -pos / max(length(pos), 1e-3)), 0.0));
    }
#endif
    return c * torchStrength;
}
// what is left where no light reaches. It has a direction, or floors, walls and ceilings look the same.
// shade: how open the place is
vec3 darkest(vec3 n, float shade) {
    vec3 c = vec3(0.0072, 0.0078, 0.0096) * caveLight * (0.5 + screenBrightness) + nightVision * vec3(0.35, 0.38, 0.42);
    float side = 0.80 + 0.40 * n.y + 0.22 * abs(n.x) - 0.10 * abs(n.z);
    return c * side * mix(shade, 1.0, 0.35) * (1.0 - 0.9 * darknessFactor);
}

// the pattern in a colour (from MXB Acid's light/light.glsl). ink: what glows by itself, stronger by
// day where the sky gets in (sky), and lying under the corner shading (shade)
void dye(inout vec3 a, vec4 t, float sky, float shade, out vec3 ink) {
    ink = vec3(0.0);
    float k = t.a;
    if (k <= 0.0) return;
    float white = whiteOf(t.b) * min(k, 1.0), black = blackOf(t.b) * min(k, 1.0);
    t.b = waveOf(t.b);
    a *= mix(vec3(1.0), rainbow(t.r) * 1.9, clamp(k * (0.10 + 0.30 * t.b), 0.0, 0.8));
    a *= 1.0 + (t.b - 0.5) * 0.35 * min(k, 1.5);
    vec3 c = rainbow(t.r + 0.4);
    a = mix(a, (a + 0.05) * c * 2.2, clamp(t.g * k * 0.5, 0.0, 0.85));
    ink = c * t.g * k * (0.008 + 0.05 * luminance(skyLight()) * mix(0.15, 1.0, sky)) * patternGlow * shade * mix(shade, 1.0, sky);
    a = mix(a, vec3(0.27) * mix(vec3(1.0), rainbow(t.r + 0.1) * 2.0, 0.22), white * 0.85) * (1.0 - 0.95 * black);
}

// Puddles: flat ground under the open sky, where a slow noise is low, as wet as it has rained
float puddleAt(vec3 place, vec3 n, float sky) {
#ifdef DIM_OVERWORLD
    if (puddles <= 0.0 || wetness <= 0.01 || biome_precipitation != 1) return 0.0;
    float lie = smoothNoise(place.xz * 0.16) * 0.6 + smoothNoise(place.xz * 0.47 + 17.0) * 0.28 + smoothNoise(place.xz * 1.9 + 5.0) * 0.12;
    float full = mix(0.10, 0.62, wetness * puddles);
    return smoothstep(0.0, 0.05, full - lie) * smoothstep(0.90, 0.99, n.y) * smoothstep(0.88, 0.95, sky);
#else
    return 0.0;
#endif
}
float wetAt(vec3 n, float sky) {
#ifdef DIM_OVERWORLD
    return biome_precipitation == 1 ? wetness * clamp(n.y * 0.8 + 0.2, 0.0, 1.0) * smoothstep(0.85, 0.95, sky) : 0.0;
#else
    return 0.0;
#endif
}
// the slope of the rings that rain drops make (from MXB Acid's lib/puddles.glsl)
vec2 dropRings(vec2 p, float size, float seed) {
    vec2 cell = floor(p / size), slope = vec2(0.0);
    float clock = time * 1.4 + randomOf(cell + seed) * 10.0, turn = floor(clock), age = clock - turn;
    if (randomOf(cell + seed + fract(turn * 0.173) * 57.0) > rainAmount) return slope;
    vec2 centre = 0.3 + 0.4 * vec2(randomOf(cell + turn * 0.37 + seed), randomOf(cell + turn * 0.71 + seed + 5.0));
    vec2 d = p / size - cell - centre;
    float r = length(d), front = age * 0.3;
    return d / max(r, 1e-3) * sin((r - front) * 70.0) * exp(-abs(r - front) * 28.0) * (1.0 - age);
}
vec3 puddleNormal(vec3 place) {
    float close = 1.0 - smoothstep(6.0, 30.0, distance(place, cameraPosition));
    vec2 p = place.xz, slope = vec2(0.0);
    for (int i = 0; i < 4; ++i) {  // (small waves the wind draws over them)
        float a = float(i) * 2.4, f = 4.0 + 2.3 * float(i);
        slope += vec2(cos(a), sin(a)) * cos(dot(p, vec2(cos(a), sin(a))) * f + 1.3 * sin(dot(p, vec2(-sin(a), cos(a))) * f * 0.37) + time * 1.5) * 0.006;
    }
    slope += (dropRings(p, 0.31, 1.0) + dropRings(p + 7.3, 0.47, 23.0)) * 0.12;
    slope *= close * puddleRipples;
    return normalize(vec3(-slope.x, 1.0, -slope.y));
}

// rain on open water: rings where the drops fall
vec3 rainedOn(vec3 n, vec3 place, float dist, float sky) {
    float much = (1.0 - smoothstep(8.0, 34.0, dist)) * smoothstep(0.85, 0.95, sky) * rainAmount * puddleRipples;
    if (much <= 0.0) return n;
    vec2 slope = (dropRings(place.xz, 0.31, 1.0) + dropRings(place.xz + 7.3, 0.47, 23.0)) * 0.16 * much;
    return normalize(n - vec3(slope.x, 0.0, slope.y));
}

// labPBR: reflectance above 229 / 255 is a metal
bool isMetal(float reflectance) { return reflectance > 0.899; }

#if defined VOXEL_LIGHT && defined COLOURED_LIGHT
// The sky's light (the light map's 0..1) without what leaks in through stairs and slabs: from one block to the next it
// falls by one level, so far more than the air in front of a surface has cannot have come there through the air
float sealedSky(vec3 pos, vec3 n, float sky) {
    vec3 q = boxOf(pos - swellAt(pos) + n * 0.1);
    uint x = voxelAt(ivec3(floor(q)));
    if (kindOf(x) != 0u || !skyKnown(x)) return sky;
    return mix(sky, min(sky, skyOn(x) + 0.22), insideBox(q));
}
#endif

// open: rgb light bounced here, a how open to the sky. pos: from the camera
vec3 litSurface(Seen s, vec4 pattern, vec3 pos, vec4 open, float turn) {
#if defined VOXEL_LIGHT && defined COLOURED_LIGHT
    if (s.mat < MAT_MOVING) s.sky = sealedSky(pos, s.flat_, s.sky);
#endif
    vec3 dir = normalize(pos), place = pos + cameraPosition, a = s.albedo, n = s.normal, L = lightDirection, ink;
    float sky = openSky(s.sky), corner = mix(1.0, s.corner, 0.7 * min(cornerShading, 1.0)), shade = open.a * corner;
    dye(a, pattern, sky, shade, ink);
    bool plant = s.mat == MAT_PLANT, metal = isMetal(s.reflectance);
    float puddle = plant || s.mat >= MAT_MOVING ? 0.0 : puddleAt(place, s.flat_, s.sky);
    float wet = s.mat >= MAT_MOVING ? 0.0 : wetAt(s.flat_, s.sky), smooth_ = s.smoothness;
    a *= 1.0 - 0.35 * wet;
    smooth_ = mix(smooth_, max(smooth_, 0.75), wet * 0.6);
    if (puddle > 0.0) {
        a *= mix(vec3(1.0), vec3(0.45, 0.48, 0.5), puddle);
        n = normalize(mix(n, puddleNormal(place), puddle));
        smooth_ = mix(smooth_, 1.0, puddle);
        ink *= 1.0 - 0.6 * puddle;
    }
    a = min(a, vec3(0.92));

    // --- the sun
    float ndl = dot(n, L);
    // (leaves are thin: light comes through them, greener and warmer than it went in)
    vec3 diffuse = plant ? vec3(max(ndl, 0.0) * 0.45 + 0.35) + (0.15 + 1.3 * pow(max(dot(dir, L), 0.0), 4.0)) * vec3(0.75, 1.0, 0.35) * 0.6 : vec3(max(ndl, 0.0));
    vec3 reach = vec3(0.0), light = lightColor();
#ifndef DIM_NETHER
    if (plant || ndl > 0.0) {
        float side = plant ? 1.0 : smoothstep(0.0, 0.12, dot(s.flat_, L));
        if (side > 0.0) reach = softShadow(pos, plant ? vec3(0.0, 1.0, 0.0) : s.flat_, turn, s.sky) * side * cloudShadow(place);
    }
    // (deep in a crease even the sun gets in less)
    reach *= mix(1.0, smoothstep(0.0, 0.6, open.a), 0.45 * min(cornerShading, 1.5));
#endif

    // --- the sky, what stands around, and lamps
    vec3 above = ambientAt(n) * sky, near_ = open.rgb * bounceStrength;
#if defined VOXEL_LIGHT && defined PROBES
    vec3 q = boxOf(pos - swellAt(pos));
    float in_ = insideBox(q);
    if (in_ > 0.0) {
        // (the probes know better what the screen can only guess, and in the Nether where its light comes from)
        near_ *= 1.0 - 0.65 * in_;
    #ifdef DIM_NETHER
        above *= 1.0 - 0.6 * in_;
    #endif
        above += probesAt(q, n) * 1.6 * probeStrength * in_;
    }
#endif
    vec3 around = (above + lampsAt(pos, n, s.block, turn, plant) + darkest(n, shade)) * shade + near_;
    vec3 lit = a * (light * diffuse * reach * 0.8 + around) * (metal ? 0.35 : 1.0);
    float rough = 1.0 - smooth_ * 0.88;
    vec3 f0 = metal ? s.albedo : vec3(1.0);
    if (!plant) lit += light * f0 * reach * glintOf(n, -dir, L, rough, metal ? 0.9 : max(s.reflectance, 0.03)) * shine * (0.25 + 0.75 * smooth_);
    lit += ink;
    lit += a * s.glow * (1.0 + 2.2 * luminance(a)) * 2.4 * glowStrength;
    return lit;
}

// the air between, up to the edge of the world the game has loaded
vec3 throughAir(vec3 c, vec3 pos) {
    float dist = length(pos);
    vec3 dir = pos / max(dist, 1e-3);
    vec3 gone = exp(-dist * haze * vec3(0.0011, 0.0014, 0.0019) * (1.0 + 4.0 * rainAmount) * mix(0.1, 1.0, eyeOpen()));
#ifdef DIM_NETHER
    gone = exp(-dist * vec3(0.010, 0.013, 0.015));
#endif
    vec3 air = airAt(dir) * underHorizon(dir.y);
#ifdef DISTANT_HORIZONS
    float edge = length(pos.xz) / max(float(dhRenderDistance), far);
#else
    float edge = max(length(pos.xz), abs(pos.y)) / far;
#endif
    // (natural: the land sinks into the haze little by little, not in one band at the end)
    float fades = smoothstep(0.35, 0.98, edge);
    gone *= 1.0 - mix(smoothstep(0.80, 0.98, edge), fades * fades, natural) * eyeOpen();
    return c * gone + air * (1.0 - gone);
}
// water, lava, snow, blindness: around your own eyes
vec3 throughEyes(vec3 c, float dist) {
    if (isEyeInWater == 1) {
        vec3 k = vec3(0.24, 0.075, 0.055) * waterFog * (1.0 - 0.6 * min(2.0 * max(effectOf(FX_WATER_BREATHING), effectOf(FX_CONDUIT_POWER)), 1.0));
        vec3 deep = vec3(0.012, 0.060, 0.070) * (lightColor() * 0.4 + skyLight()) * (0.15 + 0.85 * eyeOpen()) + vec3(0.0006, 0.002, 0.0025);
        c = c * exp(-dist * k) + deep * (1.0 - exp(-dist * k * 1.2));
    } else if (isEyeInWater == 2) c = mix(vec3(2.2, 0.42, 0.05), c, exp(-dist * 2.0 * (1.0 - 0.9 * min(2.0 * effectOf(FX_FIRE_RESISTANCE), 1.0))));
    else if (isEyeInWater == 3) c = mix(vec3(0.55, 0.65, 0.8), c, exp(-dist * 1.5));
    float dark = max(blindness, darknessFactor);
    if (dark > 0.0) c *= mix(1.0, exp(-dist * 0.35), dark);
    return c;
}
