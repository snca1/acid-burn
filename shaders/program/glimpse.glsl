// program/glimpse.glsl -> colortex11, half size: the picture before water, glass and portals are drawn. What shows
// through a nether portal is taken from here (lib/portal.glsl); the bloom uses the buffer again later.
#include "/lib/uniforms.glsl"
#include "/lib/pass.glsl"
#ifdef FSH
uniform sampler2D colortex0;
/* RENDERTARGETS: 11 */
layout(location = 0) out vec4 outGlimpse;
void main() {
    vec3 c = texture(colortex0, uv).rgb;
    outGlimpse = vec4(any(isnan(c)) ? vec3(0.0) : min(c, vec3(60.0)), 1.0);
}
#endif
