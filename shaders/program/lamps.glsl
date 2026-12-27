// program/lamps.glsl (compute): finds every lamp in the box and notes it under its 8 x 8 x 8 blocks (lib/voxel.glsl).
// Lamps that nothing can see are left out, and glowing full blocks that touch (a lake of lava) count as one
// lamp to 4 x 4 x 4 blocks, or a lake alone would be thousands.
#include "/lib/uniforms.glsl"
#define READS_VOXELS
#include "/lib/voxel.glsl"
layout(local_size_x = 8, local_size_y = 8, local_size_z = 8) in;
const ivec3 workGroups = FOUND_GROUPS;
#if defined HARD_LAMPS || defined PROBES
layout(std430, binding = 1) buffer Found { uint found[]; };
shared uint some;       // is there anything in these blocks?
shared uint part[512];  // the glowing full blocks here that touch others and can be seen (0: none)
int placeOf(ivec3 p) { return p.x | p.y << 3 | p.z << 6; }
void find(ivec3 world) {
    int cell = foundCell(world);
    some = 0u;
    memoryBarrierShared(); barrier();
    if (gl_LocalInvocationIndex == 0u) found[cell] = 0u;
    // (the cells hang on the world, so that the same blocks stay together as you walk)
    ivec3 p = ivec3(gl_LocalInvocationID), corner = foundCorner(ivec3(gl_WorkGroupID)), v = corner + p;
    uint x = voxelAt(v);
    if (kindOf(x) != 0u) some = 1u;
    bool lamp = kindOf(x) >= kLamp, group = false;
    if (lamp && (isFull(x) || kindOf(x) == kLava)) {
        bool seen = false;
        for (int k = 0; k < 6; ++k) {
            ivec3 o = ivec3(0); o[k >> 1] = (k & 1) * 2 - 1;
            uint y = voxelAt(v + o);
            bool same = kindOf(y) == kindOf(x) && ((x ^ y) & 0xFFFFFFu) == 0u;
            group = group || same;
            seen = seen || !same && !isFull(y);
        }
        lamp = seen;
    }
    part[placeOf(p)] = lamp && group ? x : 0u;
    memoryBarrierShared(); memoryBarrierBuffer(); barrier();
    if (gl_LocalInvocationIndex == 0u && some != 0u) atomicOr(found[cell], 0x80000000u);
    if (!lamp) return;
    float lake = 0.0;
    if (group) {
        // the one nearest to the middle of them all stands for them
        ivec3 first = p & 4;
        vec3 mid = vec3(0.0);
        float many = 0.0;
        for (int i = 0; i < 64; ++i) {
            ivec3 o = first + ivec3(i & 3, i >> 2 & 3, i >> 4);
            uint y = part[placeOf(o)];
            if (y != 0u && ((x ^ y) & 0xFFFFFFu) == 0u) { mid += vec3(o); many += 1.0; }
        }
        mid /= many;
        lake = clamp((many - 2.0) / 10.0, 0.0, 1.0);
        float own = length(vec3(p) - mid);
        for (int i = 0; i < 64; ++i) {
            ivec3 o = first + ivec3(i & 3, i >> 2 & 3, i >> 4);
            uint y = part[placeOf(o)];
            if (y == 0u || ((x ^ y) & 0xFFFFFFu) != 0u) continue;
            float d = length(vec3(o) - mid);
            if (d < own - 1e-4 || abs(d - own) <= 1e-4 && placeOf(o) < placeOf(p)) return;
        }
    }
    uint i = atomicAdd(found[cell], 1u) & 0x7FFFFFFFu;
    if (i < uint(kFoundMost)) found[cell + 1 + int(i)] = lampEntry(p, strengthOf(colourOf(x)), lake);
}
void main() {
    ivec3 me = ivec3(gl_WorkGroupID), world = foundFirst() + me;
#if PROBE_TURNS > 1
    // (far from you they take turns, but what is new in the box is always looked at)
    ivec3 off = abs(me * 8 + 4 - kVoxels / 2), before = world - (ivec3(floor(previousCameraPosition)) - kVoxels / 2 >> 3);
    bool known = all(greaterThanEqual(before, ivec3(0))) && all(lessThan(before, kFound));
    if (known && max(off.x, off.z) > 72 && (world.x + world.y * 5 + world.z * 3 + frameCounter & 0xFFFFFF) % PROBE_TURNS != 0) return;
#endif
    find(world);
}
#else
void main() {}
#endif
