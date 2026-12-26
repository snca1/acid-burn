// program/reflect.glsl: mirror images on smooth blocks, metals, wet ground and puddles. Puddles wear
// a film of oil.
#include "/lib/uniforms.glsl"
#include "/lib/pass.glsl"
#ifdef FSH
#include "/lib/space.glsl"
#include "/lib/hyper.glsl"
#include "/lib/sky.glsl"
#include "/lib/shadow.glsl"
#include "/lib/lighting.glsl"
#include "/lib/mirror.glsl"
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColour;
vec3 shade(vec2 uv) {
    vec3 c = texture(colortex0, uv).rgb;
    float z = depthAt(uv);
    if (skyDepth(z) || isEyeInWater > 1) return c;
    Seen s = seenAt(uv);
    if (s.mat == MAT_PLANT) return c;
    vec3 pos = worldOf(viewOf(uv, z)), dir = normalize(pos), place = pos + cameraPosition, n = s.normal;
    bool still = s.mat < MAT_MOVING;
    float puddle = still ? puddleAt(place, s.flat_, s.sky) : 0.0, wet = still ? wetAt(s.flat_, s.sky) : 0.0;
    float smooth_ = mix(s.smoothness, max(s.smoothness, 0.75), wet * 0.6), mirror = max(s.reflectance, 0.02);
    vec3 dye = isMetal(mirror) ? s.albedo : vec3(1.0);
    if (puddle > 0.0) {
        mirror = mix(mirror, 0.02, puddle);
        n = normalize(mix(n, puddleNormal(place), puddle));
        smooth_ = mix(smooth_, 1.0, puddle);
        dye = mix(dye, vec3(1.0), puddle);
    }
    float amount = max(smoothstep(0.3, 0.8, smooth_), puddle);
    if (amount <= 0.0) return c;
    float facing = clamp(dot(-dir, n), 0.0, 1.0), rough = (1.0 - smooth_) * (1.0 - smooth_);
    amount *= (mirror + (1.0 - mirror) * pow(1.0 - facing, 5.0)) * reflectionStrength;
    if (puddle > 0.0) amount += puddle * 0.07 * oilFilm * min(intensity, 1.5);
    amount *= smoothstep(0.01, 0.03, amount);
    if (amount <= 0.0) return c;
    // (a rough one scatters: another way each frame, and the anti-aliasing blends them)
    float turn = pixelNoise();
    vec3 off = hash3Of(vec3(gl_FragCoord.xy, float(frameCounter % 64))) - 0.5;
    vec3 r = reflect(dir, normalize(n + off * rough * 0.7));
    if (dot(r, s.flat_) < 0.0) r = reflect(r, s.flat_);
    vec3 image = mirrored(pos, s.flat_, r, rough, s.sky, turn) * dye;
    if (puddle > 0.0) image *= mix(vec3(1.0), filmAt(place.xz, facing) * 2.0, clamp(puddle * oilFilm * intensity * 0.6, 0.0, 0.9));
    if (isEyeInWater == 0) image = throughAir(image, pos);
    return mix(c, image, clamp(amount, 0.0, 1.0));
}
void main() { vec3 c = shade(uv); outColour = vec4(any(isnan(c)) ? vec3(0.0) : c, 1.0); }
#endif
