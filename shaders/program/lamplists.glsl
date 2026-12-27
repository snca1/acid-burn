// program/lamplists.glsl (compute): for each 4 x 4 x 4 blocks, every lamp whose light can get there (lib/voxel.glsl).
#include "/lib/uniforms.glsl"
#include "/lib/voxel.glsl"
layout(local_size_x = 4, local_size_y = 4, local_size_z = 4) in;
const ivec3 workGroups = ivec3(8, 4, 8);
#if defined HARD_LAMPS || defined PROBES
layout(std430, binding = 1) readonly buffer Found { uint found[]; };
layout(std430, binding = 2) buffer Lists { uint lists[]; };
void main() {
    ivec3 me = ivec3(gl_GlobalInvocationID);
    vec3 lo = vec3(me * 4), hi = lo + 4.0;
    int cell = listCell(me), many = 0;
    ivec3 shift = boxCorner() & 7;
    ivec3 a = max(me * 4 - 16 + shift >> 3, ivec3(0)), b = min(me * 4 + 19 + shift >> 3, kFound - 1);
    for (int z = a.z; z <= b.z; ++z) for (int y = a.y; y <= b.y; ++y) for (int x = a.x; x <= b.x; ++x) {
        int from = foundCell(ivec3(x, y, z)), n = min(int(found[from]), kFoundMost);
        for (int i = 1; i <= n; ++i) {
            uint e = found[from + i];
            vec3 at = vec3(entryBox(e)) + 0.5;
            float left = levelAt(entryLevel(e), length(at - clamp(at, lo, hi)));
            if (left <= 0.0) continue;
            if (many < kListMost) { lists[cell + 1 + many++] = e; continue; }
            // (full: the one that matters least here goes)
            int worst = 0;
            float least = left;
            for (int k = 1; k <= kListMost; ++k) {
                uint o = lists[cell + k];
                vec3 p = vec3(entryBox(o)) + 0.5;
                float l = levelAt(entryLevel(o), length(p - clamp(p, lo, hi)));
                if (l < least) { least = l; worst = k; }
            }
            if (worst > 0) lists[cell + worst] = e;
        }
    }
    lists[cell] = uint(many);
}
#else
void main() {}
#endif
