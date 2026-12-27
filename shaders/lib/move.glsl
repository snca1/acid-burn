// lib/move.glsl: how the world breathes (from MXB Acid's lib/breath.glsl and world.vertex.glsl).
// The same function moves the world and its shadow map, so shadows stay under what casts them.

#ifndef MOVE_GLSL
#define MOVE_GLSL
// how far a place is pushed along x and z, for a size of 1 (about -1..1)
vec2 breathAt(vec2 p, float t) {
    vec2 q = p + vec2(sin(p.y * 0.31 + t * 0.23), cos(p.x * 0.27 - t * 0.19)) * 1.6;
    float slow = sin(t * 0.9 + 0.5 * sin(t * 0.9) + dot(p, vec2(0.05, 0.037)));  // (the breath rolls over the land)
    vec2 swell = vec2(sin(q.x * 1.45 + 0.6 * sin(q.y * 0.8)), sin(q.y * 1.45 + 0.6 * sin(q.x * 0.8))) * slow;
    vec2 drift = vec2(sin(q.y * 0.9 + t * 0.41), sin(q.x * 0.8 - t * 0.37)) * 0.55;
    return swell + drift;
}

// The whole world, from your feet to the horizon: soft lumps a few blocks wide that fill and empty,
// each a little after the next, while floors roll and walls lean; far away larger and wider, as small
// moves don't show there. Never more than 0.1 block or so beside you, or walls would cut into the view.
vec3 lumpsAt(vec3 pos) {
    float k = min(intensity, 2.0) * worldBreath * vibeWarp;
    if (k <= 0.0) return vec3(0.0);
    vec3 p = pos + cameraPosition;
    float t = flow, away = smoothstep(4.0, 40.0, length(pos));
    vec3 q = p * 0.72 + 0.7 * sin(p.yzx * 0.31 + vec3(0.23, -0.19, 0.27) * t);
    float at = t * 0.9 + dot(p, vec3(0.13, 0.09, 0.11)), lung = sin(at + 0.5 * sin(at));
    vec3 lumps = sin(q) * lung;
    vec3 lean = vec3(sin(p.y * 0.55 + p.z * 0.31 + t * 0.47), sin(p.x * 0.48 - t * 0.55) * sin(p.z * 0.43 + t * 0.41), sin(p.y * 0.51 - p.x * 0.29 - t * 0.43));
    vec3 wide = vec3(sin(p.y * 0.17 + p.z * 0.12 + t * 0.52), sin(p.x * 0.15 + 0.8 * sin(p.z * 0.09) + t * 0.61), sin(p.y * 0.15 - p.x * 0.13 - t * 0.48));
    return (lumps * 0.036 + lean * 0.034) * min(k, 1.7) * (1.0 + away) + wide * vec3(0.14, 0.17, 0.14) * k * away;
}

// Everything that moves the land: one smooth field for blocks, creatures and water, so that nothing
// tears apart or floats: lumpsAt, and slow swells that leave the blocks around you alone.
vec3 swellAt(vec3 pos) {
    vec3 moved = lumpsAt(pos);
    float k = min(intensity, 2.0) * groundBreath * smoothstep(5.0, 28.0, length(pos.xz));
#ifdef DISTANT_HORIZONS
    float level = 1.0 - smoothstep(0.45, 0.78, max(length(pos.xz), abs(pos.y) + 12.0) / far);  // (where Distant Horizons' land takes over)
    k *= level; moved *= level;
#endif
    if (k <= 0.0) return moved;
    vec3 p = pos + cameraPosition;
    float t = flow * 0.6;
    float up = sin(p.x * 0.21 + 0.8 * sin(p.z * 0.13 + t * 0.5) + t) + sin(p.z * 0.18 - 0.7 * sin(p.x * 0.11 - t * 0.4) - t * 0.8);
    vec2 side = vec2(sin(p.y * 0.35 + p.z * 0.16 + t * 0.9), sin(p.y * 0.31 - p.x * 0.14 - t * 0.7));
    return vec3(side.x * 0.14, up * 0.22, side.y * 0.14) * k + moved;
}

// The skin of a nether portal: how far it stands out of its frame. at: from the opening's middle, in blocks; size: half the
// opening. Not like a plant, that bends from its root: it is held all round, breathes in the middle, and rings run
// out from a heart that wanders
float skinAt(vec2 at, vec2 size) {
    vec2 q = clamp(at / size, -1.0, 1.0), hold = 1.0 - q * q;
    float t = flow * 1.3, lung = sin(t * 0.8 + 0.6 * sin(t * 0.8));
    vec2 heart = size * 0.35 * vec2(sin(t * 0.31), cos(t * 0.23 + 1.0)), away = at - heart;
    float r = sqrt(dot(away, away) + 0.12);  // (round at the heart, or it would have a point there)
    float h = 0.45 * lung + 0.42 * sin(r * 3.4 - t * 2.1) * exp(-r * 0.25) + 0.30 * sin(at.x * 1.9 + 0.8 * sin(at.y * 1.1 + t * 0.6) + t * 0.9) * sin(at.y * 1.6 - t * 0.7);
    return h * sqrt(max(hold.x * hold.y, 0.0)) * hold.x * hold.y * 0.31 * min(0.6 + 0.2 * min(size.x, size.y), 1.3) * portalWave;
}
vec2 skinSlope(vec2 at, vec2 size) {
    const float e = 0.03;
    return vec2(skinAt(at + vec2(e, 0.0), size) - skinAt(at - vec2(e, 0.0), size), skinAt(at + vec2(0.0, e), size) - skinAt(at - vec2(0.0, e), size)) / (2.0 * e);
}

// plants. pos: from the camera; centre: from here to the middle of the block; id: block.properties
vec3 plantAt(vec3 pos, vec3 centre, int id) {
    bool fire = id == 10058 || id == 10059;
    if ((id < 10001 || id > 10005) && !fire) return vec3(0.0);
    vec3 place = pos + cameraPosition;
    float k = min(intensity * plantBreath, 2.5);
    if (id == 10004) {
        // leaves: one field through the whole crown, so that no gaps open between the blocks
        float t = flow * 1.15;
        vec3 o = vec3(0.8, 0.0, 0.6) * sin(time * 1.6 + dot(place, vec3(0.35, 0.3, 0.21))) * 0.02;
        vec2 b = breathAt(place.xz * 0.9 + place.y * 0.6, flow);
        float lung = sin(t + 0.5 * sin(t) + dot(place.xz, vec2(0.11, 0.08)));
        o += vec3(b.x, 0.7 * sin(place.y * 1.9 + place.x * 0.8 - t) + 0.4 * lung, b.y) * 0.085 * k;
        return o;
    }
    if (id == 10005) {
        // stalks of any height: everything hangs on the column and the height in the world, nothing on
        // which block this is, so that a block's top moves as the foot of the one above it
        vec2 at = -centre.xz;
        float own = dot(floor(place.xz + centre.xz), vec2(0.31, 0.23)), clock = flow * 1.15 + own, y = place.y;
        vec2 o = vec2(0.8, 0.6) * sin(time * 1.6 + own + y * 0.5) * 0.02;
        o += at * (0.22 * sin(clock + 0.5 * sin(clock)) + 0.16 * sin(y * 1.7 - flow * 1.5 + own * 2.0)) * k;
        float turn = (0.30 * sin(flow * 0.53 + own * 1.7) + 0.25 * sin(y * 0.9 - flow * 0.8)) * k;
        o += at * (cos(turn) - 1.0) + vec2(-at.y, at.x) * sin(turn);
        float snake = y * 1.1 - flow * 0.9 + own * 2.0;
        o += vec2(sin(snake), cos(snake * 0.8 + 0.6)) * 0.07 * k;
        return vec3(o.x, 0.0, o.y);
    }
    float size = id == 10001 || fire ? 1.0 : 2.0;
    float h = clamp((0.5 - centre.y + (id == 10003 ? 1.0 : 0.0)) / size, 0.0, 1.0);
    vec3 root = place + vec3(centre.x, 0.0, centre.z);
    vec2 at = -centre.xz, o = vec2(0.8, 0.6) * sin(time * 1.6 + dot(root.xz, vec2(0.35, 0.21))) * h * h * size * 0.05;
    if (k <= 0.0) return vec3(o.x, 0.0, o.y);
    // (its own time: neighbours breathe a little after each other, nobody jumps)
    float own = dot(floor(root.xz), vec2(0.31, 0.23)), clock = flow * 1.15 + own, body = smoothstep(0.0, 0.35, h);
    // in, hold, out; and bulges climbing from the root to the tip
    float lung = sin(clock + 0.5 * sin(clock)), climb = sin(h * 8.0 - flow * 1.5 + own * 2.0);
    o += at * (0.30 * lung + 0.18 * climb * (1.0 - 0.4 * h)) * body * k;
    // a slow twist round its own stem, more toward the tip
    float turn = (0.45 * sin(flow * 0.53 + own * 1.7) + 0.18 * sin(h * 5.0 - flow * 0.8)) * h * k;
    o += at * (cos(turn) - 1.0) + vec2(-at.y, at.x) * sin(turn);
    // and a snake running up through it, that leaves the foot alone
    float snake = h * 4.5 - flow * 0.9 + own * 2.0;
    o += vec2(sin(snake), cos(snake * 0.8 + 0.6)) * h * h * size * 0.12 * k;
    return vec3(o.x, -h * h * size * 0.03 * k * lung, o.y);
}

// the light of each ore, on its texture and on the rock around it: coal iron copper gold redstone emerald lapis
// diamond quartz debris (block.properties, from 10040)
vec3 oreColour(int which) {
    const vec3 of[10] = vec3[10](vec3(0.62, 0.55, 0.95), vec3(1.0, 0.70, 0.50), vec3(1.0, 0.50, 0.28), vec3(1.0, 0.80, 0.22), vec3(1.0, 0.12, 0.10),
        vec3(0.15, 1.0, 0.42), vec3(0.20, 0.38, 1.0), vec3(0.30, 0.95, 1.0), vec3(1.0, 0.92, 0.85), vec3(1.0, 0.45, 0.30));
    return of[which];
}
#endif
