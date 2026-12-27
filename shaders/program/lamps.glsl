// program/lamps.glsl (compute): finds every lamp in the box and notes it under its 8 x 8 x 8 blocks (lib/voxel.glsl).
// Lamps that nothing can see are left out, and glowing full blocks that touch (a lake of lava) count as one
// lamp to 4 x 4 x 4 blocks, or a lake alone would be thousands.
#include "/lib/uniforms.glsl"
#define READS_VOXELS
#include "/lib/voxel.glsl"
layout(local_size_x = 8, local_size_y = 8, local_size_z = 8) in;
const ivec3 workGroups = ivec3(17, 9, 17);
#if defined HARD_LAMPS || defined PROBES
layout(std430, binding = 1) buffer Found { uint found[]; };
shared uint part[512];  // the glowing full blocks here that touch others and can be seen (0: none)
int placeOf(ivec3 p) { return p.x | p.y << 3 | p.z << 6; }
void main() {
    int cell = foundCell(ivec3(gl_WorkGroupID));
    if (gl_LocalInvocationIndex == 0u) found[cell] = 0u;
    // (the cells hang on the world, so that the same blocks stay together as you walk)
    ivec3 p = ivec3(gl_LocalInvocationID), corner = foundCorner(ivec3(gl_WorkGroupID)), v = corner + p;
    uint x = voxelAt(v);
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
    uint i = atomicAdd(found[cell], 1u);
    if (i < uint(kFoundMost)) found[cell + 1 + int(i)] = lampEntry(v, strengthOf(colourOf(x)), lake);
}
#else
void main() {}
#endif
