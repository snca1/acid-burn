// program/translucent.glsl: water and glass over what is behind them (bent, murky, mirrored, with
// oil on it), then the fog and the light in it.
#include "/lib/uniforms.glsl"
#include "/lib/pass.glsl"
#ifdef FSH
#include "/lib/space.glsl"
#include "/lib/hyper.glsl"
#include "/lib/sky.glsl"
#include "/lib/shadow.glsl"
#include "/lib/lighting.glsl"
#include "/lib/mirror.glsl"
uniform sampler2D colortex10;
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColour;
vec3 shade(vec2 uv) {
    vec3 c = texture(colortex0, uv).rgb;
    float z = depthAt(uv), behind = solidDepthAt(uv);
    if (z >= behind || handDepth(z)) return c;
    Seen s = seenAt(uv);
    if (s.mat != MAT_WATER && s.mat != MAT_GLASS) return c;
    vec3 view = viewOf(uv, z), pos = worldOf(view), dir = normalize(pos), place = pos + cameraPosition, n = s.normal;
    float dist = length(pos), facing = clamp(dot(-dir, n), 0.0, 1.0), turn = pixelNoise();
    vec3 r = reflect(dir, n);
    if (dot(r, s.flat_) < 0.0) r = reflect(r, s.flat_);
    float fresnel = s.reflectance + (1.0 - s.reflectance) * pow(1.0 - facing, 5.0);
    if (s.mat == MAT_GLASS) {
        vec3 image = throughAir(mirrored(pos, s.flat_, r, 0.0, s.sky, turn), pos);
        return mix(c, image, clamp(fresnel * reflectionStrength, 0.0, 1.0));
    }
    // --- bent: only what lies behind the water
    vec2 bend = viewDirectionOf(n - s.flat_).xy * 0.35 / max(dist * 0.35, 1.0);
    vec2 at = clamp(uv + bend, pixelSize, 1.0 - pixelSize);
    float zAt = solidDepthAt(at);
    if (zAt > z && depthAt(at) < zAt && !handDepth(zAt)) { c = texture(colortex0, at).rgb; behind = zAt; }
    float deep = skyDepth(behind) ? 60.0 : max(length(viewOf(uv, behind)) - dist, 0.0);
    float film = clamp(oilFilm * intensity, 0.0, 1.5);
    vec3 oil = filmAt(place.xz * 0.6, facing);
    if (isEyeInWater != 1) {
        // --- murky: what the water takes, and what it sends back
        vec3 gone = exp(-deep * vec3(0.30, 0.085, 0.060) * waterFog);
        float open = openSky(s.sky);
        vec3 back = vec3(0.012, 0.050, 0.055) * (lightColor() * 0.35 * max(lightDirection.y, 0.15) * open + skyLight() * open + lampsAt(pos, n, s.block, 0.5, false) * 0.5);
        c = c * gone + back * (1.0 - exp(-deep * 0.35 * waterFog));
        // (a pale line where it meets the land)
        c += (skyLight() * open * 0.25 + 0.002) * (1.0 - smoothstep(0.0, 0.22, deep)) * smoothstep(0.35, 0.65, smoothNoise(place.xz * 5.0 + time * 0.4));
    } else {
        // from below: past an angle the surface is a mirror
        float sin2 = 1.77 * (1.0 - facing * facing);
        fresnel = mix(fresnel, 1.0, smoothstep(0.85, 1.05, sin2));
    }
    vec3 image = mirrored(pos, s.flat_, r, 0.02, s.sky, turn);
    image *= mix(vec3(1.0), oil * 2.0, film * 0.5);
    fresnel = min(fresnel + film * 0.05, 1.0);
    c = mix(c, throughEyes(isEyeInWater == 0 ? throughAir(image, pos) : image, isEyeInWater == 0 ? 0.0 : dist), clamp(fresnel * reflectionStrength, 0.0, 1.0));
    if (isEyeInWater == 0) c += lightColor() * pow(max(dot(r, lightDirection), 0.0), 500.0) * 20.0 * shine * sunAt(pos + s.flat_ * 0.1) * cloudGate(pos + cameraPosition).rgb * openSky(s.sky);
    return c;
}
void main() {
    vec3 c = shade(uv);
    // --- the fog, half size: of the four values around, those at this pixel's distance count most
    float z = depthAt(uv), d = skyDepth(z) ? 6000.0 : linearOf(z), n = 0.0;
    vec4 f = vec4(0.0);
    for (int i = 0; i < 4; ++i) {
        vec2 at = uv + vec2(i < 2 ? -1.0 : 1.0, (i & 1) == 0 ? -1.0 : 1.0) * pixelSize * 0.5 * float(fogScale);
        float o = depthAt(clamp(at, 0.0, 0.9999)), w = 1.0 / (0.02 + abs((skyDepth(o) ? 6000.0 : linearOf(o)) - d) / d);
        f += texture(colortex10, at) * w;
        n += w;
    }
    f /= n;
    c = c * f.a + f.rgb;
    outColour = vec4(any(isnan(c)) || any(isinf(c)) ? vec3(0.0) : max(c, 0.0), 1.0);
}
#endif
