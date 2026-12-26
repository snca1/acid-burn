// lib/waves.glsl: the shape of the water's surface: swells, that breathe with the rest.
float swell(vec2 p) {
    vec2 w = time * vec2(0.35, 0.22);
    return smoothNoise(p * 0.9 + w) + 0.5 * smoothNoise(p * 2.3 - w * 1.7) + 0.22 * smoothNoise(p * 5.5 + w * 3.1)
        + intensity * 0.7 * sin(p.x * 0.8 + sin(p.y * 0.6 + flow * 0.5) * 1.5 + flow * 0.6);
}
// p: x and z in the world, dist: metres from you, up: 1 seen from above, -1 from below
vec3 waterNormal(vec2 p, float dist, float up) {
    vec2 e = vec2(0.06, 0.0);
    float h = swell(p), close = (1.0 - 0.75 * smoothstep(20.0, 120.0, dist)) * (1.0 - 0.8 * smoothstep(150.0, 900.0, dist));
    vec2 slope = vec2(swell(p + e.xy) - h, swell(p + e.yx) - h) / e.x * 0.06 * waterWaves * close;
    return normalize(vec3(-slope.x, 1.0, -slope.y)) * up;
}
