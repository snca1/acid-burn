// program/floodfill.glsl (compute): block light spreads by one block a frame (lib/voxel.glsl). Two
// images take turns: the last frame's is read, this frame's written, moved as you moved.
#include "/lib/uniforms.glsl"
#define READS_VOXELS
#include "/lib/voxel.glsl"
layout(local_size_x = 8, local_size_y = 8, local_size_z = 8) in;
const ivec3 workGroups = SPREAD_GROUPS;
layout(rgba16f) uniform image3D floodImgA, floodImgB;
bool even = (frameCounter & 1) == 0;
vec3 before(ivec3 v) {
    if (!inVoxels(v)) return vec3(0.0);
    return even ? imageLoad(floodImgB, v).rgb : imageLoad(floodImgA, v).rgb;
}
void main() {
#ifdef COLOURED_LIGHT
    ivec3 v = ivec3(gl_GlobalInvocationID), w = v + ivec3(floor(cameraPosition) - floor(previousCameraPosition));
#if SPREAD_TURNS > 1
    // (far from you it is not every block's turn each frame, only moved along)
    ivec3 part = ivec3(gl_WorkGroupID), off = abs(v - kVoxels / 2);
    if (max(off.x, off.z) > 64 && (part.x + part.y * 2 + part.z * 3 + frameCounter) % SPREAD_TURNS != 0) {
        vec3 kept = before(w);
        if (even) imageStore(floodImgA, v, vec4(kept, 1.0)); else imageStore(floodImgB, v, vec4(kept, 1.0));
        return;
    }
#endif
    uint x = voxelAt(v), kind = kindOf(x);
    vec3 own = colourOf(x);
    vec3 c = vec3(0.0);
    if (kind != kWall) {
        c = before(w) + before(w + ivec3(1, 0, 0)) + before(w - ivec3(1, 0, 0)) + before(w + ivec3(0, 1, 0))
          + before(w - ivec3(0, 1, 0)) + before(w + ivec3(0, 0, 1)) + before(w - ivec3(0, 0, 1));
        c *= (1.0 - 0.015 / spreadReach) / 7.0;
        if (kind == kTint) c *= own;
        else if (kind >= kOre) c = max(c, own * own * 4.0);
    }
    if (any(isnan(c))) c = vec3(0.0);
    if (even) imageStore(floodImgA, v, vec4(c, 1.0)); else imageStore(floodImgB, v, vec4(c, 1.0));
#endif
}
