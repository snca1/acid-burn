// program/bloomchain.glsl: one step of the bloom chain. Down: colortex11 .. 15, each half the size of
// the one before and a little more blurred. Up: each gets the blurred one below it blended in, so
// that colortex11 ends up with glows of every size at once.
//   FROM  the buffer read; TO  on the way up, the buffer written, read as well
#include "/lib/uniforms.glsl"
#include "/lib/pass.glsl"
#ifdef FSH
uniform sampler2D colortex11, colortex12, colortex13, colortex14, colortex15;
layout(location = 0) out vec4 outGlow;
void main() {
    vec2 t = 1.0 / vec2(textureSize(FROM, 0));
#ifdef BLOOM_UP
    vec3 c = vec3(0.0);
    for (int i = 0; i < 4; ++i) {
        float a = float(i) * 1.5707963;
        vec2 d = vec2(cos(a), sin(a)), e = vec2(d.x - d.y, d.x + d.y) * 0.5;
        c += texture(FROM, uv + d * t).rgb + texture(FROM, uv + e * t).rgb * 2.0;
    }
    outGlow = vec4(mix(texture(TO, uv).rgb, c / 12.0, bloomSpread), 1.0);
#else
    vec3 c = texture(FROM, uv).rgb * 4.0;
    for (int i = 0; i < 4; ++i) c += texture(FROM, uv + vec2((i & 1) * 2 - 1, (i >> 1) * 2 - 1) * t).rgb;
    outGlow = vec4(c / 8.0, 1.0);
#endif
}
#endif
