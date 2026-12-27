// program/lamps.glsl (compute): each block keeps the four lamps that light it most (lib/voxel.glsl). It asks its six
// neighbours which they know, so word of a new lamp travels a block a frame, and never through a wall.
#include "/lib/uniforms.glsl"
#define READS_VOXELS
#include "/lib/voxel.glsl"
layout(local_size_x = 8, local_size_y = 8, local_size_z = 8) in;
const ivec3 workGroups = ivec3(16, 8, 16);
#if defined HARD_LAMPS || defined PROBES
layout(rgba32ui) uniform uimage3D lampsImgA, lampsImgB;
bool even = (frameCounter & 1) == 0;
ivec3 me;
uvec4 best = uvec4(0u);
vec4 much = vec4(0.0);
void hear(uint id) {
    if (id == 0u || any(equal(best, uvec4(id)))) return;
    ivec3 l = lampBox(id);
    uint x = voxelAt(l);
    if (kindOf(x) < kLamp) return;  // (it is gone)
    // (the last factor: of lamps equally near always the same ones stay)
    float w = lampWeight(strengthOf(colourOf(x)), length(vec3(l - me))) * (1.0 + 0.001 * fract(float(id) * 0.618034));
    if (w <= much.w) return;
    if (w > much.x) { much = vec4(w, much.xyz); best = uvec4(id, best.xyz); }
    else if (w > much.y) { much = vec4(much.x, w, much.yz); best = uvec4(best.x, id, best.yz); }
    else if (w > much.z) { much = vec4(much.xy, w, much.z); best = uvec4(best.xy, id, best.z); }
    else { much.w = w; best.w = id; }
}
void ask(ivec3 v) {
    if (!inVoxels(v)) return;
    uvec4 l = even ? imageLoad(lampsImgB, v) : imageLoad(lampsImgA, v);
    for (int i = 0; i < 4 && l[i] != 0u; ++i) hear(l[i]);
}
void main() {
    me = ivec3(gl_GlobalInvocationID);
    uint x = voxelAt(me);
    bool lamp = kindOf(x) >= kLamp;
    if (lamp) hear(lampId(me));
    if (lamp || !isFull(x)) {
        ivec3 w = me + ivec3(floor(cameraPosition) - floor(previousCameraPosition));
        ask(w);
        ask(w + ivec3(1, 0, 0)); ask(w - ivec3(1, 0, 0));
        ask(w + ivec3(0, 1, 0)); ask(w - ivec3(0, 1, 0));
        ask(w + ivec3(0, 0, 1)); ask(w - ivec3(0, 0, 1));
    }
    if (even) imageStore(lampsImgA, me, best); else imageStore(lampsImgB, me, best);
}
#else
void main() {}
#endif
