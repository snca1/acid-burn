// program/dh.glsl: Distant Horizons' far land and water, past the chunks the game has loaded.
// It has no textures: a colour and a kind of material for each block. It fills the same buffers as
// program/gbuffers.glsl and water.glsl, so everything after them treats it like the rest (its depth:
// lib/space.glsl, depthAt).
//   DH_WATER    water, and see-through blocks
//   DH_GENERIC  what Distant Horizons draws besides (far beacon beams)
#include "/lib/uniforms.glsl"
#include "/lib/space.glsl"

#ifdef VSH
out vec2 lm;
out vec3 pos, nrm;
out vec4 tint;
flat out int what;
void main() {
    lm = clamp((gl_MultiTexCoord2.xy - 0.03125) * 1.06667, 0.0, 1.0);
    tint = gl_Color;
    what = dhMaterialId;
    vec4 view = gl_ModelViewMatrix * gl_Vertex;
    pos = worldOf(view.xyz);
    nrm = mat3(gbufferModelViewInverse) * (gl_NormalMatrix * gl_Normal);
    gl_Position = gl_ProjectionMatrix * view;
    gl_Position.xy += jitter * 2.0 * gl_Position.w;
}
#endif

#ifdef FSH
#include "/lib/hyper.glsl"
#include "/lib/move.glsl"
#include "/lib/surface.glsl"
in vec2 lm;
in vec3 pos, nrm;
in vec4 tint;
flat in int what;
#ifdef DH_WATER
#include "/lib/sky.glsl"
#include "/lib/shadow.glsl"
#include "/lib/lighting.glsl"
#include "/lib/waves.glsl"
/* RENDERTARGETS: 0,2,4 */
layout(location = 0) out vec4 outColour;
layout(location = 1) out vec4 outShape;
layout(location = 2) out vec4 outMatter;
#else
/* RENDERTARGETS: 1,2,3,4 */
layout(location = 0) out vec4 outColour;
layout(location = 1) out vec4 outShape;
layout(location = 2) out vec4 outPattern;
layout(location = 3) out vec4 outMatter;
#endif

void main() {
    vec3 n = normalize(nrm), place = pos + cameraPosition;
#ifndef DH_GENERIC
    // near you the game's own blocks stand here: it draws as far down as it does sideways. (a ragged
    // edge, that the anti-aliasing softens)
    if (max(length(pos.xz), abs(pos.y) + 12.0) < far * (0.80 + 0.12 * pixelNoise())) discard;
#endif
#ifdef DH_WATER
    // (behind the game's own blocks. depthtex0: this runs before Iris fills depthtex1)
    if (texelFetch(depthtex0, ivec2(gl_FragCoord.xy), 0).r < 1.0) discard;
    outShape = vec4(octOf(n), pack2(octOf(n)), pack2(lm));
    if (what == DH_BLOCK_WATER) {
        if (dot(n, pos) > 0.0) n = -n;
        float rough = 0.0;
        vec3 w = abs(n.y) > 0.5 ? waterNormal(pos, sign(n.y), rough) : n;
        outColour = vec4(0.0);
        outShape = vec4(octOf(w), pack2(octOf(n)), pack2(lm));
        outMatter = vec4(1.0 - rough, 0.02, 0.0, float(MAT_WATER) / 255.0);
        return;
    }
    Seen s;
    s.albedo = toLinear(tint.rgb); s.normal = n; s.flat_ = n; s.corner = 1.0;
    s.block = lm.x; s.sky = lm.y; s.smoothness = 0.5; s.reflectance = 0.04; s.glow = 0.0;
    s.mat = MAT_MOVING;
    vec3 lit = throughAir(litSurface(s, vec4(0.0), pos, vec4(0.0, 0.0, 0.0, 1.0), pixelNoise()), pos);
    if (isEyeInWater > 0) lit = throughEyes(lit, length(pos));
    outColour = vec4(lit, tint.a);
    outMatter = vec4(0.0, 0.0, 0.0, float(MAT_MOVING) / 255.0);
#elif defined DH_GENERIC
    outColour = vec4(tint.rgb, 1.0);
    outShape = vec4(octOf(n), pack2(octOf(n)), pack2(lm));
    outPattern = vec4(0.0, 0.0, 0.5, 0.0);
    outMatter = vec4(0.1, 0.04, 1.0, float(MAT_MOVING) / 255.0);
#else
    bool leaves = what == DH_BLOCK_LEAVES;
    vec3 c = tint.rgb;
    // grain, where a texture would be: four to a block near by, one farther out, none in the distance
    float dist = length(pos), grain = 1.0 - smoothstep(500.0, 1400.0, dist);
    if (grain > 0.0) {
        vec3 q = place - n * 0.01;
        float fine = randomOf(floor(q.xz * 4.0) + floor(q.y * 4.0) * 17.0), wide = randomOf(floor(q.xz) + floor(q.y) * 13.0 + 7.0);
        c *= 1.0 + ((fine - 0.5) * (1.0 - smoothstep(120.0, 350.0, dist)) + (wide - 0.5) * 0.7) * grain * (leaves ? 0.45 : 0.22);
    }
    vec2 push;
    float amount = intensity * vibePattern * groundPattern;
    Pattern p = patternOn(pos, n, vec2(0.0), false, true, amount, push);
    outColour = vec4(clamp(c, 0.0, 1.0), 1.0);
    outShape = vec4(octOf(n), pack2(octOf(n)), pack2(lm));
    outPattern = vec4(fract(p.hue), p.line, p.wave, amount);
    outMatter = vec4(leaves ? 0.25 : 0.12, 0.04, what == DH_BLOCK_LAVA ? 1.0 : what == DH_BLOCK_ILLUMINATED ? 0.8 : 0.0, float(leaves ? MAT_PLANT : MAT_SOLID) / 255.0);
#endif
}
#endif
