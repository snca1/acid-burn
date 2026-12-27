// lib/sky.glsl (from MXB Acid): the light of the sky, for every pass that needs it.
//
// The sky is worked out once a frame into small round maps: straight up in the middle, the
// horizon on the circle (skyMapUv).
//   airMap    the air alone (program/air.glsl)
//   dome      air, clouds and pattern (program/dome.glsl); domeSoft: the same, blurred
//   skyAll, skySide  the light of the whole sky on a surface (program/ambient.glsl)
// Units: linear light, a white wall in the midday sun about 1 to 2, the sun's disc 60.
uniform sampler2D airMap, dome, domeSoft, cloudMap;

float dayAmount() { return smoothstep(-0.12, 0.10, sunHeight); }

// what is left of the sun's light after its way through the air: white overhead, red low down
vec3 sunTint() {
    float h = max(sunHeight, 0.0);
    float mass = 1.0 / (h + 0.15 * pow(3.885 + degrees(asin(min(h, 1.0))), -1.253));
    return exp(-mass * vec3(0.045, 0.105, 0.235));
}
// the light that casts the shadows: the sun by day, the moon by night; the End has a violet one
vec3 lightColor() {
#ifdef DIM_NETHER
    return vec3(0.0);
#elif defined DIM_END
    return vec3(0.95, 0.70, 1.25) * 1.1 * sunStrength;
#else
    float d = smoothstep(-0.03, 0.06, sunHeight), n = smoothstep(-0.02, 0.1, -sunHeight);
    return (sunTint() * d * 3.4 * sunStrength + vec3(0.34, 0.45, 0.75) * 0.40 * n) * (1.0 - 0.85 * rainAmount);
#endif
}
// how much of the open sky a place sees, from its light map (the Nether and the End have none)
float openSky(float map) {
#ifdef DIM_OVERWORLD
    return map * map * map;
#else
    return 1.0;
#endif
}
// 0 deep in a cave .. 1 under the sky, for the air around you
float eyeOpen() { return openSky(clamp(float(eyeBrightnessSmooth.y) / 240.0, 0.0, 1.0)); }

vec2 skyMapUv(vec3 dir) { return dir.xz / (1.0 + abs(dir.y)) * 0.496 + 0.5; }
vec3 skyMapDir(vec2 uv) {
    vec2 p = (uv - 0.5) / 0.496;
    float m = dot(p, p);
    if (m > 1.0) { p /= sqrt(m); m = 1.0; }
    return normalize(vec3(2.0 * p.x, 1.0 - m, 2.0 * p.y) / (1.0 + m));
}
vec3 airAt(vec3 dir) { return textureLod(airMap, skyMapUv(normalize(vec3(dir.x, max(dir.y, 0.0), dir.z) + vec3(1e-6, 0.0, 0.0))), 0.0).rgb; }

// 0..1: out in the void, under the world
float inVoid(float y) {
#ifdef DIM_OVERWORLD
    return 1.0 - smoothstep(-100.0, -66.0, y);
#elif defined DIM_END
    return 1.0 - smoothstep(-40.0, 0.0, y);
#else
    return 0.0;
#endif
}
// below the horizon, past the last of the land: haze over a darker ground
float underHorizon(float y) {
#ifdef DIM_OVERWORLD
    return mix(1.0, 0.55, smoothstep(0.0, 0.5, -y));
#else
    return 1.0;
#endif
}

// what the sky and the ground around give a surface that faces n
vec3 ambientAt(vec3 n) {
    vec3 u = normalize(vec3(n.x, max(n.y, 0.05), n.z)), w = u * u;
    vec3 side = skySide[u.x > 0.0 ? 0 : 1].rgb * w.x + skySide[2].rgb * w.y + skySide[u.z > 0.0 ? 3 : 4].rgb * w.z;
    vec3 above = mix(skyAll.rgb, side, 0.5);
    vec3 below = (skyAll.rgb * 0.5 + lightColor() * max(lightDirection.y, 0.0) * 0.25) * vec3(0.20, 0.17, 0.13);
#ifdef DIM_NETHER
    below = skyAll.rgb * vec3(1.3, 0.7, 0.5);  // (lava below)
#endif
#ifdef DIM_NETHER
    above *= 1.7; below *= 1.7;
#endif
    return mix(below, above, 0.5 + 0.5 * n.y) * skyStrength;
}
vec3 skyLight() { return skyAll.rgb; }
// the sky in a mirror as rough as this (0: polished)
vec3 skyMirror(vec3 r, float rough) {
    vec2 uv = skyMapUv(r);
    vec3 c = mix(textureLod(dome, uv, 0.0).rgb, textureLod(domeSoft, uv, 0.0).rgb, smoothstep(0.05, 0.5, rough));
    return r.y < 0.0 ? c * mix(1.0, 0.25, smoothstep(0.0, 0.2, -r.y)) : c;
}

// --- clouds: altocumulus, a thin high sheet of small puffs side by side, drawn out into rows,
// with sky in the gaps between them and in wide lanes between the fields -------------------------
const float cloudHeight = 2600.0, cloudTop = 3100.0;  // metres above the camera
const float puffSize = 260.0;                         // metres from one puff to the next

float solidNoise(vec3 p) {
    vec3 i = floor(p), f = fract(p);
    f = f * f * (3.0 - 2.0 * f);
    vec2 a = i.xy + f.xy + 0.5;
    return mix(noiseAt(a + i.z * vec2(37.0, 17.0)).r, noiseAt(a + (i.z + 1.0) * vec2(37.0, 17.0)).r, f.z);
}

vec2 cloudDrift() { return time * vec2(13.0, 5.5) * cloudSpeed; }  // metres the wind has carried them

// where the fields of puffs are, seen from above: 0..1
float cloudCover(vec2 xz) {
    vec2 p = (xz + cloudDrift()) * 0.00028;
    float n = smoothNoise(p) * 0.6 + smoothNoise(p * 2.3 + 31.0) * 0.28 + smoothNoise(p * 5.1 + 7.0) * 0.12;
    float cover = mix(cloudAmount, 1.0, rainAmount * 0.65);
    return clamp((n - mix(0.66, 0.14, cover)) * 3.0, 0.0, 1.0) * step(0.001, cover);
}
// one field's puffs, seen from above: 1 in the middle of a puff, 0 in the gaps around it
float cloudPuffs(vec2 xz, float cover) {
    vec2 p = xz + cloudDrift();
    // rows across the wind, bending slowly; the puffs a little wider than deep
    p = mat2(0.92, 0.39, -0.39, 0.92) * p;
    p += (vec2(smoothNoise(p * 0.00065), smoothNoise(p * 0.00065 + 19.0)) - 0.5) * 900.0;
    // and small bends, so that no two puffs have the same outline
    p += (vec2(smoothNoise(p * 0.0085 + 3.0), smoothNoise(p * 0.0085 + 41.0)) - 0.5) * 130.0;
    vec2 q = p / (puffSize * vec2(1.25, 0.9)), cell = floor(q), f = q - cell;
    float near = 8.0, next = 8.0, big = 0.0;
    for (int j = -1; j <= 1; ++j)
        for (int i = -1; i <= 1; ++i) {
            vec2 o = vec2(i, j);
            vec4 r = noiseAt(cell + o + 0.5);
            // (each wanders about its own place: the field keeps changing shape)
            vec2 at = o + 0.5 + 0.30 * sin(r.xy * 40.0 + time * 0.02 * cloudSpeed) - f;
            float d = dot(at, at);
            if (d < near) { next = near; near = d; big = r.z; }
            else next = min(next, d);
        }
    float gap = sqrt(next) - sqrt(near);  // 0 halfway to the next puff
    float puff = smoothstep(0.0, 0.75, gap) * (0.55 + 0.45 * big);
    // toward the edge of a field the puffs shrink and stand apart, in its middle they touch;
    // rain narrows the gaps
    puff = clamp(puff * (0.65 + 0.70 * cover) - (1.0 - cover) * 0.38 + 0.10 * cover, 0.0, 1.0);
    return mix(puff, 0.7, rainAmount * 0.35 * cover) * smoothstep(0.0, 0.18, cover);
}
// how thick the cloud is at a point (p.y from the camera). extra: more or less of it here (the
// sky's pattern gathers the clouds along its lines). fine: with the small billows
float coverHeld = -1.0;  // (0 or more: the cover is known already; coverLast: what it was)
float coverLast = 0.0;
float cloudThick(vec3 p, float extra, bool fine) {
    float h = (p.y - cloudHeight) / (cloudTop - cloudHeight);
    if (h <= 0.0 || h >= 1.0) return 0.0;
    vec3 w = p;
    // the rows roll through themselves
    w.xz += intensity * 90.0 * vec2(sin(p.z * 0.0021 + flow * 0.21), sin(p.x * 0.0023 - flow * 0.17));
    // and curl over like marbled ink, the top going another way than the base
    if (cloudLife > 0.0) {
        float much = min(intensity, 1.5) * cloudLife;
        vec2 k = w.xz * 0.0034;
        k += 0.9 * sin(k.yx * 1.3 + flow * vec2(0.09, -0.07));
        w.xz += much * (190.0 * vec2(sin(k.y * 1.9 + flow * 0.12), -sin(k.x * 1.7 - flow * 0.10)) + 200.0 * (h - 0.4) * vec2(cos(k.x + k.y + flow * 0.16), sin(k.x - k.y + flow * 0.13)));
    }
    float cover = coverHeld >= 0.0 ? coverHeld : cloudCover(w.xz);
    coverLast = cover;
    cover = clamp(cover + extra * smoothstep(0.0, 0.3, cover), 0.0, 1.0);
    if (cover <= 0.01) return 0.0;
    float puff = cloudPuffs(w.xz, cover);
    if (puff <= 0.01) return 0.0;
    // a small dome on a flatter base
    float up = h - 0.30;
    float d = clamp((sqrt(puff) - (up > 0.0 ? up / 0.66 : -up / 0.28)) * 1.1, 0.0, 1.0);
    if (d <= 0.0) return 0.0;
    vec3 q = (w + vec3(cloudDrift(), 0.0).xzy) * 0.011;
    q.y -= time * 0.01 * cloudSpeed;
    float n = solidNoise(q);
    if (fine) n = n * 0.48 + solidNoise(q * 2.6 + 5.0) * 0.32 + solidNoise(q * 6.7 + 11.0) * 0.20;
    return clamp(d - (1.0 - d) * n * 1.05, 0.0, 1.0);
}
// how much cloud is over a place (seen from above), for the sun's disc and the shadows
float cloudAt(vec2 xz) { return smoothstep(0.15, 0.85, cloudCover(xz)); }
// The sunlight that gets through the clouds to a place (program/cloudmap.glsl); farther off, about how much.
vec2 cloudMapMiddle() { return floor(cameraPosition.xz / 8.0) * 8.0; }
// where the light through this place meets the height of the camera: the same for all of a shaft
vec2 beamOf(vec3 place) { return place.xz - lightDirection.xz / max(lightDirection.y, 0.12) * (place.y - cameraPosition.y); }
vec4 cloudGate(vec3 place) {
#ifndef DIM_OVERWORLD
    return vec4(1.0);
#endif
    vec2 g = beamOf(place), q = (g - cloudMapMiddle()) / 2048.0;
    float off = smoothstep(0.40, 0.49, max(abs(q.x), abs(q.y)));
    vec4 c = off < 1.0 ? textureLod(cloudMap, q + 0.5, 0.0) : vec4(1.0);
    if (off > 0.0) c = mix(c, vec4(1.0 - 0.7 * cloudAt(g + lightDirection.xz / max(lightDirection.y, 0.12) * (cloudHeight + 200.0))), off);
    return c;
}
// on the land
vec3 cloudShadow(vec3 place) {
#ifdef CLOUD_SHADOWS
    return mix(vec3(1.0), cloudGate(place).rgb, cloudShade);
#else
    return vec3(1.0);
#endif
}

// scattering: more light toward (g > 0) where the sun is
float phaseOf(float c, float g) { float k = 1.0 + g * g - 2.0 * g * c; return (1.0 - g * g) / (12.566 * k * sqrt(k)); }
