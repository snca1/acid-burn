// lib/voxel.glsl: block light in a box of blocks around you (128 x 64 x 128, or as lightDistance says). The shadow pass notes what is in
// each (program/shadow.glsl). Three ways to light with it (blockLight):
//   spread  each frame light goes one block farther, round corners, through stained glass (program/floodfill.glsl)
//   rays    a list says which lamps can light a place (program/lamps.glsl finds them, program/lamplists.glsl hands them
//           out), and every pixel looks whether it sees each of them: hard shadows
//   probes  points two blocks apart look around with a few rays a frame and remember the light that comes from
//           there (program/probes.glsl): light that bounces, and lava's glow from far away
const ivec3 kVoxels = BOX_SIZE;
#if defined COLOURED_LIGHT && blockLight == 2
#define PROBES
#endif
#if defined COLOURED_LIGHT && (blockLight == 1 || blockLight == 2 && defined PROBE_SHADOWS)
#define HARD_LAMPS
#endif
// One number says it all. From the top: what it is (3 bits), whether it fills its block, whether the colour is
// its upper side's, the sky's light on it (3; of air: in it; 7 is dark, 1 the open sky, 0 not known), its colour (3 x 8). Of all that is noted the largest stays, so
// it is the same each frame.
const uint kTint = 1u, kWall = 2u, kOre = 3u, kLamp = 4u, kLava = 5u;
uint voxelOf(uint kind, bool full, bool top, float sky, vec3 c) {
    uvec3 b = uvec3(clamp(c, 0.0, 1.0) * 255.0 + 0.5);
    return kind << 29 | (full ? 1u << 28 : 0u) | (top ? 1u << 27 : 0u) | (7u - uint(clamp(sky, 0.0, 1.0) * 6.0 + 0.5)) << 24 | b.r << 16 | b.g << 8 | b.b;
}
uint kindOf(uint x) { return x >> 29; }
bool isFull(uint x) { return (x >> 28 & 1u) == 1u; }
// The darkest corner counts: the game smooths its light, and at a roof of stairs mixes the day in the stairs' own blocks
// into the corners below them, inside the house
bool skyKnown(uint x) { return (x >> 24 & 7u) != 0u; }
float skyOn(uint x) { uint s = x >> 24 & 7u; return s == 0u ? 0.0 : float(7u - s) / 6.0; }
vec3 colourOf(uint x) { return vec3(x >> 16 & 255u, x >> 8 & 255u, x & 255u) / 255.0; }

// places in the box are counted in blocks from its corner
vec3 boxOf(vec3 pos) { return pos + fract(cameraPosition) + vec3(kVoxels / 2); }
vec3 fromBox(vec3 q) { return q - fract(cameraPosition) - vec3(kVoxels / 2); }
ivec3 boxCorner() { return ivec3(floor(cameraPosition)) - kVoxels / 2; }
bool inVoxels(ivec3 v) { return all(greaterThanEqual(v, ivec3(0))) && all(lessThan(v, kVoxels)); }
float insideBox(vec3 q) {  // 1, fading out at the edge of the box
    vec3 e = min(q, vec3(kVoxels) - q);
    return clamp(min(e.x, min(e.y, e.z)) / 6.0 - 0.2, 0.0, 1.0);
}

// --- the lamps. Buffer 1: those found in each 8 x 8 x 8 blocks, at a place that hangs on the world (so that far ones can take
// turns), and as the top bit of how many, whether there is anything at all. Buffer 2: those that reach each 4 x 4 x 4. Both start with
// how many there are. A lamp is one number: its place in the box (25 bits), the game's light level of it (4) and
// how much of a lake it is (3): the light of a whole lake has no hard shadow
const ivec3 kFound = kVoxels / 8 + 1, kLists = kVoxels / 4;
const int kFoundMost = 255, kListMost = LIST_MOST;
ivec3 foundFirst() { return boxCorner() >> 3; }  // (all counted in 8 blocks, from the world's middle)
int foundCell(ivec3 world) { ivec3 c = world - kFound * ivec3(floor((vec3(world) + 0.5) / vec3(kFound))); return (c.x + kFound.x * (c.y + kFound.y * c.z)) * (kFoundMost + 1); }
int listCell(ivec3 c) { return (c.x + kLists.x * (c.y + kLists.y * c.z)) * (kListMost + 1); }
ivec3 foundCorner(ivec3 c) { return c * 8 - (boxCorner() & 7); }
uint lampEntry(ivec3 v, float strong, float lake) { return uint(v.x | v.z << 9 | v.y << 18) | uint(clamp(strong, 0.0, 1.0) * 15.0 + 0.5) << 25 | uint(lake * 7.0 + 0.5) << 29; }
ivec3 entryBox(uint e) { int i = int(e); return ivec3(i & 511, i >> 18 & 127, i >> 9 & 511); }
float entryLevel(uint e) { return float(e >> 25 & 15u) / 15.0; }
float entryLake(uint e) { return float(e >> 29) / 7.0; }
// (0: it has left the box)
uint movedEntry(uint e, ivec3 by) { ivec3 v = entryBox(e) + by; return inVoxels(v) ? e & 0xFE000000u | uint(v.x | v.z << 9 | v.y << 18) : 0u; }
// the light level (0..1) that is left d blocks away
float levelAt(float strong, float d) { return min(strong - (d - 0.5) / 15.0, strong); }
#if defined READS_LAMPS && (defined HARD_LAMPS || defined PROBES)
layout(std430, binding = 2) readonly buffer Lists { uint lists[]; };
#endif

#ifdef READS_FLOOD
uniform sampler3D floodA, floodB;
// the light at a place: rgb as it spread, fading out at the edge of the box
vec4 floodAt(vec3 pos) {
    vec3 q = boxOf(pos), at = q / vec3(kVoxels);
    float in_ = insideBox(q);
    if (in_ <= 0.0) return vec4(0.0);
    vec3 c = (frameCounter & 1) == 0 ? texture(floodA, at).rgb : texture(floodB, at).rgb;
    return vec4(c, in_);
}
#endif

#ifdef READS_VOXELS
uniform usampler3D voxelMap;
uint voxelAt(ivec3 v) { return inVoxels(v) ? texelFetch(voxelMap, v, 0).r : 0u; }

// what is left of the light on its way from a to b: nothing behind a full block, and coloured by stained glass.
// (neither the block a is in counts, nor the one b is in)
vec3 wayTo(vec3 a, vec3 b) {
    vec3 d = b - a, c = vec3(1.0);
    d += (1.0 - step(1e-4, abs(d))) * 1e-4;
    ivec3 v = ivec3(floor(a)), end = ivec3(floor(b)), s = ivec3(sign(d));
    vec3 e = abs(1.0 / d), n = (vec3(v) + step(0.0, d) - a) / d;
    for (int i = 0; i < 48; ++i) {
        if (v == end || min(n.x, min(n.y, n.z)) >= 1.0) return c;
        if (n.x < n.y && n.x < n.z) { v.x += s.x; n.x += e.x; }
        else if (n.y < n.z) { v.y += s.y; n.y += e.y; }
        else { v.z += s.z; n.z += e.z; }
        if (v == end) return c;
        uint x = voxelAt(v);
        if (isFull(x)) return vec3(0.0);
        if (kindOf(x) == kTint) { vec3 t = colourOf(x); c *= t / max(max(t.r, max(t.g, t.b)), 0.05); }
    }
    return c;
}

// The steps of stairs lie inside a block that counts as full, and wayTo leaves out the block it starts in: does that one's
// own solid half stand between a, on a step facing n, and b? (what is open there is the half of the block a step's upright looks out of)
bool ownShut(vec3 a, vec3 b, vec3 n) {
    vec3 v = floor(a), d = b - a, l = a - v;
    if (!isFull(voxelAt(ivec3(v)))) return false;
    if (dot(d, n) <= 0.0) return true;
    if (abs(n.y) > 0.5) return false;
    d += (1.0 - step(1e-4, abs(d))) * 1e-4;
    vec3 t = (step(0.0, d) - l) / d;
    float out_ = min(t.x, min(t.y, t.z)), y = l.y + d.y * out_;
    return out_ < 1.0 && (l.y > 0.5 ? y < 0.499 : y > 0.501);
}

float strengthOf(vec3 c) { return max(c.r, max(c.g, c.b)); }
// as bright as the game's own light is at this level (0..1)
float lampLevel(float map) { float m = map * map; return m * m * m * 2.2 + m * 0.35; }
vec3 lampHue(vec3 c) { c *= c; c /= max(strengthOf(c), 1e-4); return max(mix(vec3(luminance(c)), c, 1.25), 0.0); }

// --- the probes, one to 2 x 2 x 2 blocks. Each keeps the light from six sides (six layers of the image, +x -x
// +y -y +z -z), at a place that hangs on the world, so that nothing moves in it as you walk.
// a of the first layer: how many frames it has gathered; of the second: which of its blocks it stands in (-1: none is free)
const ivec3 kProbes = kVoxels / 2;
ivec3 probeCorner() { return ivec3(floor(cameraPosition * 0.5)) - kProbes / 2; }
ivec3 probeTexel(ivec3 world, int side) { ivec3 t = world - kProbes * ivec3(floor((vec3(world) + 0.5) / vec3(kProbes))); return ivec3(t.x, t.y + side * kProbes.y, t.z); }
ivec3 offsetOf(int i) { return ivec3(i & 1, i >> 1 & 1, i >> 2 & 1); }
#ifdef READS_PROBES
uniform sampler3D probeMap;
// the light that comes to q (in the box) from the side n, of the probes that can see from. a: how much they count, 0 if none does
vec4 probesSeen(vec3 q, vec3 from, vec3 n) {
    ivec3 corner = probeCorner(), first = corner * 2 - boxCorner();
    vec3 r = (q - vec3(first)) * 0.5 - 0.5, f = fract(r), nn = n * n, sum = vec3(0.0);
    ivec3 i = ivec3(floor(r)), side = ivec3(n.x > 0.0 ? 0 : 1, n.y > 0.0 ? 2 : 3, n.z > 0.0 ? 4 : 5);
    float all_ = 0.0;
    // Which probes a place sees is found from the middles of the four blocks of air around it, and blended between them:
    // found for each pixel by itself, every probe behind an edge drew a hard shadow of its own on the walls, which
    // flickered as you walked
    ivec3 cell = ivec3(floor(from));
    bool within = isFull(voxelAt(cell));  // (on the steps of stairs, see ownShut)
    vec3 mids[4], a = abs(n);
    float much[4];
    if (!within) {
        ivec3 u = a.x > max(a.y, a.z) ? ivec3(0, 1, 0) : ivec3(1, 0, 0), v = a.z > max(a.x, a.y) ? ivec3(0, 1, 0) : ivec3(0, 0, 1);
        vec3 l = from - vec3(cell) - 0.5;
        vec2 m = vec2(dot(l, vec3(u)), dot(l, vec3(v))), b = abs(m);
        u *= m.x < 0.0 ? -1 : 1; v *= m.y < 0.0 ? -1 : 1;
        bool openU = !isFull(voxelAt(cell + u)), openV = !isFull(voxelAt(cell + v));
        much[0] = (1.0 - b.x) * (1.0 - b.y);
        much[1] = openU ? b.x * (1.0 - b.y) : 0.0;
        much[2] = openV ? (1.0 - b.x) * b.y : 0.0;
        much[3] = (openU || openV) && !isFull(voxelAt(cell + u + v)) ? b.x * b.y : 0.0;
        float whole = much[0] + much[1] + much[2] + much[3];
        for (int j = 0; j < 4; ++j) { mids[j] = vec3(cell + u * (j & 1) + v * (j >> 1)) + 0.5; much[j] /= whole; }
    }
    for (int k = 0; k < 8; ++k) {
        ivec3 o = offsetOf(k), c = i + o;
        if (any(lessThan(c, ivec3(0))) || any(greaterThanEqual(c, kProbes))) continue;
        float in_ = texelFetch(probeMap, probeTexel(corner + c, 1), 0).a;
        if (in_ < -0.5) continue;
        vec3 t = mix(1.0 - f, f, vec3(o)), at = vec3(first + c * 2 + offsetOf(int(in_ + 0.5))) + 0.5, d = at - q;
        // (what stands behind the surface, or behind a wall, has seen other light)
        float front = max(0.5 + 0.5 * dot(n, d) / max(length(d), 1e-3), 0.0), w = (t.x * t.y * t.z + 0.001) * (front * front + 0.01);
        if (within) { if (ownShut(from, at, n) || wayTo(from, at) == vec3(0.0)) continue; }
        else {
            float sees = 0.0;
            for (int j = 0; j < 4; ++j) if (much[j] > 0.002 && wayTo(mids[j], at) != vec3(0.0)) sees += much[j];
            if (sees <= 0.0) continue;
            w *= sees;
        }
        sum += w * (texelFetch(probeMap, probeTexel(corner + c, side.x), 0).rgb * nn.x + texelFetch(probeMap, probeTexel(corner + c, side.y), 0).rgb * nn.y
                  + texelFetch(probeMap, probeTexel(corner + c, side.z), 0).rgb * nn.z);
        all_ += w;
    }
    return vec4(sum / max(all_, 1e-6), all_);
}
// the light that comes to a surface at q facing n. Under a roof all the probes around may stand outside: they know nothing
// of the room, and the next ones into it have to do
vec3 probesAt(vec3 q, vec3 n) {
    vec3 sum = vec3(0.0);
    float have = 0.0;
    for (int i = 0; i < 4 && have < 0.99; ++i) {
        vec3 at = q + n * (float(i) + 0.08);
        if (i > 0 && isFull(voxelAt(ivec3(floor(at))))) break;
        vec4 c = probesSeen(i == 0 ? q : at, at, n);
        float more = smoothstep(0.0, 0.03, c.a) * (1.0 - have);  // (no jump where the last near one goes out of sight)
        sum += c.rgb * more;
        have += more;
    }
    return sum / max(have, 1e-5);
}
#endif
#endif
