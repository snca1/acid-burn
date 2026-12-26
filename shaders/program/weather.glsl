// program/weather.glsl: falling rain and snow.
#include "/lib/uniforms.glsl"
#ifdef VSH
out vec2 uv, lm;
out vec4 tint;
void main() {
    uv = (gl_TextureMatrix[0] * gl_MultiTexCoord0).xy;
    lm = clamp(((gl_TextureMatrix[1] * gl_MultiTexCoord1).xy - 0.03125) * 1.06667, 0.0, 1.0);
    tint = gl_Color;
    gl_Position = gl_ProjectionMatrix * gl_ModelViewMatrix * gl_Vertex;
    gl_Position.xy += jitter * 2.0 * gl_Position.w;
}
#endif
#ifdef FSH
#include "/lib/sky.glsl"
uniform sampler2D gtexture;
in vec2 uv, lm;
in vec4 tint;
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColour;
void main() {
    vec4 c = texture(gtexture, uv) * tint;
    vec3 l = skyLight() * 1.3 + lightColor() * 0.12 + lm.x * lm.x * vec3(1.0, 0.56, 0.24) * 0.5;
    vec3 hue = 0.5 + 0.5 * cos(6.2831853 * (gl_FragCoord.x / viewHeight * 0.7 + flow * 0.05 - vec3(0.0, 0.3333, 0.6667)));
    l *= mix(vec3(1.0), hue * 2.0, clamp(intensity * 0.35, 0.0, 0.7));
    outColour = vec4(mix(vec3(luminance(c.rgb)), c.rgb, 0.3) * l, c.a * 0.45);
}
#endif
