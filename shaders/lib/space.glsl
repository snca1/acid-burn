// lib/space.glsl: from the picture into the world and back, and the G-buffer.
//   colortex1  the surface's colour, a: the game's own corner shading
//   colortex2  the normal (xy), the block's own normal and the light map (two numbers in each of z, w)
//   colortex3  the pattern: hue, line, wave, how much
//   colortex4  smoothness, reflectance (as labPBR has it), glow, material
// Depth is one number everywhere (depthAt): 0..1 the game's own, 1..2 Distant Horizons' far land
// (its own depth, plus 1), 2 the sky. So what is nearer is always smaller.
uniform sampler2D colortex0, colortex1, colortex2, colortex3, colortex4, depthtex0, depthtex1;
#ifdef DISTANT_HORIZONS
uniform sampler2D dhDepthTex0, dhDepthTex1;
uniform mat4 dhProjection, dhProjectionInverse;
uniform int dhRenderDistance;
#endif

#define MAT_SOLID 1
#define MAT_PLANT 2
#define MAT_MOVING 4
#define MAT_HAND 5
#define MAT_GLOW 6
#define MAT_WATER 8
#define MAT_GLASS 9

vec2 octOf(vec3 n) {
    n /= abs(n.x) + abs(n.y) + abs(n.z);
    vec2 p = n.y >= 0.0 ? n.xz : (1.0 - abs(n.zx)) * vec2(n.x >= 0.0 ? 1.0 : -1.0, n.z >= 0.0 ? 1.0 : -1.0);
    return p * 0.5 + 0.5;
}
vec3 fromOct(vec2 p) {
    p = p * 2.0 - 1.0;
    vec3 n = vec3(p.x, 1.0 - abs(p.x) - abs(p.y), p.y);
    if (n.y < 0.0) n.xz = (1.0 - abs(n.zx)) * vec2(n.x >= 0.0 ? 1.0 : -1.0, n.z >= 0.0 ? 1.0 : -1.0);
    return normalize(n);
}
float pack2(vec2 v) { v = floor(clamp(v, 0.0, 1.0) * 255.0 + 0.5); return (v.x * 256.0 + v.y) / 65535.0; }
vec2 unpack2(float f) { f = floor(f * 65535.0 + 0.5); float a = floor(f / 256.0); return vec2(a, f - a * 256.0) / 255.0; }

bool handDepth(float z) { return z < 0.56; }
const float kSky = 2.0;
bool skyDepth(float z) { return z >= kSky; }
float depthAt(vec2 uv) {
    float z = textureLod(depthtex0, uv, 0.0).r;
    if (z < 1.0) return z;
#ifdef DISTANT_HORIZONS
    return 1.0 + min(textureLod(dhDepthTex0, uv, 0.0).r, 1.0);
#else
    return kSky;
#endif
}
// the four pixels round a corner at once: (0,0) (1,0) (0,1) (1,1), corner: the pixel numbers' middle, whole
vec4 depthsAt(ivec2 first) {
#ifdef DISTANT_HORIZONS
    vec2 a = (vec2(first) + 0.5) * pixelSize, b = pixelSize;
    return vec4(depthAt(a), depthAt(a + vec2(b.x, 0.0)), depthAt(a + vec2(0.0, b.y)), depthAt(a + b));
#else
    vec4 z = textureGather(depthtex0, vec2(first + 1) * pixelSize, 0).wzxy;
    return mix(z, vec4(kSky), step(vec4(1.0), z));
#endif
}
float solidDepthAt(vec2 uv) {  // through water and glass
    float z = textureLod(depthtex1, uv, 0.0).r;
    if (z < 1.0) return z;
#ifdef DISTANT_HORIZONS
    return 1.0 + min(textureLod(dhDepthTex1, uv, 0.0).r, 1.0);
#else
    return kSky;
#endif
}
bool isSky(vec2 uv) { return skyDepth(depthAt(uv)); }
bool isHand(vec2 uv) { return handDepth(depthAt(uv)); }

vec3 viewOf(vec2 uv, float z) {
#ifdef DISTANT_HORIZONS
    if (z > 1.0) {
        vec4 f = dhProjectionInverse * vec4(vec3(uv - jitter, z - 1.0) * 2.0 - 1.0, 1.0);
        return f.xyz / f.w;
    }
#endif
    vec3 p = vec3(uv - jitter, z) * 2.0 - 1.0;
    if (handDepth(z)) p.z /= MC_HAND_DEPTH;
    vec4 v = gbufferProjectionInverse * vec4(p, 1.0);
    return v.xyz / v.w;
}
// (seen from between the player's feet, turned like the world: add cameraPosition for the place)
vec3 worldOf(vec3 view) { return (gbufferModelViewInverse * vec4(view, 1.0)).xyz; }
vec3 directionAt(vec2 uv) { return normalize(mat3(gbufferModelViewInverse) * viewOf(uv, 0.9999)); }
vec3 viewDirectionOf(vec3 d) { return mat3(gbufferModelView) * d; }
vec3 screenOf(vec3 view) {
    vec4 q = gbufferProjection * vec4(view, 1.0);
    return q.xyz / q.w * 0.5 + 0.5;
}
float reachAt(vec2 uv) {  // metres to the surface; 0 for the sky
    float z = depthAt(clamp(uv, 0.0, 0.9999));
    return skyDepth(z) ? 0.0 : length(viewOf(uv, z));
}
// For whatever runs after program/taa.glsl: the picture stands still there, but the depth is still drawn a
// part of a pixel aside, elsewhere each frame. Read without that, edges far away would tremble.
bool steadyHand(vec2 uv) { return isHand(uv + jitter); }
float steadyReach(vec2 uv) { return reachAt(uv + jitter); }
float linearOf(float z);
// how much longer the way to a pixel is than straight ahead: for many looks round one place (reachAt = linearOf x this)
float slantOf(vec2 uv) { vec3 v = viewOf(uv, 0.7); return length(v) / max(-v.z, 1e-4); }
float linearOf(float z) {  // metres straight ahead
#ifdef DISTANT_HORIZONS
    if (z > 1.0) return dhProjection[3][2] / (z * 2.0 - 3.0 + dhProjection[2][2]);
#endif
    return gbufferProjection[3][2] / (z * 2.0 - 1.0 + gbufferProjection[2][2]);
}

// where something at this place in the picture was a frame ago
vec2 wasAt(vec2 uv, float z) {
    if (handDepth(z)) return uv;
    vec3 p;
    if (skyDepth(z)) p = directionAt(uv) * 1e5;
    else p = worldOf(viewOf(uv, z)) + cameraPosition - previousCameraPosition;
    vec4 q = gbufferPreviousProjection * (gbufferPreviousModelView * vec4(p, 1.0));
    return q.w <= 0.0 ? vec2(-1.0) : q.xy / q.w * 0.5 + 0.5;
}
bool onScreen(vec2 uv) { return all(greaterThan(uv, vec2(0.0))) && all(lessThan(uv, vec2(1.0))); }

struct Seen { vec3 albedo, normal, flat_; float corner, block, sky, smoothness, reflectance, glow; int mat; };
Seen seenAt(vec2 uv) {
    ivec2 i = ivec2(clamp(uv, 0.0, 0.9999) * resolution);
    vec4 a = texelFetch(colortex1, i, 0), b = texelFetch(colortex2, i, 0), c = texelFetch(colortex4, i, 0);
    Seen s;
    s.albedo = toLinear(a.rgb); s.corner = a.a;
    s.normal = fromOct(b.xy); s.flat_ = fromOct(unpack2(b.z));
    vec2 l = unpack2(b.w);
    s.block = l.x; s.sky = l.y;
    s.smoothness = c.r; s.reflectance = c.g; s.glow = c.b;
    s.mat = int(c.a * 255.0 + 0.5);
    return s;
}

// is what stands there (depth z) nearer than the ray (its depth in the game's own projection, which
// goes on a little past 1 for what lies beyond the loaded chunks)
bool nearer(float z, float ray) { return z < 1.0 ? z < ray : linearOf(z) < linearOf(ray); }

// a ray followed over the screen. false: it met nothing
bool traceScreen(vec3 from, vec3 dir, float most, int steps, float start, out vec2 hit) {
    hit = vec2(0.0);
    float len = dir.z > 0.0 ? min(most, (-near * 1.05 - from.z) / dir.z) : most;
    if (len <= 0.0) return false;
    vec3 a = screenOf(from), s = screenOf(from + dir * len) - a;
    vec3 room = (step(0.0, s) - a) / (abs(s) + 1e-9) * sign(s + 1e-12);
    s *= clamp(min(room.x, room.y), 0.0, 1.0);
    float before = 0.0;
    for (int i = 0; i < steps; ++i) {
        float f = (float(i) + start + 0.1) / float(steps);
        f *= sqrt(f);
        vec3 p = a + s * f;
        float z = solidDepthAt(p.xy);
        if (!skyDepth(z) && !handDepth(z) && nearer(z, p.z)) {
            float lo = before, hi = f;
            for (int k = 0; k < 6; ++k) {
                float m = (lo + hi) * 0.5;
                vec3 q = a + s * m;
                if (nearer(solidDepthAt(q.xy), q.z)) hi = m; else lo = m;
            }
            p = a + s * hi;
            float there = linearOf(solidDepthAt(p.xy)), here = linearOf(p.z);
            if (here - there < 0.25 + here * 0.03) { hit = p.xy; return true; }
        }
        before = f;
    }
    return false;
}
