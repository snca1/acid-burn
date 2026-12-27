// program/tracers.glsl -> colortex6 (kept from frame to frame): the frozen frames.
//
// tracerRate times a second the picture is stamped into colortex6 ("stamp", program/state.glsl) and
// then left alone (longer while the camera stands still: fadeStep): it stays where it was on the screen, however the view moves on, and fades (or
// flies, spirals, drips: movedFrom). Only what the filter lets through goes in (lib/tracing.glsl),
// and the bright parts of a frame outlast the dim ones. While it fades it softens, and slides
// through the rainbow. Alpha: how many seconds ago each pixel was frozen.
//
// program/melt.glsl lays it over the picture, only where it is the brighter of the two: a frame that
// was just stamped looks exactly like the picture, so the stamping itself never flickers.
// Dark things need the opposite, and a map of their own: colortex7 (darkFrames, below).
//
// Immortal tracers ("When you die"): from death until the respawn nothing fades.
#include "/lib/uniforms.glsl"
#include "/lib/pass.glsl"
#ifdef FSH
#include "/lib/space.glsl"
uniform sampler2D colortex6, colortex7;
#define READS_PICTURE
#include "/lib/tracing.glsl"
float brightShare(float b, float at) { return smoothstep(at * (1.0 - 0.95 * tracerEdge), at * (1.0 + tracerEdge) + 1e-4, b); }
vec3 brightPart(vec3 c, float at, float edge) { return c * brightShare(peakOf(c), at); }
/* RENDERTARGETS: 6,7 */
layout(location = 0) out vec4 outBright;
layout(location = 1) out vec4 outDark;

// Water never holds still: frozen, all its ripples would lie over each other in every colour. It moves enough by itself,
// so only its glints are frozen. (0: all of it, 1: only those)
float waterHere(vec2 uv) {
    int mat = int(texelFetch(colortex4, ivec2(clamp(uv + jitter, 0.0, 0.9999) * resolution), 0).a * 255.0 + 0.5);
    return mat == MAT_WATER && immortal < 0.5 ? 1.0 : 0.0;
}

vec4 brightFrames(vec2 uv) {
    float dt = clamp(deltaTime, 0.0, 0.1);
    bool forever = immortal > 0.5;
    vec4 was;
    if (tracerMove == tracerMove_still) was = texture(colortex6, uv);
    else {
        vec2 at = movedFrom(uv, dt);
        was = frozenAt(colortex6, at) * inView(at);
    }
    if (tracerSplit > 0.0) {
        vec2 off = (uv - 0.5) * dt * 0.14 * tracerSplit, at = movedFrom(uv, dt);
        was.r = frozenAt(colortex6, at - off).r * inView(at - off);
        was.b = frozenAt(colortex6, at + off).b * inView(at + off);
    }
    vec3 old = was.rgb;
    float age = was.a + dt;
    if (!forever) {
        // softer: a share of the pixels around, the same per second at any frame rate
        vec2 r = pixelSize * 1.5;
        vec3 near = (texture(colortex6, uv + vec2(r.x, r.y)).rgb + texture(colortex6, uv + vec2(-r.x, r.y)).rgb +
                     texture(colortex6, uv + vec2(r.x, -r.y)).rgb + texture(colortex6, uv - r).rgb) * 0.25;
        old = mix(old, near, 1.0 - exp(-fadeStep * tracerSoft * 25.0));
        // fading: half every tracerFade seconds, faster the dimmer it is
        float l = luminance(old);
        old *= exp2(-fadeStep / tracerFade * mix(2.2, 0.9, smoothstep(0.1, 1.2, l)));
        old *= exp2(-dt * 9.0 * wiped);     // (just respawned: the pile goes)
        old = max(old - fadeStep * 0.02, 0.0);  // (and all the way to nothing)
        // round the rainbow: the colours turn into each other
        float turn = fadeStep * 1.6 * vibeTrail * tracerColour * min(intensity, 1.5) / max(tracerFade, 0.2);
        old = hueTurned(old, clamp(turn, 0.0, 0.5) * 0.3333);
    }

    if (stamp > 0.5) {
        vec3 c = texture(colortex0, uv).rgb * tracerExposure();
        // (Eyes and Fractal paint whites on everything: only what outshines them, lights and glints,
        // is frozen there, or their copies would bury the pattern. At position 0 they go in too.)
        float over = (patternStyle == patternStyle_eyes || patternStyle == patternStyle_fractal) && steadyReach(uv) > 0.0 ? 1.6 * min(intensity * groundPattern, 1.0) : 0.0;
        over *= clamp(tracerThreshold / 0.35, 0.0, 1.0);
        vec3 pass = c * darkShare(peakOf(c));
        if (tracerFilter == tracerFilter_high || tracerFilter == tracerFilter_both)
            pass = max(pass, brightPart(c, tracerThreshold + over, tracerEdge));
        pass *= mix(1.0, smoothstep(1.3, 2.6, peakOf(c)), waterHere(uv));
        // how bright it was counts up to a few times white: the sun should fade too
        pass *= min(1.0, 2.5 / max(peakOf(pass), 1e-4));
        if (tracerLook == tracerLook_outlines) pass *= outlineAt(uv);
        // (in the pile only what is clearly brighter is new: the rest keeps its age, and its colour)
        float a = peakOf(pass), b = peakOf(old);
        age *= 1.0 - (forever ? smoothstep(1.05, 1.4, a / max(b, 1e-3)) : smoothstep(0.85, 1.0, a / max(b, 1e-3)));
        // (the brighter frame takes the place, whole: the brightest red, green and blue of several frames
        // together would be white)
        old = forever || tracerBlend == tracerBlend_solid ? max(old, pass) : mix(old, pass, smoothstep(0.70, 1.0, a / max(b, 1e-3)));
    }
    return vec4(old, min(age, 600.0));
}

// Frozen frames of dark things: the same the other way round. program/melt.glsl lays them over the
// picture only where they are the darker of the two. rgb: what was there, alpha: how much is left.
vec4 darkFrames(vec2 uv) {
    float dt = clamp(deltaTime, 0.0, 0.1);
    bool forever = immortal > 0.5;
    vec2 at = movedFrom(uv, dt);
    vec4 old = tracerMove == tracerMove_still ? texture(colortex7, uv) : frozenAt(colortex7, at) * vec4(1.0, 1.0, 1.0, inView(at));
    if (!forever) {
        // (softer: colours count by how much is left of them)
        vec2 r = pixelSize * 1.5;
        vec4 n = vec4(0.0);
        for (int i = 0; i < 4; ++i) {
            vec4 x = texture(colortex7, uv + r * vec2(i % 2 * 2 - 1, i / 2 * 2 - 1));
            n += vec4(x.rgb * x.a, x.a) * 0.25;
        }
        float soft = 1.0 - exp(-fadeStep * tracerSoft * 25.0);
        vec4 m = mix(vec4(old.rgb * old.a, old.a), n, soft);
        old = vec4(m.a > 1e-4 ? m.rgb / m.a : old.rgb, m.a);
        old.a = max(old.a * exp2(-fadeStep / tracerFade * 1.2 - dt * 9.0 * wiped) - fadeStep * 0.02, 0.0);
    }
    if (stamp > 0.5) {
        vec3 c = min(texture(colortex0, uv).rgb * tracerExposure(), vec3(2.5));
        float w = darkShare(peakOf(c)) * (1.0 - waterHere(uv));
        if (tracerLook == tracerLook_outlines) w *= outlineAt(uv);
        // over what is there already: the darker of the two
        vec3 both = mix(c, min(old.rgb, c), old.a);
        old.rgb = mix(old.rgb, both, w / max(w + old.a * (1.0 - w), 1e-4));
        old.a = max(old.a, w);
    }
    return old;
}

void main() {
    bool on = intensity > 0.0 && (tracers > 0.0 || deathEffect == deathEffect_immortal && (immortal > 0.5 || wiped > 0.001));
    outBright = on ? brightFrames(uv) : vec4(0.0);
    outDark = darkOnes && on ? darkFrames(uv) : vec4(0.0);
    if (any(isnan(outBright)) || any(isinf(outBright))) outBright = vec4(0.0);
    if (any(isnan(outDark)) || any(isinf(outDark))) outDark = vec4(0.0);
}
#endif
