// lib/voxel.glsl: block light in a box of 128 x 64 x 128 blocks around you. The shadow pass notes what is in
// each (program/shadow.glsl). Three ways to light with it (blockLight):
//   spread  each frame light goes one block farther, round corners, through stained glass (program/floodfill.glsl)
//   rays    each block also knows the four lamps that light it most (program/lamps.glsl), and every pixel looks
//           whether it sees them: hard shadows
//   probes  points two blocks apart look around with a few rays a frame and remember the light that comes from
//           there (program/probes.glsl): light that bounces, and lava's glow from far away
const ivec3 kVoxels = ivec3(128, 64, 128);
#if defined COLOURED_LIGHT && blockLight == 2
#define PROBES
#endif
#if defined COLOURED_LIGHT && (blockLight == 1 || blockLight == 2 && defined PROBE_SHADOWS)
#define HARD_LAMPS
#endif
// One number says it all. From the top: what it is (3 bits), whether it fills its block, whether the colour is
// its upper side's, the sky's light on it (3; of air: in it), its colour (3 x 8). Of all that is noted the largest stays, so
// it is the same each frame.
const uint kTint = 1u, kWall = 2u, kOre = 3u, kLamp = 4u, kLava = 5u;
uint voxelOf(uint kind, bool full, bool top, float sky, vec3 c) {
    uvec3 b = uvec3(clamp(c, 0.0, 1.0) * 255.0 + 0.5);
    return kind << 29 | (full ? 1u << 28 : 0u) | (top ? 1u << 27 : 0u) | uint(clamp(sky, 0.0, 1.0) * 7.0 + 0.5) << 24 | b.r << 16 | b.g << 8 | b.b;
}
uint kindOf(uint x) { return x >> 29; }
bool isFull(uint x) { return (x >> 28 & 1u) == 1u; }
float skyOn(uint x) { return float(x >> 24 & 7u) / 7.0; }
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

// --- the lamps a block knows: each as its place in the world, as far as the box goes round (0: none)
const ivec3 kRound = kVoxels - 1;
uint lampId(ivec3 v) { ivec3 w = v + boxCorner() & kRound; return 1u + uint(w.x | w.z << 7 | w.y << 14); }
ivec3 lampBox(uint id) {
    int i = int(id - 1u);
    return ivec3(i & 127, i >> 14 & 63, i >> 7 & 127) - boxCorner() & kRound;
}
// how much a lamp as strong as this (0..1) counts d blocks away
float lampWeight(float strong, float d) {
    float r = max(1.0 - d / (15.0 * strong + 1.0), 0.0);
    return strong * r * r / (1.0 + d * d);
}
float strengthOf(vec3 c) { return max(c.r, max(c.g, c.b)); }
// as bright as the game's own light is at this level (0..1)
float lampLevel(float map) { float m = map * map; return m * m * m * 2.2 + m * 0.35; }
vec3 lampHue(vec3 c) { c *= c; c /= max(strengthOf(c), 1e-4); return max(mix(vec3(luminance(c)), c, 1.25), 0.0); }

#ifdef READS_LAMPS
uniform usampler3D lampsA, lampsB;
uvec4 lampsOf(ivec3 v) { return !inVoxels(v) ? uvec4(0u) : (frameCounter & 1) == 0 ? texelFetch(lampsA, v, 0) : texelFetch(lampsB, v, 0); }
#endif

// --- the probes, one to 2 x 2 x 2 blocks. Each keeps the light from six sides (six layers of the image, +x -x
// +y -y +z -z), at a place that hangs on the world, so that nothing moves in it as you walk.
// a of the first layer: how many frames it has gathered; of the second: which of its blocks it stands in (-1: none is free)
const ivec3 kProbes = kVoxels / 2;
ivec3 probeCorner() { return ivec3(floor(cameraPosition * 0.5)) - kProbes / 2; }
ivec3 probeTexel(ivec3 world, int side) { ivec3 t = world & (kProbes - 1); return ivec3(t.x, t.y + side * kProbes.y, t.z); }
ivec3 offsetOf(int i) { return ivec3(i & 1, i >> 1 & 1, i >> 2 & 1); }
#ifdef READS_PROBES
uniform sampler3D probeMap;
// the light that comes to a surface at q (in the box) facing n
vec3 probesAt(vec3 q, vec3 n) {
    ivec3 corner = probeCorner(), first = corner * 2 - boxCorner();
    vec3 r = (q - vec3(first)) * 0.5 - 0.5, f = fract(r), nn = n * n, from = q + n * 0.08, sum = vec3(0.0);
    ivec3 i = ivec3(floor(r)), side = ivec3(n.x > 0.0 ? 0 : 1, n.y > 0.0 ? 2 : 3, n.z > 0.0 ? 4 : 5);
    float all_ = 0.0;
    for (int k = 0; k < 8; ++k) {
        ivec3 o = offsetOf(k), c = i + o;
        if (any(lessThan(c, ivec3(0))) || any(greaterThanEqual(c, kProbes))) continue;
        float in_ = texelFetch(probeMap, probeTexel(corner + c, 1), 0).a;
        if (in_ < -0.5) continue;
        vec3 t = mix(1.0 - f, f, vec3(o)), at = vec3(first + c * 2 + offsetOf(int(in_ + 0.5))) + 0.5, d = at - q;
        // (what stands behind the surface, or behind a wall, has seen other light)
        float front = max(0.5 + 0.5 * dot(n, d) / max(length(d), 1e-3), 0.0), w = (t.x * t.y * t.z + 0.001) * (front * front + 0.01);
        if (wayTo(from, at) == vec3(0.0)) w *= 0.002;
        sum += w * (texelFetch(probeMap, probeTexel(corner + c, side.x), 0).rgb * nn.x + texelFetch(probeMap, probeTexel(corner + c, side.y), 0).rgb * nn.y
                  + texelFetch(probeMap, probeTexel(corner + c, side.z), 0).rgb * nn.z);
        all_ += w;
    }
    return sum / max(all_, 1e-6);
}
#endif
#endif
