// lib/film.glsl (from MXB Acid): the colours of a thin film of oil on water: light mirrored by its top and its
// underside meets again, and which colours survive depends on how thick the film is and how
// slanted you look at it. (Real interference, for three wavelengths.)
vec3 filmAt(vec2 place, float facing) {
    vec2 p = place * 0.9 + 0.5 * vec2(smoothNoise(place * 0.7 + flow * 0.05), smoothNoise(place * 0.7 + 40.0 - flow * 0.04));
    float n = smoothNoise(p + flow * 0.03) + 0.5 * smoothNoise(p * 2.7 - flow * 0.05);
    float thick = 250.0 + 700.0 * n / 1.5;  // nanometres
    float path = 2.0 * 1.4 * thick * sqrt(1.0 - (1.0 - facing * facing) / 1.96);
    return 0.5 - 0.5 * cos(6.2831853 * path / vec3(650.0, 532.0, 450.0));
}

// --- the sun's light under water: shafts, each in the colour of the film where it came in ---------
// the way to the sun, as water bends it (never more than 49 degrees from straight up)
vec3 sunUnderWater() { return -refract(-normalize(vec3(lightDirection.x, max(lightDirection.y, 0.02), lightDirection.z)), vec3(0.0, 1.0, 0.0), 0.75); }
// where a shaft through this place meets one level, the same for all of the shaft (x and z, metres)
vec2 shaftOf(vec3 place) { vec3 l = sunUnderWater(); return place.xz - l.xz / l.y * (place.y - 63.0); }
// its colour: about as bright as white light
vec3 shaftColour(vec2 q) {
    vec3 c = filmAt(q * 0.38 + 11.0, 1.0);
    c = max(mix(vec3(luminance(c)), c, 1.25), 0.03);
    return mix(vec3(1.0), c / max(luminance(c), 0.25), clamp(oilFilm * intensity, 0.0, 1.0) * 0.9);
}
// how much light runs down here: the swells gather it into shafts that wander, split and close
float shaftLight(vec2 q) {
    float t = time * 0.22;
    vec2 b = q + vec2(sin(q.y * 0.45 + t), cos(q.x * 0.4 - t * 0.8)) * 0.7;
    float wide = smoothNoise(b * 0.55 + vec2(t, -t * 0.6)), fine = smoothNoise(b * 1.5 - vec2(t * 1.1, t * 0.7));
    return smoothstep(0.42, 0.80, wide * 0.62 + fine * 0.38) * 2.6 + 0.10;
}
