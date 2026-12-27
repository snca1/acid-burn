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
#include "/lib/move.glsl"
#include "/lib/surface.glsl"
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
    // (far off you see the waves' near sides, not the ones turned away: they mirror higher up)
    if (s.mat == MAT_WATER) r = normalize(r + s.flat_ * (1.0 - s.smoothness) * 0.7);
    float fresnel = s.reflectance + (1.0 - s.reflectance) * pow(1.0 - facing, 5.0);
    if (s.mat == MAT_GLASS) {
        vec3 image = throughAir(mirrored(pos, s.flat_, r, 0.0, s.sky, turn), pos);
        return mix(c, image, clamp(fresnel * reflectionStrength, 0.0, 1.0));
    }
    // --- bent: only what lies behind the water, more the deeper it lies (so nothing tears at the shore)
    float rough = 1.0 - s.smoothness, under = skyDepth(behind) ? 8.0 : max(length(viewOf(uv, behind)) - dist, 0.0);
    vec2 bend = viewDirectionOf(n - s.flat_).xy * (0.38 - 0.20 * min(intensity, 1.0)) * min(under * 0.6, 1.0) / max(dist * 0.35, 1.0);
    vec2 at = clamp(uv + bend, pixelSize, 1.0 - pixelSize);
    float zAt = solidDepthAt(at);
    if (zAt > z && depthAt(at) < zAt && !handDepth(zAt)) { c = texture(colortex0, at).rgb; behind = zAt; }
    float deep = skyDepth(behind) ? 60.0 : max(length(viewOf(uv, behind)) - dist, 0.0);
    float film = clamp(oilFilm * intensity, 0.0, 1.5);
    vec2 wound = film > 0.0 && abs(s.flat_.y) > 0.5 ? whirledAt(place.xz, dist * 2.0 * pixelSize.y / gbufferProjection[1][1] / max(abs(dir.y), 0.05), whirlLevels()) : place.xz;
    vec3 oil = filmAt(wound * 0.35 + whirlMark * 0.25 , facing);
    float arms = whirlMark;
    if (isEyeInWater != 1) {
        // --- murky: what the water takes, and what it sends back
        vec3 gone = exp(-deep * vec3(0.30, 0.085, 0.060) * waterFog);
        float open = openSky(s.sky);
        vec3 back = vec3(0.012, 0.050, 0.055) * (lightColor() * 0.35 * max(lightDirection.y, 0.15) * open + skyLight() * open + lampsAt(pos, n, s.block, 0.5, false) * 0.5);
        // (the sun shines through the crests that stand between you and it)
        float crest = pow(max(dot(normalize(dir.xz + 1e-4), normalize(lightDirection.xz + 1e-4)), 0.0), 3.0) * clamp(dot(n.xz, -dir.xz) * 3.0, 0.0, 1.0);
        back += vec3(0.010, 0.060, 0.050) * lightColor() * crest * open * 0.5;
        c = c * gone + back * (1.0 - exp(-deep * 0.35 * waterFog));
        // a thin edge of foam where it meets the land, that comes and goes with the waves
        float lap = 0.10 + 0.07 * sin(time * 0.9 + smoothNoise(place.xz * 0.6) * 9.0) + n.x * 0.25, drop = deep * max(facing, 0.15);
        float bubbles = 0.35 + 0.65 * smoothstep(0.35, 0.75, causticsAt(place.xz * 2.3 + n.xz, 3.0));
        c = mix(c, (lightColor() * max(lightDirection.y, 0.0) * 0.22 + skyLight() * 0.6) * open + 0.002, (1.0 - smoothstep(lap * 0.35, max(lap, 0.02), drop)) * bubbles * 0.42);
    } else {
        // from below: past an angle the surface is a mirror
        float sin2 = 1.77 * (1.0 - facing * facing);
        fresnel = mix(fresnel, 1.0, smoothstep(0.85, 1.05, sin2));
    }
    if (film > 0.0) {  // (a breath of the oil's colours; the whirls' arms a little lighter)
        c *= 1.0 + 0.20 * arms * min(film, 1.0);
        c = mix(c, c * (0.35 + 1.5 * oil), min(film, 1.0) * 0.16);
    }
    // the Style's own pattern comes up in the water where the fractals are, stretched as the water is
    vec3 glow = vec3(0.0), tint = vec3(1.0);  // (over the mirror as well, or it would hide them from the side)
    float come = intensity > 0.0 && abs(s.flat_.y) > 0.5 ? fractalsAt(place.xz) * min(intensity * vibePattern * waterTwist, 1.5) : 0.0;
    if (come > 0.01) {
        vec2 push, still = whirledAt(place.xz, 1e3, 1);  // (breathing only: no whirl is that big)
        Pattern p = patternOn(vec3(still.x - cameraPosition.x, pos.y, still.y - cameraPosition.z) + vec3(n.x, 0.0, n.z) * 0.15, s.flat_, vec2(0.0), false, true, come, push);
        float wave = waveOf(p.wave);
        tint = mix(vec3(1.0), rainbow(p.hue) * 1.9, clamp(come * (0.18 + 0.50 * wave), 0.0, 0.75)) * (1.0 + (wave - 0.5) * 0.9 * min(come, 1.0));
        c *= tint;
        glow = rainbow(p.hue + 0.4) * (p.line + 0.25 * wave * wave) * min(come, 1.2) * (0.50 * luminance(skyLight()) * openSky(s.sky) + 0.80 * luminance(c) + 0.002) * patternGlow;
    }
    vec3 image = mirrored(pos, s.flat_, r, 0.02 + rough * 0.8, s.sky, turn);
    image *= mix(vec3(1.0), tint, 0.7);
    image *= mix(vec3(1.0), oil * 2.0, film * 0.28);
    fresnel = min(fresnel + film * 0.05, 1.0);
    c = mix(c, throughEyes(isEyeInWater == 0 ? throughAir(image, pos) : image, isEyeInWater == 0 ? 0.0 : dist), clamp(fresnel * reflectionStrength, 0.0, 1.0));
    c += isEyeInWater == 0 ? throughAir(glow, pos) - throughAir(vec3(0.0), pos) : glow * 0.6;
    float narrow = 700.0 / (1.0 + 700.0 * rough * rough);  // (the glitter: small and hard near by, a wide road of light far off)
    if (isEyeInWater == 0) c += lightColor() * pow(max(dot(r, lightDirection), 0.0), narrow) * narrow * 0.04 * shine * sunAt(pos + s.flat_ * 0.1) * cloudGate(pos + cameraPosition).rgb * openSky(s.sky);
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
