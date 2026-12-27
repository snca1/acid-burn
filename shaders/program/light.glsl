// program/light.glsl: everything solid lit, in HDR, and the sky painted behind it.
#include "/lib/uniforms.glsl"
#include "/lib/pass.glsl"
#ifdef FSH
#include "/lib/space.glsl"
#include "/lib/hyper.glsl"
#include "/lib/sky.glsl"
#include "/lib/skyview.glsl"
#include "/lib/shadow.glsl"
#define VOXEL_LIGHT
#include "/lib/lighting.glsl"
uniform sampler2D colortex9;
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColour;
void main() {
    float z = depthAt(uv);
    vec3 c;
    if (skyDepth(z)) {
        c = skyView(uv, directionAt(uv));
        if (isEyeInWater > 0) c = throughEyes(c, 60.0);
    } else {
        Seen s = seenAt(uv);
        vec3 pos = worldOf(viewOf(uv, z));
        vec4 around = vec4(0.0, 0.0, 0.0, 1.0);
        float n = 1.0;
#ifdef CORNERS
        // (the mean of the 4 x 4 half size values around, of those on the same surface)
        around = vec4(0.0);
        n = 0.0;
        float off = 0.02 + 0.004 * length(pos);
        ivec2 first = ivec2(floor(gl_FragCoord.xy * 0.5 - 0.5)) - 1, last = textureSize(colortex9, 0) - 1;
        for (int i = 0; i < 16; ++i) {
            ivec2 t = clamp(first + ivec2(i & 3, i >> 2), ivec2(0), last);
            vec2 at = (vec2(t) * 2.0 + 0.5) * pixelSize;
            float w = max(1.0 - abs(dot(worldOf(viewOf(at, depthAt(at))) - pos, s.flat_)) / off, 0.0) + 0.001;
            around += texelFetch(colortex9, t, 0) * w;
            n += w;
        }
#endif
        c = litSurface(s, texelFetch(colortex3, ivec2(gl_FragCoord.xy), 0), pos, around / n, pixelNoise());
        if (isEyeInWater == 0) c = throughAir(c, pos);
        if (isEyeInWater == 1 && causticStrength > 0.0) {
            // the light net that ripples cast runs over everything down here, in the shade as well, each colour a bit apart
            vec3 place = pos + cameraPosition;
            vec2 p = whirled(place.xz * 0.75 + place.y * vec2(0.43, -0.31));
            float e = 0.03 + 0.06 * min(intensity, 1.5);
            vec3 net = vec3(causticsAt(p - e, 3.0), causticsAt(p, 3.0), causticsAt(p + e, 3.0));
            c *= mix(vec3(1.0), 0.62 + 1.35 * net, min(0.65 * causticStrength, 1.0) * (0.2 + 0.8 * eyeOpen()) * exp(-length(pos) * 0.035));
        }
        c = throughEyes(c, length(pos));
    }
    outColour = vec4(any(isnan(c)) ? vec3(0.0) : min(c, vec3(1000.0)), 1.0);
}
#endif
