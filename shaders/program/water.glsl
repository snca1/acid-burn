// program/water.glsl: water, glass, ice, portals. Water only leaves its shape here, and
// program/translucent.glsl bends, colours and mirrors what is behind it; the rest is lit here.
#include "/lib/uniforms.glsl"
#include "/lib/space.glsl"
#include "/lib/move.glsl"
#ifdef VSH
in vec4 mc_Entity;
out vec2 uv, lm;
out vec3 pos, nrm;
out vec4 tint;
flat out int id;
void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lm = clamp(((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy - 0.03125) * 1.06667, 0.0, 1.0);
    tint = gl_Color;
    id = int(mc_Entity.x + 0.5);
    pos = worldOf((gl_ModelViewMatrix * gl_Vertex).xyz);
    nrm = normalize(mat3(gbufferModelViewInverse) * (gl_NormalMatrix * gl_Normal));
    vec3 go = vec3(0.0);
#ifndef GB_HAND
    go = swellAt(pos);
#endif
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
in vec2 uv, lm;
in vec3 pos, nrm;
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
        if (abs(n.y) > 0.5) n = waterNormal(place.xz, length(pos), sign(n.y));
        outColour = vec4(0.0);
        outShape = vec4(octOf(n), pack2(octOf(flat_)), pack2(lm));
        outMatter = vec4(1.0, 0.02, 0.0, float(MAT_WATER) / 255.0);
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
    vec3 lit = litSurface(s, t, pos, vec4(0.0, 0.0, 0.0, 1.0), pixelNoise());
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
