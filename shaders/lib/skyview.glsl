// lib/skyview.glsl (from MXB Acid's sky/sky.glsl): the sky you see: the air, stars, sun and moon, the
// hyperbolic tiling grown over all of it, and the clouds in front.
uniform sampler2D colortex8;
// stars: the sky cut into cells, a few of them with a star at a place of its own inside
float starsAt(vec3 dir) {
    vec3 g = dir * 70.0, c = floor(g), h = hash3Of(c);
    if (h.x < 0.94) return 0.0;
    vec3 at = normalize(c + 0.25 + 0.5 * hash3Of(c + 91.0));  // (its direction: round on the sky)
    float wide = max(0.0011, pixelSize.y * 1.1), d = length(dir - at) / wide;
    float twinkle = 0.7 + 0.3 * sin(time * (2.0 + 3.0 * h.y) + h.z * 900.0);
    return exp(-d * d) * twinkle * (0.25 + 3.0 * h.z * h.z * h.z);
}

vec4 cloudsHere(vec2 uv) {
    vec2 size = vec2(textureSize(colortex8, 0)), g = uv * size - 0.5, f = fract(g);
    vec4 sum = vec4(0.0);
    float n = 0.0;
    for (int i = 0; i < 4; ++i) {
        ivec2 o = ivec2(i & 1, i >> 1);
        vec4 v = texelFetch(colortex8, clamp(ivec2(floor(g)) + o, ivec2(0), ivec2(size) - 1), 0);
        float w = (o.x == 1 ? f.x : 1.0 - f.x) * (o.y == 1 ? f.y : 1.0 - f.y) + 1e-4;
        if (v.a < 0.0) continue;
        sum += v * w;
        n += w;
    }
    return n > 0.0 ? sum / n : vec4(0.0, 0.0, 0.0, 1.0);
}

// Northern lights, in snow and in the End: curtains hanging in the dark, green below, the place's own
// colours above
vec3 auroraAt(vec3 dir) {
    if (dir.y < 0.03) return vec3(0.0);
    vec3 sum = vec3(0.0);
    vec2 b = dir.xz / (dir.y + 0.18);
    float turn = pixelNoise();
    for (int i = 0; i < 12; ++i) {
        float f = (float(i) + turn) / 12.0;
        vec2 q = b * (1.5 + f * 0.8) + vec2(flow * 0.012, 0.0);
        float bend = smoothNoise(q * 1.1 + 40.0 + flow * 0.03);
        float fold = 1.0 - abs(2.0 * smoothNoise(vec2(q.x * 0.55 + bend * 1.8, q.y * 1.5 + bend * 1.2 - flow * 0.02) + 9.0) - 1.0);
        fold *= fold; fold *= fold; fold *= fold;
        float rays = 0.55 + 0.45 * smoothNoise(vec2(q.x * 9.0 + bend * 5.0, q.y * 9.0) + flow * 0.1);
        sum += fold * rays * mix(vec3(0.10, 0.95, 0.42), mix(vibeInk, vibeInk2, bend) * 1.3, smoothstep(0.05, 0.6, f)) * exp(-f * 2.0);
    }
    return sum / 12.0 * smoothstep(0.03, 0.30, dir.y);
}

vec3 skyView(vec2 uv, vec3 dir) {
    // (under you the air of the dome above comes back: the horizon's would all run together in one point)
    vec3 c = airAt(vec3(dir.x, max(dir.y, -0.8 * dir.y), dir.z));
    float up = smoothstep(-0.02, 0.03, dir.y), clear = 1.0 - rainAmount;
#ifdef DIM_OVERWORLD
    float night = 1.0 - dayAmount();
    if (night > 0.0) {
        c += vec3(0.85, 0.92, 1.0) * starsAt(dir) * night * night * smoothstep(0.0, 0.25, abs(dir.y)) * clear;
        float m = dot(dir, moonDirection);
        float disc = smoothstep(0.99935, 0.9996, m);
        c += vec3(0.75, 0.84, 1.0) * (disc * (1.1 + 0.7 * smoothNoise(dir.xy * 160.0)) + pow(max(m, 0.0), 260.0) * 0.06) * night * up * clear;
    }
#elif defined DIM_END
    c += vec3(0.85, 0.75, 1.0) * starsAt(vec3(dir.x, abs(dir.y), dir.z)) * 0.8;
#endif

    if (vibeAurora > 0.01) {
#ifdef DIM_OVERWORLD
        float dark = (1.0 - dayAmount()) * clear;
#else
        float dark = 0.7;
#endif
        if (dark > 0.0) c += auroraAt(dir) * vibeAurora * dark * 1.5;
    }
    float below = inVoid(cameraPosition.y);
    c *= mix(underHorizon(dir.y), 1.0, 0.7 * below);
    float k = intensity * vibePattern * skyPattern;
    if (k > 0.0) {
        Pattern p = hyperSky(dir, 2.0 / (gbufferProjection[1][1] * viewHeight), flow);
        // (it rises out of the haze, up and down; where land ends at the horizon there is more of that)
#ifdef DIM_OVERWORLD
        float low = mix(mix(0.30, 0.85, below), 1.0, smoothstep(0.0, 0.30, abs(dir.y)));
#else
        float low = mix(0.80, 1.0, smoothstep(0.0, 0.30, abs(dir.y)));
#endif
        float white = whiteOf(p.wave) * min(k, 1.0) * low, black = blackOf(p.wave) * min(k, 1.0) * low;
        p.wave = waveOf(p.wave);
        vec3 hue = rainbow(p.hue);
        // colours the air itself, brighter and darker along the rings...
        c *= mix(vec3(1.0), hue * 2.0, clamp(k * (0.20 + 0.28 * p.wave), 0.0, 0.85) * low);
        c *= 1.0 + (p.wave - 0.5) * 0.45 * min(k, 1.5) * low;
        // ... and the lines glow with a light of their own, which is most of what is there at night
        c += rainbow(p.hue + 0.35) * p.line * (luminance(c) * 0.55 + 0.028) * k * low;
        c = mix(c, vec3(luminance(c) * 1.7 + 0.02), white * 0.75) * (1.0 - 0.85 * black);
    }

#ifdef DIM_OVERWORLD
    float s = dot(dir, sunDirection), sunUp = smoothstep(-0.06, 0.0, sunHeight) * up * clear;
    vec4 cl = cloudsHere(uv);
    c = c * cl.a + cl.rgb;
    // (the disc is so bright that even a cloud that hides the sky would leave it white: it goes sooner, reddening)
    c += sunTint() * smoothstep(0.99955, 0.99985, s) * 60.0 * sunUp * pow(vec3(cl.a), vec3(4.5, 5.5, 7.0));
#endif
    return c;
}
