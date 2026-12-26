// lib/shadow.glsl: the sun's shadows, soft as real ones: sharp where a thing touches the ground,
// blurred the farther its shadow falls. With the acid effects the blur differs for red, green
// and blue, so the soft edge comes apart into a rainbow. Stained glass colours the light; water
// bunches it into caustics.
#ifndef VSH
#include "/lib/film.glsl"
uniform sampler2D shadowtex0, shadowcolor0;
uniform sampler2DShadow shadowtex1;
#endif
// (the map is finer near you)
const float kShadowNear = 0.10;
float shadowBend(vec2 p) { return kShadowNear + (1.0 - kShadowNear) * length(p); }
vec3 shadowClipOf(vec3 pos) { return (shadowProjection * (shadowModelView * vec4(pos, 1.0))).xyz; }
vec3 shadowMapOf(vec3 clip) { return vec3(clip.xy / shadowBend(clip.xy), clip.z * 0.2) * 0.5 + 0.5; }

#ifndef VSH
// light bunched by water's ripples on what lies under it (p: x and z in metres)
float causticsAt(vec2 p, float depth) {
    float t = time * 0.6;
    vec2 q = p * 2.4;
    q += vec2(sin(q.y * 1.3 + t), sin(q.x * 1.7 - t * 0.8)) * 0.6;
    q += (vec2(smoothNoise(p * 0.5), smoothNoise(p * 0.5 + 9.0)) - 0.5) * 2.0;
    float a = sin(q.x * 2.1 + t) + sin(q.y * 1.9 - t * 1.1);
    float b = sin((q.x + q.y) * 1.6 - t * 0.7) + sin((q.x - q.y) * 1.4 + t * 0.9);
    float ridge = 1.0 - abs(a + b) * 0.25;
    return pow(clamp(ridge, 0.0, 1.0), mix(10.0, 3.0, clamp(depth / 4.0, 0.0, 1.0)));
}

float inShadowMap(vec3 clip) { return 1.0 - smoothstep(0.88, 0.98, max(length(clip.xy), abs(clip.z) * 0.2)); }

// one look, for the fog. (rgb: coloured by glass; deep: metres of water the light came through)
vec3 sunAt(vec3 pos, out float deep) {
    deep = 0.0;
#ifndef SHADOWS
    return vec3(pow(clamp(float(eyeBrightnessSmooth.y) / 240.0, 0.0, 1.0), 3.0));
#endif
    vec3 c = shadowClipOf(pos);
    float in_ = inShadowMap(c);
    if (in_ <= 0.0) return vec3(1.0);
    vec3 m = shadowMapOf(c);
    float lit = texture(shadowtex1, m);
    vec3 l = vec3(lit);
    float over = m.z - texture(shadowtex0, m.xy).r;
    if (lit > 0.0 && over > 0.0) {
        vec4 t = texture(shadowcolor0, m.xy);
        if (t.a > 0.6) l *= t.rgb;
        else if (t.a > 0.1) deep = over / (abs(shadowProjection[2][2]) * 0.1);
    }
    return mix(vec3(1.0), l, in_);
}
vec3 sunAt(vec3 pos) { float deep; return sunAt(pos, deep); }

// pos: from the camera, n: the block's own normal, turn: 0..1 random. sky: what the light map says
vec3 softShadow(vec3 pos, vec3 n, float turn, float sky) {
    float beyond = smoothstep(0.85, 0.95, sky);
#ifndef DIM_OVERWORLD
    beyond = 1.0;
#endif
#ifndef SHADOWS
    return vec3(beyond);
#endif
    vec3 clip = shadowClipOf(pos);
    float in_ = inShadowMap(clip);
    if (in_ <= 0.0) return vec3(beyond);
    float f = shadowBend(clip.xy), texel = 2.0 * shadowDistance / float(shadowMapResolution) * f * f / kShadowNear;  // metres
    float facing = clamp(dot(n, lightDirection), 0.05, 1.0), slope = min(sqrt(1.0 - facing * facing) / facing, 4.0);
    clip = shadowClipOf(pos + n * (0.02 + texel * 1.2));
    float metre = abs(shadowProjection[2][2]) * 0.1, wideOf = abs(shadowProjection[0][0]);  // to the map's depth; to clip
    float z = clip.z * 0.1 + 0.5;
    float gap = 0.0, found = 0.0;
    for (int i = 0; i < 6; ++i) {
        float a = turn * 6.2831853 + float(i) * 2.39996;
        vec2 p = clip.xy + vec2(cos(a), sin(a)) * sqrt((float(i) + 0.5) / 6.0) * 0.45 * wideOf;
        float d = z - texture(shadowtex0, p / shadowBend(p) * 0.5 + 0.5).r;
        if (d > (0.05 + 0.2 * slope) * metre) { gap += d; found += 1.0; }
    }
    float away = found > 0.0 ? gap / found / metre : 0.0;  // metres to what casts it
    float wide = clamp(away * 0.014, 0.004, 0.40) * shadowSoftness + texel * 0.8;
    z -= (0.01 + min((texel + wide * 0.5) * slope * 0.5, 0.35)) * metre;
    vec3 sum = vec3(0.0), all_ = vec3(0.0), dye = vec3(0.0);
    float dyed = 0.0, water = 0.0, deep = 0.0;
    float split = clamp(rainbowShadows * intensity, 0.0, 1.5);
    for (int i = 0; i < shadowSamples; ++i) {
        float g = (float(i) + 0.5) / float(shadowSamples), a = (turn + 0.37) * 6.2831853 + float(i) * 2.39996;
        vec2 p = clip.xy + vec2(cos(a), sin(a)) * sqrt(g) * wide * (1.0 + 0.8 * split) * wideOf;
        p = p / shadowBend(p) * 0.5 + 0.5;
        // red counts the outer samples more, blue the inner ones
        vec3 w = mix(vec3(1.0), vec3(smoothstep(0.1, 0.9, g), smoothstep(0.75, 0.25, abs(g - 0.45)), smoothstep(0.7, 0.1, g)) + 0.05, min(split, 1.0));
        sum += texture(shadowtex1, vec3(p, z)) * w;
        all_ += w;
        float over = z - texture(shadowtex0, p).r;
        if (over > 0.0) {
            vec4 t = texture(shadowcolor0, p);
            if (t.a > 0.6) { dye += t.rgb; dyed += 1.0; }
            else if (t.a > 0.1) { water += 1.0; deep += over / metre; }
        }
    }
    vec3 l = sum / all_;
    float n_ = float(shadowSamples);
    l *= (dye + (n_ - dyed)) / n_;
    if (water > 0.0) {
        deep /= water;
        vec2 entry = pos.xz + cameraPosition.xz + lightDirection.xz * deep;
        float e = 0.05 * intensity;  // (each colour bends a little differently in the ripples)
        vec3 net = causticStrength <= 0.0 ? vec3(1.0) : vec3(causticsAt(entry - e, deep), causticsAt(entry, deep), causticsAt(entry + e, deep));
        net *= mix(vec3(1.0), shaftColour(shaftOf(pos + cameraPosition)), 0.75);  // (where a coloured shaft lands)
        l *= mix(vec3(1.0), exp(-deep * vec3(0.30, 0.07, 0.05) * waterFog) * mix(vec3(1.0), 0.35 + 2.2 * net, causticStrength), water / n_);
    }
    return mix(vec3(beyond), l, in_);
}
#endif
