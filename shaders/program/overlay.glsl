// program/overlay.glsl: cracks in a block being mined, and the shimmer on enchanted things: both
// only change the colour of what is already there. The shimmer runs through the rainbow.
#include "/lib/uniforms.glsl"
#include "/lib/space.glsl"
#include "/lib/move.glsl"
#ifdef VSH
out vec2 uv;
out vec4 tint;
void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    tint = gl_Color;
    vec3 pos = worldOf((gl_ModelViewMatrix * gl_Vertex).xyz);
    gl_Position = gl_ProjectionMatrix * gl_ModelViewMatrix * gl_Vertex;
    // (what you hold has no part in the land's swell. Iris flattens the hand's depth: that tells it apart)
    bool world = true;
#ifdef OV_ARMOR_GLINT
    world = length(pos) > 5.0 || length(pos) > 1.3 && abs(gl_ProjectionMatrix[2][2]) > 0.5 * abs(gbufferProjection[2][2]);
#endif
    if (world) gl_Position = gl_ProjectionMatrix * (gbufferModelView * vec4(pos + swellAt(pos), 1.0));
    gl_Position.xy += jitter * 2.0 * gl_Position.w;
}
#endif
#ifdef FSH
uniform sampler2D gtexture;
in vec2 uv;
in vec4 tint;
// (also into the lit picture: some of this is drawn once the world is lit)
/* RENDERTARGETS: 1,0 */
layout(location = 0) out vec4 outColour;
layout(location = 1) out vec4 outLit;
void main() {
    vec4 c = texture(gtexture, uv) * tint;
#ifdef OV_ARMOR_GLINT
    vec3 hue = 0.5 + 0.5 * cos(6.2831853 * (uv.x * 0.6 + uv.y * 0.4 + flow * 0.1 - vec3(0.0, 0.3333, 0.6667)));
    c.rgb = mix(c.rgb, hue * luminance(c.rgb) * 2.5, clamp(intensity * 0.7, 0.0, 1.0));
    c.a = 1.0;
    outLit = vec4(toLinear(c.rgb), 1.0);
#else
    outLit = c;
#endif
    outColour = c;
}
#endif
