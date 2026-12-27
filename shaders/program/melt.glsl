// program/melt.glsl: the view itself. Far things sway, stretch and drip, more toward the edges of the
// view and hardly where you look; the picture leans in and out with the breath; the frozen
// frames (program/tracers.glsl) hang over it; and things shimmer at their outlines.
// Your own hand never moves.
#include "/lib/uniforms.glsl"
#include "/lib/pass.glsl"
#ifdef FSH
#include "/lib/space.glsl"
#include "/lib/hyper.glsl"
uniform sampler2D colortex5, colortex6, colortex7;
#include "/lib/tracing.glsl"
layout(rgba16f) uniform image2D veilImg, ghostImg;
/* RENDERTARGETS: 0 */
layout(location = 0) out vec4 outColour;

vec2 meltAt(vec2 p, float t) {
    vec2 q = p * 3.0;
    q += 0.6 * vec2(sin(q.y * 1.7 + t * 0.43), sin(q.x * 1.5 - t * 0.37));
    q += 0.4 * vec2(sin(q.y * 2.9 - t * 0.61), cos(q.x * 2.6 + t * 0.53));
    vec2 d = vec2(sin(q.x + q.y * 1.3 + t * 0.5), sin(q.y * 1.1 - q.x * 0.9 + t * 0.44));
    d.y += 0.7 * sin(p.x * 17.0 + 2.0 * sin(p.x * 5.0 + t * 0.2)) * sin(t * 0.33 + p.y * 2.0);  // (dripping)
    return d;
}

// a frozen frame's colours as it ages. (now: how much it differs from what is there: one that lies
// on what it shows keeps the picture's colours, or things standing still would change colour with
// every frame that is frozen)
vec3 aged(vec3 g, float age, float now) {
    float l = luminance(g), k = (1.0 - exp(-age * 7.0)) * now, peak = max(g.r, max(g.g, g.b));
    vec3 c = g;
    if (tracerLook == tracerLook_rainbow) c = rainbow(age * 0.9 + 0.1) * mix(l, peak, 0.5) * 1.7;
    else if (tracerLook == tracerLook_opposite) {
        // the other side of the colour wheel, and strongly
        c = max(vec3(2.0 * l) - g, 0.0);
        c = max(mix(vec3(l), c, 2.2), 0.0);
    } else if (tracerLook == tracerLook_heat) {
        float h = clamp(l / (l + 0.45) * 1.25, 0.0, 1.0);
        c = clamp(vec3(h * 3.0 - 0.7, h * 3.0 - 1.7, h < 0.4 ? sin(h * 7.85) : h * 5.0 - 4.0), 0.0, 1.0);
        c = c * c * 1.6 + vec3(0.02, 0.0, 0.05); c *= min(1.0, 1.25 * l / max(luminance(c), 1e-4));  // (no brighter than it was, or freezing a frame would show as a pulse)
    }
    if (immortal > 0.5) c = mix(c, rainbow(age * 0.23 + l * 0.5) * (0.3 * l + 0.7 * peak) * 1.6, deathColour * (tracerLook == tracerLook_natural || tracerLook == tracerLook_outlines ? 1.0 : 0.35));
    return mix(g, c * tracerGlow, k);
}

// --- frozen frames you can see through --------------------------------------------------------------
// Pure colour: a hue at full strength, never grey.
vec3 pureOf(vec3 c) {
    float lo = min(c.r, min(c.g, c.b)), hi = max(c.r, max(c.g, c.b));
    return clamp((c - lo) / max(hi - lo, 1e-4), 0.0, 1.0);
}
// The colour of a frame: what was there, if that had a colour, on a rainbow it runs through as it ages, so that
// each frozen frame has its own and a trail comes apart into all of them. (a little toward the place's colours)
vec3 prismOf(vec3 g, float age, vec2 uv) {
    float hi = max(g.r, max(g.g, g.b)), lo = min(g.r, min(g.g, g.b)), h = log2(1.0 + age * 2.6) * 0.36 + 0.14 * (uv.x + uv.y) + flow * 0.03;
    vec3 wheel = 0.5 + 0.5 * cos(kTurn * (h - vec3(0.0, 0.3333, 0.6667)));
    wheel = pureOf(mix(wheel, rainbow(h), 0.30));
    float has = smoothstep(0.25, 0.60, (hi - lo) / max(hi, 1e-4)) * (1.0 - tracerColour * 0.6);
    vec3 own = pureOf(g);
    if (tracerLook == tracerLook_rainbow) has = 0.0;
    else if (tracerLook == tracerLook_opposite) { own = 1.0 - own; has = max(has, 0.8 * smoothstep(0.1, 0.3, (hi - lo) / max(hi, 1e-4))); }
    else if (tracerLook == tracerLook_heat) { wheel = mix(vec3(1.0, 0.75, 0.05), vec3(0.75, 0.0, 0.85), smoothstep(0.0, 1.2, age)); has = 0.0; }
    return pureOf(mix(wheel, own, has * 0.7) + 1e-3 * wheel);
}
// what the filter lets in of a colour, as it goes into the frames
vec3 letIn(vec3 c) {
    float b = peakOf(c), share = tracerFilter == tracerFilter_high ? 0.0 : darkShare(b);
    if (tracerFilter == tracerFilter_high || tracerFilter == tracerFilter_both) share = max(share, 1.0 - belowOf(b, tracerThreshold));
    return c * share * min(1.0, 2.5 / max(b * share, 1e-4));
}
// c: the picture, at: where. What is seen keeps its light and its detail: frames only turn its colour, and their
// outlines shine over it.
vec3 seenThrough(vec3 c, vec2 at, vec2 uv, float exposure, float much) {
    vec4 g = texture(colortex6, at);
    vec3 seen = c * exposure;
    // --- is there something here that has moved on? (a frame lying on what it shows must not show, or things
    // standing still would be dyed. It may have faded a little since it was frozen, and holds only what the filter let in)
    vec3 kept = letIn(seen);
    float slack = 1.0 - exp2(-min(g.a, 1.5 / float(tracerRate)) * 1.8 / (tracerFade * max(trailLife, 1.0)));
    // (small patches of both, not single pixels: a frame that has crept by half a pixel has not moved on, and the
    // grain of a block's texture is not a thing that moves)
    vec2 px = pixelSize * max(resolution.y / 1080.0, 1.0) * 2.5;
    vec3 was = g.rgb, now = kept, plain = c;
#ifdef TRACER_DETAIL
    for (int i = 0; i < 4; ++i) {
        vec2 o = at + px * (i < 2 ? vec2(i == 0 ? 1.0 : -1.0, 0.4) : vec2(-0.4, i == 2 ? 1.0 : -1.0));
        was += texture(colortex6, o).rgb;
        vec3 n = texture(colortex0, o).rgb;
        plain += n;
        now += letIn(n * exposure);
    }
    was *= 0.2;
    now *= 0.2;
#endif
    vec3 d = abs(was - now) / (max(was, now) + 0.03);
    float gone = smoothstep(0.08 + slack, 0.28 + slack, max(d.r, max(d.g, d.b)));
    g.rgb = was;
    float hi = peakOf(g.rgb), here = hi / (hi + 0.10 + 0.12 * peakOf(seen)) * gone;
    // --- its outlines, from the frame itself
    float edge = 0.0;
#ifdef TRACER_DETAIL
    vec2 r = pixelSize * max(resolution.y / 1080.0, 1.0) * 1.6;
    float e0 = luminance(texture(colortex6, at + vec2(r.x, 0.0)).rgb), e1 = luminance(texture(colortex6, at - vec2(r.x, 0.0)).rgb);
    float e2 = luminance(texture(colortex6, at + vec2(0.0, r.y)).rgb), e3 = luminance(texture(colortex6, at - vec2(0.0, r.y)).rgb);
    edge = smoothstep(0.10, 0.55, length(vec2(e0 - e1, e2 - e3)) / (0.25 * (e0 + e1 + e2 + e3) + 0.03)) * here;
#endif
    // --- dark things leave the light's opposite: a stain
    if (darkOnes) {
        vec4 k = texture(colortex7, at);
        float darker = smoothstep(0.12 + slack, 0.5 + slack, (peakOf(seen) - peakOf(k.rgb)) / (peakOf(seen) + 0.03)) * k.a;
        if (darker * 0.7 > here) { g = vec4(k.rgb, (1.0 - k.a) * 1.6 + 0.5); here = darker * 0.7; }
    }
    // --- the veil: what is laid over the picture doesn't follow the frames, it flows after them. (they come and go
    // in steps, tracerRate a second, and all that is worked out from them jumps with each.) It comes softly and goes slower.
    // rgb: the hue, as much of it as there is; alpha: how strongly the outlines shine
    ivec2 spot = ivec2(gl_FragCoord.xy);
    vec4 aim = vec4(prismOf(g.rgb, g.a, uv) * here, edge), veil = imageLoad(veilImg, spot);
    if (any(isnan(veil)) || any(isinf(veil))) veil = vec4(0.0);
    float dt = clamp(deltaTime, 0.0, 0.1);
    vec4 pace = mix(vec4(0.32), vec4(0.13), step(vec4(peakOf(veil.rgb)), vec4(here)));
    pace.a = edge > veil.a ? 0.16 : 0.30;
    veil = mix(veil, aim, 1.0 - exp(-dt / pace));
    imageStore(veilImg, spot, veil);
    // (and the frozen picture itself, eased the same way: rgb by how much of it there is, alpha: how much)
    vec4 ghost = imageLoad(ghostImg, spot);
    if (any(isnan(ghost)) || any(isinf(ghost))) ghost = vec4(0.0);
    ghost = mix(ghost, vec4(g.rgb, 1.0) * here, 1.0 - exp(-dt / (here > ghost.a ? 0.13 : 0.32)));
    imageStore(ghostImg, spot, ghost);
    here = clamp((peakOf(veil.rgb) - 0.07) * 1.40, 0.0, 1.0);  // (what the easing takes off the peaks, given back)
    edge = min(veil.a, 1.0) * smoothstep(0.0, 0.15, here);
    if (here <= 0.003) return c;
    vec3 hue = pureOf(veil.rgb);
    float l = luminance(c), fill = tracerLook == tracerLook_outlines ? 0.12 : tracerBlend == tracerBlend_glow ? 0.45 : 0.80;
    float glow = tracerGlow * much;
    // (the hue is turned, not mixed in: half green and half pink would be grey)
    float w = clamp(smoothstep(0.0, 0.75, here) * much * fill * 1.15, 0.0, 0.95), most = peakOf(c), sat = (most - min(c.r, min(c.g, c.b))) / max(most, 1e-4);
    // (from green to pink is as far one way round as the other: always over blue, and by the colour of the patch, or
    // pixels side by side would go different ways)
    float way = smoothstep(0.0, 0.42, w);
    vec3 turned = pureOf(mix(pureOf(plain + 1e-5), hue, way) + 0.02 * hue + vec3(0.0, 0.12, 0.55) * way * (1.0 - way));
    turned = mix(vec3(1.0), turned, mix(sat, min(0.36 * tracerTint, 0.95), w));
    // (blue is a dark colour: as bright as the others it would be white, so it may be darker)
    c = mix(c, turned * l / max(luminance(turned), 0.34), smoothstep(0.0, 0.15, w));
    // (over that the frozen picture itself, half in its own colours, so that it is a thing hanging there and not only a tint)
    vec3 body = ghost.rgb / max(ghost.a, 1e-3) / exposure;
    body = mix(body, turned * luminance(body) / max(luminance(turned), 0.34), min(0.4 * tracerTint, 1.0));
    c = mix(c, body, tracerSolid * smoothstep(0.0, 0.45, w) * smoothstep(0.02, 0.15, ghost.a));
    // (light on top only as far as there is room for it: bright things don't burn out)
    float room = 1.0 / (1.0 + 1.6 * l * exposure);
    c += hue * room / exposure * glow * (edge * (0.15 + 0.48 * l * exposure) + here * (tracerBlend == tracerBlend_glow ? 0.16 : 0.055));
    return c;
}

// how far away it is here, 0..1: x for the sway (the sky: 1), y for hot air (the sky: 0). Between the four
// pixels around, by how near the middle of each is: a single one would switch sides at an edge with every frame's shift
vec2 farAt(vec2 uv) {
    vec2 p = (uv + jitter) * resolution - 0.5, at = floor(p), f = p - at, sum = vec2(0.0);
    vec4 z = depthsAt(ivec2(at)), w = vec4((1.0 - f.x) * (1.0 - f.y), f.x * (1.0 - f.y), (1.0 - f.x) * f.y, f.x * f.y);
    float slant = slantOf(uv);
    for (int i = 0; i < 4; ++i) {
        float d = linearOf(z[i]) * slant;
        sum += w[i] * (skyDepth(z[i]) ? vec2(1.0, 0.0) : vec2(smoothstep(3.0, 60.0, d), smoothstep(12.0, 90.0, d)));
    }
    return sum;
}

vec4 melted(vec2 uv) {
    vec2 at = uv, mid = uv - 0.5;
    float k = min(intensity * screenMelt * vibeMelt, 3.0), out2 = dot(mid, mid) * 2.0;
    bool own = steadyHand(uv);
    // potions: the view rolls like a boat (your hand, and where you aim, stay)
    if (!own && fxSway > 0.0) {
        float roll = (sin(time * 0.83) + 0.5 * sin(time * 0.51 + 1.0)) * 0.045 * fxSway;
        vec2 q = mid * vec2(resolution.x / resolution.y, 1.0) * (1.0 - 0.055 * fxSway);  // (closer, or the corners would show)
        q = vec2(q.x * cos(roll) - q.y * sin(roll), q.x * sin(roll) + q.y * cos(roll));
        at = q * vec2(resolution.y / resolution.x, 1.0) + 0.5;
        if (steadyHand(at)) at = uv;
    }
    // and waves run through it, of the kinds the effects have; the middle only just
    vec2 from = (at - 0.5) * vec2(resolution.x / resolution.y, 1.0), off = vec2(0.0);
    float r = length(from);
    if (!own) {
        vec2 a = fxWave[0].xy;
        if (a.x > 0.0) off += a.x * vec2(sin(from.y * 8.0 - a.y * 2.0 + 1.6 * sin(from.x * 3.1 + a.y * 0.5)) + 0.5 * sin(from.y * 15.0 - a.y * 3.3 + from.x * 4.0), 0.45 * sin(from.y * 6.0 - a.y * 2.0 + from.x * 5.0));
        a = fxWave[1].xy;
        if (a.x > 0.0) off += a.x * vec2(-from.y, from.x) * 2.6 * (sin(r * 8.5 - a.y * 2.0 + 0.8 * sin(a.y * 0.7)) + 0.5 * sin(a.y * 0.9));
        a = fxWave[2].xy;
        if (a.x > 0.0) off += a.x * from * 2.4 * sin(r * 13.0 - a.y * 2.2 + 1.1 * sin(atan(from.y, from.x + 1e-6) * 3.0 + a.y * 0.4) * smoothstep(0.0, 0.3, r));
        a = fxWave[3].xy;
        if (a.x > 0.0) off += a.x * vec2(0.25 * sin(from.y * 7.0 + a.y), (0.6 + 0.4 * sin(from.y * 4.0 + a.y * 1.9)) * (sin(from.x * 13.0 + 2.2 * sin(from.x * 4.7 + a.y * 0.4)) + 0.4 * sin(from.x * 29.0 - a.y * 0.6)));
        a = fxWave[4].xy;
        if (a.x > 0.0) off += a.x * vec2(sin(from.y * 4.1 + a.y * 1.7 + 1.3 * sin(from.x * 2.3 - a.y * 0.6)), 0.8 * sin(from.x * 3.7 - a.y * 1.4 + 1.3 * sin(from.y * 2.9 + a.y * 0.7)));
        off *= 0.0085 * (0.20 + 0.80 * smoothstep(0.05, 0.60, r)) * smoothstep(vec2(0.0), vec2(0.07), uv) * smoothstep(vec2(0.0), vec2(0.07), 1.0 - uv);
        // and it swells and sinks, as slowly as you breathe
        off -= from * fxSwell * 0.022 * (0.5 + 0.5 * sin(time * 1.05 + 0.6 * sin(time * 1.05))) * smoothstep(0.0, 0.5, r);
        vec2 to = at + off * vec2(resolution.y / resolution.x, 1.0);
        if (!steadyHand(to)) at = to;
    }
    // --- water: the whole view bends, in slow trains of waves that cross; most where you look through more of it
    float under = dive * waterWarp, run = own ? 0.0 : max(wetEyes * (1.0 - dive), splash) * min(waterWarp, 1.5);
    float sheet = 0.0;  // (the water running over your eyes also catches the light)
    if (!own && under + run > 0.0) {
        vec2 wob = vec2(0.0);
        if (under > 0.0) {
            float t = time;
            vec2 q = from * 5.5 + 0.9 * sin(from.yx * 4.1 + t * vec2(0.52, 0.43)) + flow * vec2(0.05, 0.03);
            wob = vec2(sin(q.y * 1.3 + t * 1.05) + 0.55 * sin(q.x * 2.1 + q.y * 1.7 - t * 1.5), cos(q.x * 1.2 - t * 0.9) + 0.55 * sin(q.y * 2.3 - q.x * 1.5 + t * 1.3));
            wob += 0.30 * vec2(sin(q.y * 5.3 - t * 2.2 + 1.5 * sin(q.x * 1.9)), sin(q.x * 4.9 + t * 2.0 + 1.5 * sin(q.y * 2.2)));
            wob *= 0.0140 * under * (0.40 + 0.80 * smoothstep(0.05, 0.75, r)) * (0.45 + 0.55 * farAt(uv).x);
            // (the moment you go under, or come up: a ring runs through it)
            wob += from * sin(r * 26.0 - t * 10.0) * 0.05 * dive * (1.0 - dive) * 4.0 * min(waterWarp, 1.5);
        }
        if (run > 0.0) {
            // and for a while after, in or out, it runs over your eyes
            float a = smoothNoise(vec2(from.x * 11.0, from.y * 1.9 + time * 1.3)), b = smoothNoise(vec2(from.x * 23.0 + 7.0, from.y * 3.1 + time * 2.1));
            wob += vec2(0.35 * (b - 0.5), a * 0.7 + b * 0.3 - 0.5) * 0.075 * run * run * (1.0 + 0.8 * dive);  // (more under water, where there is less to see it by)
            sheet = (a * 0.7 + b * 0.3 - 0.5) * run * run * dive;
        }
        wob *= smoothstep(vec2(0.0), vec2(0.06), uv) * smoothstep(vec2(0.0), vec2(0.06), 1.0 - uv);
        vec2 to = at + wob * vec2(resolution.y / resolution.x, 1.0);
        if (!steadyHand(to)) at = to;
    }
    if (!own && k > 0.0) {
        vec2 deep = farAt(uv);
        float away = deep.x;
        vec2 rim = smoothstep(vec2(0.0), vec2(0.08), uv) * smoothstep(vec2(0.0), vec2(0.08), 1.0 - uv);
        vec2 m = meltAt(squareUv(uv), flow) * vec2(resolution.y / resolution.x, 1.0);
        at += m * 0.0052 * k * (0.25 + 0.75 * away) * (0.35 + 1.3 * out2) * rim.x * rim.y;
        at -= mid * (0.5 + 0.5 * breath) * 0.012 * k * away;
        // hot air: it shivers over the ground, more the farther you look
        float hot = vibeShimmer * min(intensity, 1.5) * deep.y;
        if (hot > 0.0) at += vec2(sin(uv.y * 210.0 - time * 5.0 + 3.0 * sin(uv.x * 23.0 + time * 0.9)), 0.6 * sin(uv.y * 130.0 - time * 4.0 + uv.x * 31.0)) * 0.00075 * hot * rim.x * rim.y;
        if (steadyHand(at)) at = uv;
    }
    vec3 c = texture(colortex0, at).rgb;
    // potions: out of focus, streaming outward, seeing double; always least where you look
    float soft = fxBlur * (0.35 + 0.65 * smoothstep(0.0, 0.35, out2)) * (own ? 0.4 : 1.0) * 0.011;
    soft += (0.0026 * under * smoothstep(0.10, 0.9, out2) + 0.0030 * run) * (own ? 0.0 : 1.0);
    float rush = own ? 0.0 : fxStretch * (0.25 + 0.75 * fxPace) * smoothstep(0.04, 0.5, out2) * 0.16;
    if (max(soft, rush) > 0.0004) {
        vec3 sum = c; float n = 1.0;
        for (int i = 1; i < blurSamples; ++i) {
            float f = float(i) / float(blurSamples - 1), a = float(i) * 2.39996;
            vec2 o = vec2(cos(a) * resolution.y / resolution.x, sin(a)) * sqrt(f) * soft - mid * rush * f;
            float w = 1.0 - 0.6 * f;
            sum += min(texture(colortex0, at + o).rgb, vec3(12.0)) * w; n += w;
        }
        c = sum / n;
    }
    if (fxDouble > 0.0 && !own) {
        float a = time * 0.37;
        vec2 o = vec2(cos(a) * resolution.y / resolution.x, 0.45 * sin(a * 1.7)) * 0.045 * fxDouble;
        c = mix(c, texture(colortex0, clamp(at + o, 0.0, 1.0)).rgb, 0.42 * min(fxDouble * 2.0, 1.0));
    }
    c *= 1.0 + 1.1 * clamp(sheet, -0.5, 0.5);
    vec2 bent = at;

    // outlines: where the distance jumps beside this pixel (program/taa.glsl)
#if defined TAA || defined CORNERS
    if (aura + fxAura > 0.0 && !own) {
        float a = texture(colortex5, at).a * (intensity * aura + fxAura * 0.8);
        c += mix(rainbow(uv.x * 1.7 + uv.y * 2.3 - flow * 0.12), fxInk, 0.4 * min(fxAura, 1.0)) * a * (0.35 * luminance(c) + 0.02);
    }
#endif

    bool piling = immortal > 0.5;
    if (tracers > 0.0 || piling || deathEffect == deathEffect_immortal && wiped > 0.001) {
        float exposure = (autoExposure > 0.0 && exposureNow > 0.0 ? exposureNow : 1.0) * exp2(exposureBias);
        float much = clamp(tracers * min(intensity, 1.25), 0.0, 1.0) * (own ? 0.35 : 0.85);
        if (piling) much = deathStrength * clamp(intensity * 2.0, 0.0, 1.0) * (own ? 0.6 : 0.95);
        else if (tracers <= 0.0) much = 0.85 * clamp(wiped * 2.0, 0.0, 1.0);
        // while you move, the middle clears a little: you have to see where you are going
        if (!piling && tracerBlend != tracerBlend_solid) {
            much *= mix(mix(0.55, 1.0, smoothstep(0.01, 0.16, dot(mid, mid))), 1.0, middle);
            return vec4(max(seenThrough(c, at, uv, exposure, much), 0.0), 1.0);
        }
        // (bent like the picture under them: else each frozen frame lies a little beside it, and with every
        // stamp far edges would jump there and back)
        vec4 ghost = texture(colortex6, at);
        vec3 seen = c * exposure, d = abs(ghost.rgb - seen) / (max(ghost.rgb, seen) + 0.03);
        // (in the pile everything turns through its colours, whatever is behind it)
        float now = piling ? 1.0 : smoothstep(0.08, 0.35, max(d.r, max(d.g, d.b)));
        bool plain = tracerLook == tracerLook_natural && tracerGlow == 1.0 && !piling;
        vec3 g = plain ? ghost.rgb : aged(ghost.rgb, ghost.a, now);
        c += max(g / exposure - c, 0.0) * much;
        if (tracerFilter != tracerFilter_high) {
            vec4 dark = texture(colortex7, bent);
            // (dark frames can't glow: they are stained instead)
            float stain = piling ? deathColour : tracerLook == tracerLook_rainbow || tracerLook == tracerLook_heat ? 1.0 : tracerColour * 0.5;
            vec3 at = dark.rgb / exposure;
            at += rainbow((1.0 - dark.a) * 1.3 + (piling ? flow * 0.12 + uv.x + uv.y + 0.35 * log2(luminance(dark.rgb) + 0.01) : 0.55)) * stain * (piling ? 0.55 * luminance(c) + 0.05 / exposure : 0.10 * luminance(c) * (1.0 - dark.a));
            c = mix(c, min(c, at), dark.a * much);
        }
    }
    return vec4(c, 1.0);
}

void main() { outColour = intensity > 0.0 || fxDye > 0.0 || wetEyes > 0.0 ? melted(uv) : texture(colortex0, uv); }
#endif
