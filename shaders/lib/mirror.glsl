// lib/mirror.glsl: what a mirror shows: a ray bounced off the surface and followed over the screen,
// and the sky where it finds nothing.
vec3 mirrored(vec3 pos, vec3 n, vec3 r, float rough, float sky, float turn) {
    vec3 image = isEyeInWater == 1 ? vec3(0.012, 0.060, 0.070) * (lightColor() * 0.4 + skyLight()) : skyMirror(r, rough) * openSky(sky);
    vec2 hit;
    float dist = length(pos);
    vec3 from = (gbufferModelView * vec4(pos + n * max(0.03, 0.006 * dist), 1.0)).xyz;
#ifdef REFLECTIONS
    if (traceScreen(from, viewDirectionOf(r), 96.0, reflectionSteps, turn, hit)) {
        vec2 edge = smoothstep(vec2(0.0), vec2(0.08), hit) * (1.0 - smoothstep(vec2(0.92), vec2(1.0), hit));
        image = mix(image, min(texture(colortex0, hit).rgb, vec3(20.0)), edge.x * edge.y);
    }
    #ifdef DISTANT_HORIZONS
    else if (isEyeInWater != 1) {
        // past the ray's end: the far land in that direction, which looks the same from here and there
        vec3 to = viewDirectionOf(r);
        vec2 at = screenOf(to * 1e4).xy;
        if (to.z < 0.0 && onScreen(at)) {
            float z = solidDepthAt(at);
            vec2 edge = smoothstep(vec2(0.0), vec2(0.08), at) * (1.0 - smoothstep(vec2(0.92), vec2(1.0), at));
            if (!skyDepth(z) && linearOf(z) > dist + 96.0) image = mix(image, min(texture(colortex0, at).rgb, vec3(20.0)), edge.x * edge.y);
        }
    }
    #endif
#endif
    return image;
}
