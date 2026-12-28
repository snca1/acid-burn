// program/water.glsl: water, glass, ice, portals. Water only leaves its shape here, and
// program/translucent.glsl bends, colours and mirrors what is behind it; the rest is lit here.
#include "/lib/uniforms.glsl"
#include "/lib/space.glsl"
#include "/lib/move.glsl"
#ifdef VSH
in vec4 mc_Entity;
#if defined PORTAL_FRACTAL && !defined GB_HAND
in vec4 at_midBlock;
in vec2 mc_midTexCoord;
#define READS_VOXELS
#include "/lib/voxel.glsl"
// The opening a portal block belongs to: its middle and half its size, sideways and up (from the camera). The voxels know
// which blocks are the same portal; without them, or far away, each block is an opening of its own
vec4 openingOf(vec3 mid, bool alongX) {
    ivec3 v = ivec3(floor(boxOf(mid))), side = alongX ? ivec3(1, 0, 0) : ivec3(0, 0, 1), up = ivec3(0, 1, 0);
    vec2 lo = vec2(0.0), hi = vec2(0.0);
#ifdef COLOURED_LIGHT
    uint own = voxelAt(v);
    if (kindOf(own) == kLamp) {
        #define SAME(o) (kindOf(voxelAt(v + (o))) == kLamp && ((voxelAt(v + (o)) ^ own) & 0xFFFFFFu) == 0u)
        for (int i = 1; i < 22 && SAME(side * i); ++i) hi.x += 1.0;
        for (int i = 1; i < 22 && SAME(-side * i); ++i) lo.x += 1.0;
        for (int i = 1; i < 22 && SAME(up * i); ++i) hi.y += 1.0;
        for (int i = 1; i < 22 && SAME(-up * i); ++i) lo.y += 1.0;
    }
#endif
    return vec4(vec2(alongX ? mid.x : mid.z, mid.y) + (hi - lo) * 0.5, (hi + lo + 1.0) * 0.5);
}
#endif
flat out vec4 opening, sprite;
out float stands;  // how far a portal's skin has moved here
out vec2 uv, lm;
out vec3 pos, nrm;
out vec3 moved;  // how far the land's breath has carried it
out vec4 tint;
flat out int id;
void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lm = clamp(((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy - 0.03125) * 1.06667, 0.0, 1.0);
    tint = gl_Color;
    id = int(mc_Entity.x + 0.5);
    pos = worldOf((gl_ModelViewMatrix * gl_Vertex).xyz);
    nrm = normalize(mat3(gbufferModelViewInverse) * (gl_NormalMatrix * gl_Normal));
    opening = sprite = vec4(0.0);
    stands = 0.0;
#if defined PORTAL_FRACTAL && !defined GB_HAND
    if (id == 10014) {
        opening = openingOf(pos + at_midBlock.xyz / 64.0, abs(nrm.z) > 0.5);
        sprite = vec4(mc_midTexCoord, abs(gl_MultiTexCoord0.xy - mc_midTexCoord));
        // (its corners move too, so that it stands out of the frame from the side as well)
        bool alongX = abs(nrm.z) > 0.5;
        float out_ = skinAt(vec2(alongX ? pos.x : pos.z, pos.y) - opening.xy, opening.zw);
        stands = out_;
        if (alongX) pos.z += out_; else pos.x += out_;
    }
#endif
    vec3 go = vec3(0.0);
#ifndef GB_HAND
    go = swellAt(pos);
#endif
    moved = go;
    gl_Position = gl_ProjectionMatrix * (gbufferModelView * vec4(pos + go, 1.0));
    gl_Position.xy += jitter * 2.0 * gl_Position.w;
}
#endif
#ifdef FSH
#include "/lib/hyper.glsl"
#include "/lib/surface.glsl"
#include "/lib/sky.glsl"
#include "/lib/shadow.glsl"
#include "/lib/lighting.glsl"
#include "/lib/waves.glsl"
uniform sampler2D gtexture;
#ifdef PORTAL_FRACTAL
uniform sampler2D colortex11;
#include "/lib/portal.glsl"
#endif
in float stands;
flat in vec4 opening, sprite;  // sprite: a portal's texture in the atlas: its middle, half its size
in vec2 uv, lm;
in vec3 pos, nrm;
in vec3 moved;
in vec4 tint;
flat in int id;
/* RENDERTARGETS: 0,2,4 */
layout(location = 0) out vec4 outColour;
layout(location = 1) out vec4 outShape;
layout(location = 2) out vec4 outMatter;

void main() {
    vec3 n = normalize(nrm);
    if (dot(n, pos) > 0.0) n = -n;
    vec3 flat_ = n, place = pos + cameraPosition;
#ifndef GB_HAND
    if (id == 10010) {
        float rough = 0.0;
        if (abs(n.y) > 0.5) {
            n = waterNormal(pos, sign(n.y), rough);
            if (rainAmount > 0.0 && n.y > 0.0) n = rainedOn(n, place, length(pos), lm.y);
        } else n = fallNormal(pos, n);
        outColour = vec4(0.0);
        outShape = vec4(octOf(n), pack2(octOf(flat_)), pack2(lm));
        outMatter = vec4(1.0 - rough, 0.02, 0.0, float(MAT_WATER) / 255.0);
        return;
    }
#endif
#if defined PORTAL_FRACTAL && !defined GB_HAND
    if (id == 10014 && opening.z > 0.0) {
        bool alongX = abs(flat_.z) > 0.5;
        vec3 dir = normalize(pos);
        float into = max(abs(dot(dir, flat_)), 0.12);
        vec2 at = vec2(alongX ? pos.x : pos.z, pos.y), way = vec2(alongX ? dir.x : dir.z, dir.y) / into;
        // the blocks' corners are few: from there the look goes on to the smooth skin itself
        at -= opening.xy;
        float ahead = sign(alongX ? dir.z : dir.x), was = stands, dist = length(pos);
        vec2 from = at;
        for (int i = 0; i < 3; ++i) at = from + way * clamp((skinAt(at, opening.zw) - was) * ahead, -0.3, 0.3);
        at = clamp(at, -opening.zw * 0.9995, opening.zw * 0.9995);
        vec2 slope = skinSlope(at, opening.zw) * ahead;
        vec2 lens;
        vec4 veil = portalAt(at, opening.zw, way + slope * 0.8, sprite, lens);
        veil.rgb *= 1.0 + clamp(dot(slope, vec2(0.5, 1.1)), -0.45, 0.8);  // (its folds catch the light)
        // behind it: bent by the skin, by slow whirls in it and by the swirls' rims
        float t = flow * 0.7;
        vec2 whirl = vec2(sin(at.y * 2.7 + t + 1.3 * sin(at.x * 1.7 - t * 0.6)), cos(at.x * 2.4 - t * 0.8 + 1.3 * sin(at.y * 1.9 + t * 0.5)));
        vec2 bend = slope * 0.55 + whirl * 0.10 + vec2(-0.35, 0.6) * lens.x * 0.16;
        vec3 side = alongX ? vec3(1.0, 0.0, 0.0) : vec3(0.0, 0.0, 1.0);
        float size = gbufferProjection[1][1] * 0.5 / max(dist, 0.8) * portalBend;
        bend = (viewDirectionOf(side).xy * bend.x + viewDirectionOf(vec3(0.0, 1.0, 0.0)).xy * bend.y) * size;
        vec3 behind = behindPortal(gl_FragCoord.xy * pixelSize, bend, (0.035 + 0.05 * length(slope)) * size, pixelNoise());
        vec3 hue = mix(vec3(0.62, 0.28, 1.0), portalHue[0].rgb / max(max(portalHue[0].r, max(portalHue[0].g, portalHue[0].b)), 1e-3), portalHue[1].a);
        behind *= mix(vec3(1.0), hue * 1.15, 0.6) * 0.8;
        // (with something bright behind them the swirls glow more, so that they never drown in it)
        veil.rgb *= 1.0 + lens.y * min(luminance(behind) * 1.6 / (luminance(veil.rgb) + 0.02), 2.5) * portalClear;
        vec3 inside = throughAir(veil.rgb, pos) - throughAir(vec3(0.0), pos) * (1.0 - veil.a);
        if (isEyeInWater > 0) inside = throughEyes(inside, dist);
        outColour = vec4(max(inside + behind * (1.0 - veil.a), vec3(0.0)), 1.0);
        outShape = vec4(octOf(n), pack2(octOf(flat_)), pack2(lm));
        outMatter = vec4(0.0, 0.0, 0.0, float(MAT_MOVING) / 255.0);
        return;
    }
#endif
    vec4 c = texture(gtexture, uv) * tint;
    if (id >= 10011 && id <= 10014) c = texture(gtexture, uv) * vec4(tint.rgb, 1.0);
    if (c.a < 0.004) {
        if (id != 10013) discard;
        c = vec4(1.0, 1.0, 1.0, 0.0);
    }
    Seen s;
    s.albedo = toLinear(c.rgb); s.normal = n; s.flat_ = flat_; s.corner = 1.0;
    s.block = lm.x; s.sky = lm.y; s.smoothness = 0.5; s.reflectance = 0.04; s.glow = 0.0;
    s.mat = MAT_MOVING;
    bool glass = id >= 10011 && id <= 10013;
    vec2 push;
    float amount = intensity * vibePattern * groundPattern * (id == 10014 ? 1.0 : glass ? 0.5 : 0.0);
    vec4 t = vec4(0.0, 0.0, 0.5, 0.0);
    if (amount > 0.0 && c.a > 0.0) {
        Pattern p = patternOn(pos, flat_, uv, false, true, amount, push);
        t = vec4(p.hue, p.line, p.wave, amount);
    }
    // (lit where it really is: the shadow map moves too, and from its resting place the ice would lie in its own shadow)
    vec3 lit = litSurface(s, t, pos + moved, vec4(0.0, 0.0, 0.0, 1.0), pixelNoise());
    if (id == 10014) {
        // a portal is all pattern
        lit = s.albedo * 1.2 + rainbow(t.r) * (0.10 + 0.9 * waveOf(t.b)) * min(t.a, 1.0) * 0.55 + rainbow(t.r + 0.4) * t.g * min(t.a, 1.0) * 0.8;
        c.a = 0.85;
    }
    lit = throughAir(lit, pos);
    if (isEyeInWater > 0) lit = throughEyes(lit, length(pos));
    outColour = vec4(lit, c.a);
    outShape = vec4(octOf(n), pack2(octOf(flat_)), pack2(lm));
#ifdef GB_HAND
    outMatter = vec4(0.0, 0.0, 0.0, float(MAT_HAND) / 255.0);
#else
    outMatter = glass ? vec4(0.95, 0.04, 0.0, float(MAT_GLASS) / 255.0) : vec4(0.0, 0.0, 0.0, float(MAT_MOVING) / 255.0);
#endif
}
#endif
