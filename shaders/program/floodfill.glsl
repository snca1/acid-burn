// program/floodfill.glsl (compute): block light spreads by one block a frame (lib/voxel.glsl). Two
// images take turns: the last frame's is read, this frame's written, moved as you moved.
#include "/lib/uniforms.glsl"
#include "/lib/voxel.glsl"
layout(local_size_x = 8, local_size_y = 8, local_size_z = 8) in;
const ivec3 workGroups = ivec3(16, 8, 16);
layout(rgba8) uniform readonly image3D voxelImg;
layout(rgba16f) uniform image3D floodImgA, floodImgB;
bool even = (frameCounter & 1) == 0;
vec3 before(ivec3 v) {
    if (!inVoxels(v)) return vec3(0.0);
    return even ? imageLoad(floodImgB, v).rgb : imageLoad(floodImgA, v).rgb;
}
void main() {
#ifdef COLOURED_LIGHT
    ivec3 v = ivec3(gl_GlobalInvocationID), w = v + ivec3(floor(cameraPosition) - floor(previousCameraPosition));
    vec4 here = imageLoad(voxelImg, v);
    vec3 c = vec3(0.0);
    if (here.a < 0.9) {
        c = before(w) + before(w + ivec3(1, 0, 0)) + before(w - ivec3(1, 0, 0)) + before(w + ivec3(0, 1, 0))
          + before(w - ivec3(0, 1, 0)) + before(w + ivec3(0, 0, 1)) + before(w - ivec3(0, 0, 1));
        c *= 0.985 / 7.0;
        if (here.a > 0.4) c *= here.rgb;
        else if (here.a > 0.1) c = max(c, here.rgb * here.rgb * 4.0);
    }
    if (any(isnan(c))) c = vec3(0.0);
    if (even) imageStore(floodImgA, v, vec4(c, 1.0)); else imageStore(floodImgB, v, vec4(c, 1.0));
#endif
}
