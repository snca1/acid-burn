// program/gbuffers.glsl: everything solid: blocks, creatures, your hand, particles, lines.
//   breathing  plants, leaves and the land itself move (lib/move.glsl), textures swim on their blocks
//   relief     parallax, for resource packs with height maps
//   pattern    the hyperbolic tiling on this surface: into colortex3 for lib/lighting.glsl to
//              colour, and into the normal, so the light catches it as if it were embossed
//   GB_LATE    what the game blends (see-through creatures, eyes, lightning, outlines). It draws those once
//              the solid world is lit, so they light themselves here, into colortex0. What does come
//              earlier is simply lit again by program/light.glsl
#include "/lib/uniforms.glsl"
#include "/lib/space.glsl"
#include "/lib/move.glsl"

#ifdef VSH
in vec4 mc_Entity;
in vec4 at_tangent;
in vec4 at_midBlock;
in vec2 mc_midTexCoord;
out vec2 uv, lm;
out vec3 pos, nrm;
out vec4 tint, tang;
flat out vec4 tile;   // the texture's place in the atlas: corner, size
flat out ivec2 what;  // block id, light it gives (0..15)
void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lm = clamp(((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy - 0.03125) * 1.06667, 0.0, 1.0);
    tint = gl_Color;
    pos = worldOf((gl_ModelViewMatrix * gl_Vertex).xyz);
    nrm = mat3(gbufferModelViewInverse) * (gl_NormalMatrix * gl_Normal);
    nrm = dot(nrm, nrm) > 1e-6 ? normalize(nrm) : vec3(0.0, 1.0, 0.0);
    tang = vec4(0.0);
    tile = vec4(0.0, 0.0, 1.0, 1.0);
    what = ivec2(0);
#if defined GB_BASIC
    gl_Position = gl_ProjectionMatrix * gl_ModelViewMatrix * gl_Vertex;
    // (added after: Iris makes lines wide in the line above. The outline of a block goes with the block)
    gl_Position += gl_ProjectionMatrix * (gbufferModelView * vec4(swellAt(pos), 0.0));
#else
    vec3 go = vec3(0.0);
    #if defined GB_TERRAIN || defined GB_ENTITY
    tang = vec4(mat3(gbufferModelViewInverse) * (gl_NormalMatrix * at_tangent.xyz), at_tangent.w);
    #endif
    #ifdef GB_TERRAIN
    what.x = int(mc_Entity.x + 0.5);
    #ifdef IRIS_FEATURE_BLOCK_EMISSION_ATTRIBUTE
    what.y = int(at_midBlock.w + 0.5);
    #endif
    if (what.y == 0 && (what.x == 10031 || what.x >= 10050 && what.x < 10060)) what.y = 14;
    vec2 half_ = abs(gl_MultiTexCoord0.xy - mc_midTexCoord);
    tile = vec4(mc_midTexCoord - half_, half_ * 2.0);
    go += plantAt(pos, at_midBlock.xyz / 64.0, what.x);
    #endif
    #ifndef GB_HAND
    go += swellAt(pos);
    #endif
    gl_Position = gl_ProjectionMatrix * (gbufferModelView * vec4(pos + go, 1.0));
#endif
    gl_Position.xy += jitter * 2.0 * gl_Position.w;
}
#endif

#ifdef FSH
#include "/lib/hyper.glsl"
#include "/lib/surface.glsl"
#ifdef GB_LATE
#include "/lib/sky.glsl"
#include "/lib/shadow.glsl"
#include "/lib/lighting.glsl"
#endif
uniform sampler2D gtexture, normals, specular;
#if defined GB_BLOCK && !defined GB_LATE && defined PORTAL_FRACTAL
#define END_PORTALS
#define READS_VOXELS
#include "/lib/voxel.glsl"
#include "/lib/endportal.glsl"
uniform int blockEntityId;
#endif
uniform vec4 entityColor;
in vec2 uv, lm;
in vec3 pos, nrm;
in vec4 tint, tang;
flat in vec4 tile;
flat in ivec2 what;

// (the target comment is in each wrapper in world0, world-1 and world1)
layout(location = 0) out vec4 outColour;
layout(location = 1) out vec4 outShape;
layout(location = 2) out vec4 outPattern;
layout(location = 3) out vec4 outMatter;
#ifdef GB_LATE
layout(location = 4) out vec4 outLit;
#endif

void main() {
    vec3 n = normalize(nrm), flat_ = n;
    vec4 c = tint;
    float corner = 1.0, smooth_ = 0.12, f0 = 0.04, glow = 0.0, amount = 0.0;
    int mat = MAT_SOLID;
    vec4 pattern = vec4(0.0, 0.0, 0.5, 0.0);
    vec2 push = vec2(0.0);
    Pattern p = Pattern(0.0, 0.0, 0.5, 0.0);

#ifdef END_PORTALS
    if (blockEntityId == 10060 || blockEntityId == 10061) {
        bool level = abs(flat_.y) > 0.5, alongX = abs(flat_.z) > 0.5;
        vec3 dir = normalize(pos);
        vec4 opening = endOpening(pos - flat_ * 0.1, blockEntityId == 10061, level, alongX);
        float into = max(abs(dot(dir, flat_)), 0.12), ahead = level ? sign(dir.y) : sign(alongX ? dir.z : dir.x);
        vec2 from = (level ? pos.xz : vec2(alongX ? pos.x : pos.z, pos.y)) - opening.xy, at = from;
        vec2 way = (level ? dir.xz : vec2(alongX ? dir.x : dir.z, dir.y)) / into;
        // its skin moves like a nether portal's, slower and only inward: the frame hides its sides
        for (int i = 0; i < 3; ++i) at = from + way * clamp(0.15 * portalWave + skinAt(at, opening.zw) * ahead, 0.0, 0.5);
        at = clamp(at, -opening.zw * 0.9995, opening.zw * 0.9995);
        vec2 slope = skinSlope(at, opening.zw) * ahead;
        vec3 light = endPortalAt(at, opening.zw, way + slope * 1.2) * portalGlow;
        light *= 1.0 + clamp(dot(slope, vec2(0.6, 1.0)), -0.4, 0.8);
        light += vec3(0.02, 0.11, 0.10) * dot(slope, slope) * 0.25 * portalGlow;  // (a sheen on its folds)
        outColour = vec4(pow(light, vec3(1.0 / 2.2)), 1.0);
        outShape = vec4(octOf(flat_), pack2(octOf(flat_)), pack2(vec2(0.0)));
        outPattern = vec4(0.0, 0.0, 0.5, 0.0);
        outMatter = vec4(0.1, 0.02, 1.0, float(MAT_MOVING) / 255.0);
        return;
    }
#endif
#ifndef GB_BASIC
    bool plant = what.x >= 10001 && what.x <= 10005;
    if (!gl_FrontFacing && plant) n = -n;
    #if defined GB_HAND
    amount = intensity * handPattern; mat = MAT_HAND;
    #elif defined GB_ENTITY
    amount = intensity * mobPattern; mat = MAT_MOVING;
    #elif defined GB_TERRAIN
    amount = intensity * vibePattern * groundPattern;
    if (plant) mat = MAT_PLANT;
    #else
    mat = MAT_MOVING;
    #endif
    #ifdef GB_BLOCK
    amount = intensity * vibePattern * groundPattern;
    #endif
    #ifdef GB_TERRAIN
    const bool still = true;
    #else
    const bool still = false;
    #endif
    #if !defined GB_PARTICLE && !defined GB_GLOW
    p = patternOn(pos, flat_, uv, plant, still, amount, push);
    #endif

    vec2 tc = uv, dx = dFdx(uv), dy = dFdy(uv);
    mat3 tbn = mat3(1.0);
    bool framed = dot(tang.xyz, tang.xyz) > 0.01;
    if (framed) { vec3 t = normalize(tang.xyz - flat_ * dot(tang.xyz, flat_)); tbn = mat3(t, cross(t, flat_) * (tang.w < 0.0 ? -1.0 : 1.0), flat_); }
    #ifdef GB_TERRAIN
    float dist = length(pos);
    vec2 in_ = clamp((uv - tile.xy) / tile.zw, 0.0, 1.0);
    if (framed && !plant && intensity * textureBreath > 0.0 && dist < 120.0) {
        // the texture swims. On natural ground it flows from one block into the next; elsewhere it
        // stands still at the block's edges, so that nothing shows a seam
        vec3 m = abs(flat_), off = m.y > 0.55 ? vec3(push.x, 0.0, push.y) : m.x > m.z ? vec3(0.0, push.y, push.x) : vec3(push, 0.0);
        off *= 1.0 - smoothstep(60.0, 120.0, dist);
        vec2 go = vec2(dot(off, tbn[0]), dot(off, tbn[1])), hold = clamp(in_ * (1.0 - in_) * 4.0, 0.0, 1.0);
        if (what.x == 10031) hold = vec2(1.0);
        else if (what.x == 10030) hold = m.y > 0.55 ? vec2(1.0) : vec2(1.0, hold.y);
        in_ = in_ + go * hold;
    }
    #if defined RELIEF && defined MC_NORMAL_MAP
    float close = 1.0 - smoothstep(18.0, 35.0, dist);
    if (framed && !plant && close > 0.0) {
        vec3 v = -normalize(pos) * tbn;
        float deep = reliefDepth * close * (1.0 + 0.6 * breath * min(intensity, 1.5)), h = 1.0;
        vec2 shift = -v.xy / max(v.z, 0.25) * deep / 24.0;
        for (int i = 0; i < 24; ++i) {
            float at = textureGrad(normals, tile.xy + fract(in_) * tile.zw, dx, dy).a;
            if (at <= 0.0 || at >= h) break;
            h -= 1.0 / 24.0;
            in_ += shift;
        }
    }
    #endif
    if (!plant) {
        vec2 e = 0.5 / vec2(textureSize(gtexture, 0));  // (half a texel, or the neighbour in the atlas shows)
        vec2 inside = in_ == clamp(in_, 0.0, 1.0) ? in_ : fract(in_);
        tc = clamp(tile.xy + inside * tile.zw, tile.xy + min(e, tile.zw * 0.5), tile.xy + tile.zw - min(e, tile.zw * 0.5));
    }
    #endif

    vec4 t = textureGrad(gtexture, tc, dx, dy);
    #ifdef GB_TERRAIN
    if (t.a < 0.1) discard;
    c.rgb = t.rgb * tint.rgb; corner = tint.a;
    #else
    c = t * tint;
    #ifdef GB_BEAM
    if (c.a < 0.6) discard;
    #endif
    #ifdef GB_LATE
    if (c.a < 0.02) discard;
    #else
    if (c.a < 0.1) discard;
    #endif
    c.rgb = mix(c.rgb, entityColor.rgb, entityColor.a);
    #endif

    // --- what it is made of
    float light = luminance(t.rgb), peak = max(t.r, max(t.g, t.b));
    if (what.x == 10020) { smooth_ = 0.55 + 0.3 * light; f0 = 0.92; }
    else if (what.x == 10021) { smooth_ = 0.55 + 0.25 * light; f0 = 0.05; }
    else if (what.x == 10022) { smooth_ = 0.80; f0 = 0.12; }
    else if (plant) smooth_ = 0.25;
    if (what.y > 0) glow = float(what.y) / 15.0 * (what.x == 10031 ? 1.0 : smoothstep(0.30, 0.85, peak));
    #ifdef GLOWING_ORES
    if (what.x >= 10040 && what.x < 10050) {
        // (strong in the dark, hardly there in the light, and breathing, each block in its own time)
        vec4 ore = oreGlowAt(what.x - 10040, t.rgb);
        float dark = 1.0 - smoothstep(0.15, 0.95, max(lm.x, lm.y)), own = dot(floor(pos + cameraPosition - flat_ * 0.5), vec3(1.7, 2.9, 2.3));
        c.rgb = mix(c.rgb, ore.rgb * (0.55 + 0.45 * peak), ore.a * mix(0.15, 0.80, dark));
        glow = max(glow, ore.a * oreGlow * mix(0.06, 0.42, dark) * (0.85 + 0.15 * sin(flow * 0.9 + own)));
    }
    #endif
    #if defined MC_NORMAL_MAP && (defined GB_TERRAIN || defined GB_ENTITY)
    vec3 bump = textureGrad(normals, tc, dx, dy).xyz;
    if (framed && bump.x + bump.y > 0.02) {
        bump.xy = bump.xy * 2.0 - 1.0;
        n = normalize(tbn * vec3(bump.xy, sqrt(max(1.0 - dot(bump.xy, bump.xy), 0.0))));
        corner *= bump.z;
    }
    #endif
    #if defined MC_SPECULAR_MAP && (defined GB_TERRAIN || defined GB_ENTITY)
    vec4 spec = textureGrad(specular, tc, dx, dy);
    if (spec.r + spec.g > 0.0) { smooth_ = spec.r; f0 = max(spec.g, 0.02); }
    if (spec.a < 0.999 && spec.a > 0.0) glow = max(glow, spec.a);
    #endif
    #ifdef GB_GLOW
    glow = 1.0;
    #endif

    // --- embossed: the slope of the pattern's height, from how it changes to the pixels beside
    #if !defined GB_PARTICLE && !defined GB_GLOW
    float height = (waveOf(p.wave) * 0.5 + p.line * 0.5) * p.fine * min(amount, 1.5) * 0.035 * (1.0 - smoothstep(25.0, 70.0, length(pos)));
    vec3 px = dFdx(pos), py = dFdy(pos), a = cross(py, n), b = cross(n, px);
    float det = dot(px, a);
    if (!plant && abs(det) > 1e-12) {
        vec3 slope = sign(det) * (dFdx(height) * a + dFdy(height) * b) / abs(det);
        n = normalize(mix(n, normalize(n - clamp(slope, -0.8, 0.8)), still ? 1.0 : 0.4));
    }
    pattern = vec4(fract(p.hue), p.line, p.wave, amount);
    #endif
#else
    mat = MAT_MOVING;
    #ifdef GB_GLOW
    glow = 1.0;
    #endif
#endif
    outColour = vec4(c.rgb, corner);
    outShape = vec4(octOf(n), pack2(octOf(flat_)), pack2(lm));
    outPattern = pattern;
    outMatter = vec4(smooth_, f0, glow, float(mat) / 255.0);
#ifdef GB_LATE
    Seen s;
    s.albedo = toLinear(c.rgb); s.normal = n; s.flat_ = flat_; s.corner = 1.0;
    s.block = lm.x; s.sky = lm.y; s.smoothness = smooth_; s.reflectance = f0; s.glow = glow; s.mat = mat;
    vec3 lit = litSurface(s, pattern, pos, vec4(0.0, 0.0, 0.0, 1.0), pixelNoise());
    if (isEyeInWater == 0) lit = throughAir(lit, pos);
    lit = throughEyes(lit, length(pos));
    outLit = vec4(any(isnan(lit)) ? vec3(0.0) : clamp(lit, 0.0, 1000.0), clamp(c.a, 0.0, 1.0));
#endif
}
#endif
