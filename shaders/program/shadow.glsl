// program/shadow.glsl: the world as the sun sees it. On the way, each block near you is noted in a
// box of voxels, for the coloured block light (lib/voxel.glsl).
#include "/lib/uniforms.glsl"
#include "/lib/move.glsl"
#include "/lib/shadow.glsl"
#include "/lib/voxel.glsl"
#ifdef VSH
layout(r32ui) uniform uimage3D voxelImg;
uniform sampler2D gtexture;
uniform int renderStage;
in vec4 mc_Entity;
in vec4 at_midBlock;
in vec2 mc_midTexCoord;
out vec2 uv;
out vec4 tint;
flat out int id;

// the colour a lamp's light has: its texture's own, unless the texture says little about it
vec3 lampColour(int id) {
    if (id == 10050 || id == 10058) return vec3(1.0, 0.50, 0.16);
    if (id == 10051 || id == 10059) return vec3(0.12, 0.62, 1.0);
    if (id == 10052) return vec3(1.0, 0.08, 0.04);
    if (id == 10053) return vec3(0.75, 0.88, 1.0);
    if (id == 10054) return vec3(1.0, 0.66, 0.28);
    if (id == 10055) return vec3(0.62, 0.18, 1.0);
    if (id == 10056) return vec3(0.35, 1.0, 0.45);
    if (id == 10057) return vec3(0.30, 1.0, 0.45);
    if (id == 10031) return vec3(1.0, 0.30, 0.05);
#ifdef PORTAL_FRACTAL
    if (id == 10014) { vec3 c = portalHue[0].rgb + portalHue[1].rgb * 0.35; return c / max(c.r, max(c.g, c.b)); }
#else
    if (id == 10014) return vec3(0.60, 0.12, 1.0);
#endif
    vec3 c = toLinear(textureLod(gtexture, mc_midTexCoord, 4.0).rgb * gl_Color.rgb);
    c /= max(max(c.r, max(c.g, c.b)), 1e-3);
    return clamp(mix(vec3(luminance(c)), c, 1.6), 0.02, 1.0);
}

void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    tint = gl_Color;
    id = int(mc_Entity.x + 0.5);
    vec3 pos = (shadowModelViewInverse * (gl_ModelViewMatrix * gl_Vertex)).xyz;
    bool fire = id == 10058 || id == 10059;
    bool terrain = renderStage == MC_RENDER_STAGE_TERRAIN_SOLID || renderStage == MC_RENDER_STAGE_TERRAIN_CUTOUT
        || renderStage == MC_RENDER_STAGE_TERRAIN_CUTOUT_MIPPED || renderStage == MC_RENDER_STAGE_TERRAIN_TRANSLUCENT;
    vec3 go = swellAt(pos);
    if (terrain) {
        vec3 centre = at_midBlock.xyz / 64.0;
        go += plantAt(pos, centre, id);
#ifdef COLOURED_LIGHT
        ivec3 v = ivec3(floor(boxOf(pos + centre)));
        if (inVoxels(v)) {
            int shines = 0;
    #ifdef IRIS_FEATURE_BLOCK_EMISSION_ATTRIBUTE
            shines = int(at_midBlock.w + 0.5);
    #endif
            if (shines == 0 && (id == 10031 || id >= 10050 && id < 10060)) shines = 14;
            bool through = id >= 10001 && id <= 10014 || fire;
            // (a full block has corners at its very edge, high up: a slab, a carpet or a fence has not)
            // (and of a ceiling only the lower side is ever drawn)
            bool full = (centre.y < -0.49 || gl_Normal.y < -0.5 && centre.y > 0.49) && abs(centre.x) > 0.49 && abs(centre.z) > 0.49;
            bool top = gl_Normal.y > 0.5;
            float sky = clamp((gl_TextureMatrix[1] * gl_MultiTexCoord1).y * 1.0667 - 0.0333, 0.0, 1.0);
            uint x = 0u;
            if (shines > 0) x = voxelOf(id == 10031 ? kLava : kLamp, full && !through, top, sky, lampColour(id) * float(shines) / 15.0);
    #ifdef GLOWING_ORES
            else if (id >= 10040 && id < 10050) x = voxelOf(kOre, true, top, sky, oreColour(id - 10040) * min(0.26 * sqrt(oreGlow), 0.5));
    #endif
            else if (id == 10012) x = voxelOf(kTint, false, top, sky, toLinear(textureLod(gtexture, mc_midTexCoord, 4.0).rgb));
            else if (full && !through) x = voxelOf(kWall, true, top, sky, toLinear(textureLod(gtexture, mc_midTexCoord, 4.0).rgb * gl_Color.rgb));
            if (x != 0u) imageAtomicMax(voxelImg, v, x);
            // (the sky's light belongs to the air in front: a thin wall has day on one side and night on the other)
            ivec3 air = v + ivec3(round(gl_Normal));
            if (full && !through && inVoxels(air)) imageAtomicMax(voxelImg, air, voxelOf(0u, false, false, sky, vec3(0.0)));
        }
#endif
    }
    gl_Position = vec4(shadowMapOf(shadowClipOf(pos + go)) * 2.0 - 1.0, 1.0);
    if (fire) gl_Position = vec4(vec3(2.0), 1.0);  // (flames are light: they cast no shadow)
}
#endif
#ifdef FSH
uniform sampler2D gtexture;
in vec2 uv;
in vec4 tint;
flat in int id;
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColour;
void main() {
    vec4 c = texture(gtexture, uv) * vec4(tint.rgb, 1.0);
    if (id == 10010) { outColour = vec4(1.0, 1.0, 1.0, 0.3); return; }  // (water: lib/shadow.glsl knows it by this)
    if (id == 10013 && c.a < 0.5) discard;
    if (c.a < 0.1) discard;
    vec3 dye = toLinear(c.rgb);
    dye /= max(max(dye.r, max(dye.g, dye.b)), 0.05);
    outColour = vec4(mix(vec3(1.0), dye * dye, clamp(c.a * 1.6, 0.0, 1.0)), 1.0);
}
#endif
