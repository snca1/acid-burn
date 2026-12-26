// program/final.glsl: a little crisper, and out to the screen.
#include "/lib/uniforms.glsl"
#include "/lib/pass.glsl"
/*
const int colortex0Format = RGBA16F;
const int colortex1Format = RGBA8;
const int colortex2Format = RGBA16;
const int colortex3Format = RGBA16F;
const int colortex4Format = RGBA8;
const int colortex5Format = RGBA16F;
const int colortex6Format = RGBA16F;
const int colortex7Format = RGBA16F;
const int colortex8Format = RGBA16F;
const int colortex9Format = RGBA16F;
const int colortex10Format = RGBA16F;
const int colortex11Format = RGBA16F;
const int colortex12Format = RGBA16F;
const int colortex13Format = RGBA16F;
const int colortex14Format = RGBA16F;
const int colortex15Format = RGBA16F;
const int shadowcolor0Format = RGBA8;
*/
const bool colortex5Clear = false;
const bool colortex6Clear = false;
const bool colortex7Clear = false;
const bool colortex8Clear = false;
#ifdef FSH
uniform sampler2D colortex0;
layout(location = 0) out vec4 outColour;
void main() {
    vec3 c = texture(colortex0, uv).rgb;
    float sharp = sharpness + fxSharp * 0.7;
    if (sharp > 0.0) {
        vec3 n = texture(colortex0, uv + vec2(0.0, pixelSize.y)).rgb, s = texture(colortex0, uv - vec2(0.0, pixelSize.y)).rgb;
        vec3 e = texture(colortex0, uv + vec2(pixelSize.x, 0.0)).rgb, w = texture(colortex0, uv - vec2(pixelSize.x, 0.0)).rgb;
        vec3 lo = min(c, min(min(n, s), min(e, w))), hi = max(c, max(max(n, s), max(e, w)));
        c = clamp(c + (c - (n + s + e + w) * 0.25) * sharp * 1.6, lo - max(fxSharp, 0.0) * 0.06, hi + max(fxSharp, 0.0) * 0.06);
    }
    outColour = vec4(c, 1.0);
}
#endif
