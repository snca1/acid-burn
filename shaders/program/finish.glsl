// program/finish.glsl (from MXB Acid's post/finish.glsl): from HDR light to the screen: light split
// into its colours (chromatic aberration), bloom, the sun's halo, exposure, colours drifting through
// the rainbow, the tone curve, and faint geometry at the edges of the view.
#include "/lib/uniforms.glsl"
#include "/lib/pass.glsl"
#ifdef FSH
#include "/lib/space.glsl"
#include "/lib/hyper.glsl"
#include "/lib/sky.glsl"
uniform sampler2D colortex10, colortex11, colortex14;
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColour;

// --- tone curves: linear light in, linear light out
// (Krzysztof Narkowicz's fit of the ACES curve)
vec3 aces(vec3 x) { x *= 0.6; return clamp(x * (2.51 * x + 0.03) / (x * (2.43 * x + 0.59) + 0.14), 0.0, 1.0); }
vec3 acesFitted(vec3 c) {
    // (Stephen Hill's fit of the film industry's curve)
    const mat3 in_ = mat3(0.59719, 0.07600, 0.02840, 0.35458, 0.90834, 0.13383, 0.04823, 0.01566, 0.83777);
    const mat3 out_ = mat3(1.60475, -0.10208, -0.00327, -0.53108, 1.10813, -0.07276, -0.07367, -0.00605, 1.07602);
    vec3 v = in_ * c * 0.6;
    v = (v * (v + 0.0245786) - 0.000090537) / (v * (0.983729 * v + 0.4329510) + 0.238081);
    return clamp(out_ * v, 0.0, 1.0);
}
// (John Hable's filmic curve)
vec3 hableOf(vec3 x) { return (x * (0.15 * x + 0.05) + 0.004) / (x * (0.15 * x + 0.50) + 0.06) - 0.0666667; }
vec3 hable(vec3 c) { return clamp(hableOf(c) / hableOf(vec3(11.2)), 0.0, 1.0); }

vec3 adjustSaturation(vec3 c, float s) { return max(mix(vec3(luminance(c)), c, s), 0.0); }
vec3 adjustVibrance(vec3 c, float v) {  // (pale colours gain more than strong ones)
    float hi = max(c.r, max(c.g, c.b)), lo = min(c.r, min(c.g, c.b));
    return adjustSaturation(c, 1.0 + v * (1.0 - clamp((hi - lo) / max(hi, 1e-4), 0.0, 1.0)));
}
vec3 adjustContrast(vec3 c, float k) { return 0.18 * pow(max(c, 0.0) / 0.18, vec3(k)); }
vec3 whiteOf6500(float t) { float k = (t - 6500.0) / 3000.0; return vec3(1.0 - 0.13 * k, 1.0 - 0.01 * abs(k), 1.0 + 0.17 * k); }

// turns every colour round the grey axis by an angle, keeping how bright it is
vec3 turnHue(vec3 c, float angle) {
    const vec3 k = vec3(0.57735);
    float s = sin(angle), o = cos(angle), l = luminance(c);
    vec3 r = max(c * o + cross(k, c) * s + k * dot(k, c) * (1.0 - o), 0.0);
    return r * (l / max(luminance(r), 1e-5));
}

#include "/lib/effects.glsl"

vec3 haloAt(vec2 uv) {
    vec3 to = viewDirectionOf(sunDirection) * 1000.0, s = screenOf(to);
    if (to.z >= 0.0 || sunVisible <= 0.001) return vec3(0.0);
    vec2 d = squareUv(uv) - squareUv(s.xy);
    float r = length(d), breathing = 1.0 + 0.07 * breath * min(intensity, 1.5);
    vec3 c = sunTint() * 0.0005 / (r * r + 0.0004);
    // rings: each colour bends by its own angle
    for (int i = 0; i < 2; ++i) {
        vec3 at = (i == 0 ? 0.20 : 0.41) * breathing * vec3(1.07, 1.0, 0.93);
        vec3 x = (vec3(r) - at) / (i == 0 ? 0.017 : 0.03);
        c += exp(-x * x) * (i == 0 ? 0.10 : 0.045) * (0.25 + 0.75 * min(intensity, 1.5));
    }
    return c * sunVisible;
}

vec4 finished(vec2 uv) {
    vec2 mid = uv - 0.5;
    float edge = dot(mid, mid);
    // --- light split into its colours: seven reads from red to violet ----------------------------
    float hit = jolt, part = fxFringe + 1.1 * dive * min(waterWarp, 1.5);  // (water splits light too)
    vec2 split = mid * (0.0010 + edge * 0.017) * (fringes * intensity * (1.0 + part) + 0.4 * part) * (1.0 + 0.35 * breath + 2.0 * hit);
    split += vec2(cos(flow * 0.31), sin(flow * 0.23)) * 0.0007 * (fringes * intensity * (1.0 + part) + 0.4 * part);
    if (steadyHand(uv)) split *= 0.4;
    vec3 c = vec3(0.0);
    if (dot(split * resolution, split * resolution) > 0.04) {
        vec3 n = vec3(0.0);
        for (int i = 0; i < fringeSamples; ++i) {
            float f = float(i) / float(fringeSamples - 1);
            vec3 w = vec3(smoothstep(0.65, 0.0, f) + 0.12 * smoothstep(0.85, 1.0, f), smoothstep(0.5, 0.0, abs(f - 0.5)), smoothstep(0.35, 1.0, f));
            c += texture(colortex0, uv + split * (1.0 - 2.0 * f)).rgb * w;
            n += w;
        }
        c /= n;
    } else c = texture(colortex0, uv).rgb;

    // --- light the lens adds ------------------------------------------------------------------------
#ifdef BLOOM
    {
        vec3 g = texture(colortex11, uv).rgb, wide = texture(colortex14, uv).rgb;
        // the wide glow takes on colours by how strong it is: rings round every bright light
        wide *= mix(vec3(1.0), rainbow(log2(luminance(wide) + 1e-3) * 0.22 + flow * 0.03) * 2.0, clamp(intensity * 0.5, 0.0, 0.8));
        c += (g * 0.75 + wide * 0.5) * (bloomStrength * (1.0 + fxBloom) + 0.25 * fxBloom);
    }
#endif
    if (halo > 0.0) c += haloAt(uv) * halo;

    // --- exposure and colour --------------------------------------------------------------------------
    float exposure = (autoExposure > 0.0 && exposureNow > 0.0 ? exposureNow : 1.0) * exp2(exposureBias + fxLight);
    c = max(c * exposure, 0.0);
    if (intensity > 0.0) {
        vec2 p = squareUv(uv);
        float a = sin(p.x * 2.1 + flow * 0.23 + 1.3 * sin(p.y * 2.7 - flow * 0.17)) + 0.6 * sin(p.y * 3.9 - p.x * 1.4 + flow * 0.31);
        a += 0.8 * sin(log2(luminance(c) + 0.02) * 1.1 - flow * 0.27);  // (light and dark drift apart)
        c = turnHue(c, a * 0.17 * hueDrift * intensity);
        c = adjustVibrance(c, 0.55 * colourBoost * intensity);
        c = adjustSaturation(c, 1.0 + (0.12 + 0.06 * breath) * colourBoost * intensity);
    }
    // eyelid patterns (program/eyelids.glsl)
    if (eyelids * intensity > 0.0) {
        vec4 lids = texture(colortex10, uv);
        float k = steadyHand(uv) ? 0.4 : 1.0;
        c *= 1.0 + lids.a * k;
        c += lids.rgb * k;
    }
    if (vibeDye > 0.0) {
        // the place's own tint over everything; where its colours are greys, colour itself drains away
        vec3 ink = (vibeInk + vibeInk2) * 0.5, high = max(vibeInk, vibeInk2), low = min(vibeInk, vibeInk2);
        float grey = 1.0 - smoothstep(0.10, 0.35, max(max(high.r - low.r, high.g - low.g), high.b - low.b));
        float k = vibeDye * (acid > 0.0 ? min(intensity, 1.0) : 0.6);  // (without the effects: a soft grade)
        c *= mix(vec3(1.0), ink / max(luminance(ink), 0.05), k * 0.10);
        c = adjustSaturation(c, 1.0 - 0.75 * grey * k);
    }
    if (fxDye > 0.0) {
        // potions (lib/effects.glsl)
        c = tideOver(c, uv);
        c = adjustVibrance(c, max(fxSat, 0.0));
        c = adjustContrast(adjustSaturation(c, 1.0 + fxSat * (fxSat > 0.0 ? 0.5 : 1.0)), 1.0 + fxContrast);
        c = tranceOver(c, uv, steadyHand(uv) ? 0.35 : 1.0);
    }
    c *= whiteOf6500(float(whitePoint));
    if (contrast != 1.0) c = adjustContrast(c, contrast);
    if (saturation != 1.0) c = adjustSaturation(c, saturation);

    // bright things keep their colour and their texture: past what the eye can take in, brightness only grows slowly
    if (highlightSoft > 0.0) {
        float peak = max(c.r, max(c.g, c.b)), knee = 0.75;
        if (peak > knee) c *= mix(1.0, (knee + 0.45 * log(1.0 + (peak - knee) / 0.45)) / peak, highlightSoft);
    }

    // --- the tone curve -----------------------------------------------------------------------------
    if (toneCurve == 0) c = aces(c / 0.6);
    else if (toneCurve == 1) c = acesFitted(c * 2.0);
    else c = hable(c * 2.35);
    if (deathEffect == deathEffect_grey && currentPlayerHealth >= 0.0 && currentPlayerHealth < 0.001) c = mix(c, vec3(luminance(c)) * 0.3, 0.6);
    c *= max(1.0 - vignette * (1.0 + min(fxClose, 0.0)) * edge * 1.8, 0.0);
    // the view closes in, unevenly, and never quite the same way
    float shut = max(fxClose, 0.0);
    if (shut > 0.0) {
        vec2 q = squareUv(uv) * 2.6;
        float in2 = sqrt(edge) * 1.4142 + 0.16 * (smoothNoise(q + flow * 0.13) + 0.6 * smoothNoise(q * 2.2 - flow * 0.10) - 0.8);
        c *= 1.0 - min(shut * 1.5, 1.0) * 0.93 * smoothstep(0.70 - 0.38 * shut, 1.12 - 0.22 * shut, in2);
    }
    c = pow(clamp(c, 0.0, 1.0), vec3(1.0 / 2.2));
    c += (randomOf(uv * resolution + float(frameCounter % 1024) * 7.31) - 0.5) / 255.0;  // (no banding in the sky)
    return vec4(clamp(c, 0.0, 1.0), 1.0);
}

void main() { outColour = finished(uv); }
#endif
