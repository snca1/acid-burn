// lib/voxel.glsl: coloured block light. A box of 128 x 64 x 128 blocks around you: the shadow pass
// notes what is in each (program/shadow.glsl: rgb a lamp's colour, a what it is), and each frame
// light spreads one block farther (program/floodfill.glsl), round corners and through stained glass.
const ivec3 kVoxels = ivec3(128, 64, 128);
const float kLamp = 0.25, kTint = 0.5, kWall = 1.0;
ivec3 voxelOf(vec3 pos) { return ivec3(floor(pos + fract(cameraPosition))) + kVoxels / 2; }
bool inVoxels(ivec3 v) { return all(greaterThanEqual(v, ivec3(0))) && all(lessThan(v, kVoxels)); }

#ifdef READS_FLOOD
uniform sampler3D floodA, floodB;
// the light at a place: rgb as it spread, fading out at the edge of the box
vec4 floodAt(vec3 pos) {
    vec3 at = (pos + fract(cameraPosition) + vec3(kVoxels / 2)) / vec3(kVoxels);
    vec3 e = min(at, 1.0 - at) * vec3(kVoxels);
    float in_ = clamp(min(e.x, min(e.y, e.z)) / 6.0 - 0.2, 0.0, 1.0);
    if (in_ <= 0.0) return vec4(0.0);
    vec3 c = (frameCounter & 1) == 0 ? texture(floodA, at).rgb : texture(floodB, at).rgb;
    return vec4(c, in_);
}
#endif
