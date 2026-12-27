// lib/portal.glsl: the inside of a nether portal: the game's own texture, animated as always, laid out on the hyperbolic plane.
// The whole opening is that plane: a conformal map (an elliptic sine, by its theta series) takes the rectangle to it, so nothing
// is stretched, and its edges are infinitely far away. Texture squares are about their usual size in the middle and get
// smaller and denser toward every edge. They meet eight to a corner ({4, 8}): the fewest, above the flat four, for which
// each one's right side always meets the next one's left, and its top the next one's bottom, as in the plain tiling.
// The colours are the place's in the Nether (portalHue, from program/state.glsl), the texture's own elsewhere.
#include "/lib/openings.glsl"
#define PORTAL_LAYERS 24  // how many layers the depth has
// the texture there. sprite: its middle and half its size in the atlas
vec4 portalTexel(vec2 at, vec4 sprite, float lod) {
    vec2 edge = 0.5 * exp2(max(lod, 0.0)) / (2.0 * abs(sprite.zw) * vec2(textureSize(gtexture, 0)));
    edge = min(edge, 0.5);
    vec4 c = textureLod(gtexture, sprite.xy + (clamp(at, edge, 1.0 - edge) * 2.0 - 1.0) * sprite.zw, max(lod, 0.0));
    return vec4(toLinear(c.rgb), c.a);
}
// its colour. c: the texel, bright: how bright it is, 1 on average. In the Nether the swirls take the biome's colours:
// the darker in the dark parts, the other in the light ones, the accent in the lightest
vec3 portalColour(vec3 c, float bright) {
    const vec3 seen = vec3(0.3, 0.5, 0.2);
    bool other = dot(portalHue[0].rgb, seen) > dot(portalHue[1].rgb, seen);
    vec3 own = mix(portalHue[other ? 1 : 0].rgb, portalHue[other ? 0 : 1].rgb, smoothstep(0.6, 2.2, bright));
    own = mix(own, portalHue[2].rgb, 0.7 * smoothstep(2.0, 4.0, bright)) * 0.42 * bright;
    return mix(c * 1.5, own, portalHue[1].a);
}
// What is behind: bent, blurred and with its colours pulled apart, like looking through something alive. bend: to where, in
// the picture; blur: how far round it. Only what really is behind the portal counts, not its frame or your hand
vec3 behindPortal(vec2 here, vec2 bend, float blur, float turn) {
    vec3 sum = vec3(0.0), all_ = vec3(1e-4);
    vec2 aspect = vec2(resolution.y / resolution.x, 1.0);
    for (int i = 0; i < 14; ++i) {
        float g = (float(i) + 0.5) / 14.0, a = (float(i) * 0.381966 + turn) * 6.2831853;
        // (red goes less far than blue)
        vec2 to = here + (bend * (0.65 + 0.70 * g) + vec2(cos(a), sin(a)) * sqrt(fract(g * 5.0 + 0.1)) * blur) * aspect;
        to = 1.0 - abs(1.0 - abs(to));  // (past the picture's edge it is mirrored)
        vec3 w = vec3(smoothstep(0.75, 0.0, g), smoothstep(0.55, 0.0, abs(g - 0.5)), smoothstep(0.25, 1.0, g));
        w *= solidDepthAt(clamp(to, 0.0, 0.9999)) > gl_FragCoord.z ? 1.0 : 0.002;
        sum += texture(colortex11, to).rgb * w;
        all_ += w;
    }
    return sum / all_;
}
// at: across the opening from its middle, in blocks. size: half of it. lean: how far the look goes sideways for each step inward
// rgb: the swirls' own light, a: how much they hide. lens: which way they bend the light behind them, and how much of them is here
vec4 portalAt(vec2 at, vec2 size, vec2 lean, vec4 sprite, out vec2 lens) {
    bool turned = size.x > size.y;
    vec2 u = turned ? halfPlaneOf(at.yx, size.yx) : halfPlaneOf(at, size);
    vec2 ux = dFdx(u), uy = dFdy(u);
    float copies = max(floor(min(size.x, size.y) * 0.6 + 0.5), 1.0), texels = 2.0 * abs(sprite.z) * float(textureSize(gtexture, 0).x);
    // a pixel's width there, in texels
    float wide = max(length(ux), length(uy)) / max(u.y, 1e-5) * texels * copies / (2.0 * squareHalf);
    float lod = min(log2(max(wide, 1e-4)) - 0.5, log2(texels));
    vec2 drift = vec2(0.0, mod(flow * 0.10 * portalDrift, 2.0 * squareHalf));
    const vec2 taps[4] = vec2[4](vec2(-0.125, -0.375), vec2(0.375, -0.125), vec2(0.125, 0.375), vec2(-0.375, 0.125));
    const vec3 seen = vec3(0.3, 0.5, 0.2);
    vec3 whole = portalTexel(vec2(0.5), sprite, log2(texels)).rgb;
    float mean = max(dot(whole, seen), 1e-3);
    // --- the front
    vec4 front = vec4(0.0);
    float raised = 0.0;
    for (int i = 0; i < 4; ++i) {
        vec2 v = u + ux * taps[i].x + uy * taps[i].y;
        v.y = max(v.y, 1e-5);
        vec2 p = squareAt(v, drift, turned, copies);
        vec4 c = portalTexel(p, sprite, lod);
        front += c * 0.25;
        // lit from above: a texel's upper edge catches the light, its lower edge is in shade
        raised += 0.25 * (dot(c.rgb, seen) - dot(portalTexel(fract(p - vec2(0.35, 0.6) / texels), sprite, lod).rgb, seen));
    }
    float bright = dot(front.rgb, seen) / mean, light = smoothstep(0.6, 2.2, bright), top = smoothstep(0.60, 1.7, bright);
    // --- behind it: the look goes on inward, layer by layer. The swirls stand out of the depth, the brighter the further, so
    // each has walls that show from the side. Every layer is moved along the plane itself, so toward the edges the depth
    // gets finer with the swirls and nothing ever leaves the opening
    vec3 deep = vec3(0.0);
    float open = 1.0;
#if PORTAL_LAYERS > 0
    lean = lean / (1.0 + 0.75 * length(lean)) * portalDepth * 1.15 / min(size.x, size.y);  // (about 0.65 blocks deep)
    for (int i = 1; i <= PORTAL_LAYERS && open > 0.03; ++i) {
        float down = float(i) / float(PORTAL_LAYERS);
        vec2 v = u + ux * taps[i & 3].x + uy * taps[i & 3].y;
        v.y = max(v.y, 1e-5);
        vec3 c = portalTexel(squareAt(v, drift + lean * down, turned, copies), sprite, lod + 0.3).rgb;
        float b = dot(c, seen) / mean, need = mix(2.1, 0.45, down);
        float there = smoothstep(need - 0.25, need + 0.25, b) * (i == PORTAL_LAYERS ? 1.0 : 0.75);
        // darker further in, with light that wells up from the bottom
        deep += open * there * portalColour(c, b) * (0.85 * exp(-3.2 * down) + 0.07);
        open *= 1.0 - there;
    }
#endif
    vec3 col = portalColour(front.rgb, bright);
    col = mix(deep + col * 0.06, col, top);
    col *= 1.0 + clamp(raised / mean, -1.0, 1.0) * 0.45;
    col += col * light * 0.5;  // the swirls glow
    float solid = smoothstep(0.45, 1.25, bright);
    lens = vec2(clamp(raised / mean, -1.0, 1.0), solid);
    // (the swirls stay solid; the depth between them opens)
    float shut = mix(0.80 + 0.17 * (1.0 - open), 0.06 + 0.42 * (1.0 - open), portalClear);
    return vec4(max(col, vec3(0.0)) * portalGlow, mix(shut, 0.97, solid));
}
