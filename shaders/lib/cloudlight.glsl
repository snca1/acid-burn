// lib/cloudlight.glsl: a walk through the cloud layer: the light it sends (rgb) and how much of
// the sky behind shows through (a). Used at full quality by program/clouds.glsl and in a few steps
// by program/dome.glsl. (Needs lib/sky.glsl and lib/hyper.glsl before it.)
float cloudHue = 0.0, cloudWave = 0.5;  // the sky's pattern in this direction (program/clouds.glsl): it shows in the clouds too
vec4 cloudsAlong(vec3 dir, int steps, float start, float extra, bool fine) {
#ifndef DIM_OVERWORLD
    return vec4(0.0, 0.0, 0.0, 1.0);
#endif
    if (dir.y < 0.015) return vec4(0.0, 0.0, 0.0, 1.0);
    float t0 = cloudHeight / dir.y, t1 = min(cloudTop / dir.y, t0 + 6000.0);
    float faded = exp(-t0 / 19000.0);  // (far ones sink into the air)
    if (faded < 0.02) return vec4(0.0, 0.0, 0.0, 1.0);
    float ds = (t1 - t0) / float(steps), through = 1.0;
    vec3 eye = vec3(cameraPosition.x, 0.0, cameraPosition.z), L = lightDirection;
    float c = dot(dir, L);
    // toward the sun the thin edges light up; the second, wider lobe stands for light that has
    // bounced about inside
    float ph = mix(phaseOf(c, 0.75), phaseOf(c, -0.15), 0.45) + 0.03;
    float phSoft = phaseOf(c, 0.2);
    vec3 sun = lightColor() * 6.5, above = skyLight() * 0.9, sum = vec3(0.0);
    for (int i = 0; i < steps; ++i) {
        vec3 p = eye + dir * (t0 + (float(i) + start) * ds);
        float d = cloudThick(p, extra, fine);
        if (d <= 0.003) continue;
        // how much cloud lies between here and the sun
        // (fields are kilometres wide: the cover is the same a few steps on)
        float deep = 0.0, reach = 40.0;
        coverHeld = coverLast;
        for (int k = 0; k < 3; ++k) {
            deep += cloudThick(p + L * reach, extra, false) * reach;
            reach *= 2.0;
        }
        coverHeld = -1.0;
        deep *= 0.016;
        float h = (p.y - cloudHeight) / (cloudTop - cloudHeight);
        vec3 lit = sun * (exp(-deep) * ph + exp(-deep * 0.22) * phSoft * 0.45) * (1.0 - 0.6 * exp(-d * 6.0));
        lit += above * (0.35 + 0.65 * h);
        // mother of pearl: thin cloud splits the light by how much of it there is
        float pearl = intensity * cloudColour * mix(exp(-deep * 0.8), 0.65 + 0.35 * exp(-deep * 0.45), min(cloudTrip, 1.0));
        vec3 hue = rainbow(deep * 0.55 + d * 0.5 + c * 1.5 - flow * 0.03 + cloudTrip * (cloudHue * 0.6 + h * 0.35)) * 1.9;
        hue = mix(hue, hue * hue * 0.70, 0.6 * min(cloudTrip, 1.0));  // (deeper colours)
        lit *= mix(vec3(1.0), hue, clamp(pearl * (0.55 + 0.85 * cloudTrip), 0.0, 0.92));
        lit *= 1.0 - 0.35 * min(cloudTrip, 1.0);  // (white hot, no colour would show)
        // the pattern of the sky goes on in relief, and rings of colour stand in them around the sun
        // (and like marbled ink: soft dark lines run round every puff, following how thick it is)
        lit *= 1.0 - 0.38 * min(intensity * cloudTrip, 1.5) * smoothstep(0.35, 1.0, sin(log2(deep + 0.15) * 5.5 + h * 3.0 - flow * 0.35 + cloudHue * 6.2832));
        lit *= 1.0 + 0.9 * (cloudWave - 0.5) * min(intensity * cloudTrip, 1.5);
        float away = acos(clamp(c, -1.0, 1.0));
        lit *= mix(vec3(1.0), rainbow(away * 5.0 - flow * 0.05) * 1.8, clamp(0.65 * exp(-away * away * 7.0) * intensity * cloudTrip, 0.0, 0.8));
        float a = exp(-d * ds * 0.017);
        sum += through * (1.0 - a) * lit;
        through *= a;
        if (through < 0.02) { through = 0.0; break; }
    }
    // into the air with distance
    sum = mix(airAt(dir) * (1.0 - through), sum, faded);
    return vec4(sum, through);
}
