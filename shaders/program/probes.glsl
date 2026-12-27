// program/probes.glsl (compute): global illumination. Points two blocks apart each send a few rays through the box of
// voxels every frame. Where a ray ends, the sun, the sky, the lamps there and what the probes there already know
// light the block, and its colour comes back: so light bounces once more every frame (lib/voxel.glsl).
#include "/lib/uniforms.glsl"
#define READS_VOXELS
#define READS_LAMPS
#include "/lib/voxel.glsl"
layout(local_size_x = 4, local_size_y = 4, local_size_z = 4) in;
const ivec3 workGroups = PROBE_GROUPS;
#ifdef PROBES
#include "/lib/space.glsl"
#include "/lib/hyper.glsl"
#include "/lib/sky.glsl"
#include "/lib/shadow.glsl"
#include "/lib/move.glsl"
layout(rgba16f) uniform image3D probeImg;
layout(std430, binding = 1) readonly buffer Found { uint found[]; };
// Is there anything within 5 blocks? In the open air nothing asks a probe
bool needed(ivec3 first) {
    ivec3 at = first + boxCorner(), lo = foundFirst(), a = max(at - 5 >> 3, lo), b = min(at + 6 >> 3, lo + kFound - 1);
    for (int z = a.z; z <= b.z; ++z) for (int y = a.y; y <= b.y; ++y) for (int x = a.x; x <= b.x; ++x)
        if (found[foundCell(ivec3(x, y, z))] != 0u) return true;
    return false;
}

// a ray through the box. false: it ran out
bool follow(vec3 a, vec3 d, out ivec3 v, out vec3 n, out float t, out uint x) {
    d += (1.0 - step(1e-4, abs(d))) * 1e-4;
    v = ivec3(floor(a)); n = vec3(0.0); t = 0.0; x = 0u;
    ivec3 s = ivec3(sign(d));
    vec3 e = abs(1.0 / d), at = (vec3(v) + step(0.0, d) - a) / d;
    for (int i = 0; i < probeReach * 2; ++i) {
        if (at.x < at.y && at.x < at.z) { t = at.x; v.x += s.x; at.x += e.x; n = vec3(-s.x, 0.0, 0.0); }
        else if (at.y < at.z) { t = at.y; v.y += s.y; at.y += e.y; n = vec3(0.0, -s.y, 0.0); }
        else { t = at.z; v.z += s.z; at.z += e.z; n = vec3(0.0, 0.0, -s.z); }
        if (t > float(probeReach) || !inVoxels(v)) return false;
        x = texelFetch(voxelMap, v, 0).r;
        if (isFull(x) || kindOf(x) == kLava) return true;
    }
    return false;
}

// the light on the side of a block that a ray found
vec3 lightOn(vec3 q, ivec3 air, vec3 n, float turn) {
    float sky = skyOn(voxelAt(air));
    vec3 pos = fromBox(q), c = ambientAt(n) * openSky(sky);
#ifdef DIM_NETHER
    c *= 0.3;
#else
    float ndl = dot(n, lightDirection);
    if (ndl > 0.0) {
        float lit = smoothstep(0.85, 0.95, sky);
    #ifdef SHADOWS
        // (a margin in metres, much less than a stair or a slab is thick, or the sun comes through the roof)
        vec3 still = pos + swellAt(pos), clip = shadowClipOf(still);
        float texel = shadowTexel(clip), slope = min(sqrt(1.0 - ndl * ndl) / max(ndl, 0.05), 4.0);
        clip = shadowClipOf(still + n * (0.04 + min(texel * 1.2, 0.2)));
        lit = mix(lit, texture(shadowtex1, shadowMapOf(clip) - vec3(0.0, 0.0, (0.03 + min(texel * slope, 0.25)) * shadowMetre())), inShadowMap(clip));
    #endif
        c += lightColor() * cloudShadow(pos + cameraPosition) * ndl * lit * 0.8 * probeSun;
    }
#endif
    // one of the lamps that reach it, the strong ones more often
    int list = listCell(air >> 2), many = int(lists[list]);
    float all_ = 0.0, w = 0.0, r = turn;
    uint one = 0u;
    for (int i = 1; i <= many; ++i) {
        uint e = lists[list + i];
        float l = lampLevel(clamp(levelAt(entryLevel(e), length(vec3(entryBox(e)) + 0.5 - q)), 0.0, 1.0));
        if (l <= 0.0) continue;
        all_ += l;
        // (each takes the place of the one before as often as it should; what is left of the random number serves again)
        float p = l / all_;
        if (r < p) { one = e; w = l; r /= p; } else r = (r - p) / (1.0 - p);
    }
    if (w > 0.0) {
        vec3 b = vec3(entryBox(one)) + 0.5, to = b - q;
        c += lampHue(colourOf(voxelAt(entryBox(one)))) * w * min(all_ / w, 4.0) * (0.25 + 0.75 * max(dot(n, to) / length(to), 0.0)) * wayTo(q, b) * torchStrength;
    }
    // and what has bounced here before
    ivec3 world = air + boxCorner() >> 1;
    int side = n.x > 0.5 ? 0 : n.x < -0.5 ? 1 : n.y > 0.5 ? 2 : n.y < -0.5 ? 3 : n.z > 0.5 ? 4 : 5;
    if (all(greaterThanEqual(world, probeCorner())) && all(lessThan(world, probeCorner() + kProbes))) {
        // (unless the probe there stands on the other side of a roof or a wall)
        float in_ = imageLoad(probeImg, probeTexel(world, 1)).a;
        if (in_ > -0.5 && wayTo(q + n * 0.06, vec3(world * 2 - boxCorner() + offsetOf(int(in_ + 0.5))) + 0.5) != vec3(0.0)) c += imageLoad(probeImg, probeTexel(world, side)).rgb;
    }
    return c;
}

void main() {
    ivec3 cell = ivec3(gl_GlobalInvocationID), world = cell + probeCorner(), first = world * 2 - boxCorner();
    // (new in the box: what is kept here belongs to a place that has left it on the other side)
    ivec3 before = world - (ivec3(floor(previousCameraPosition * 0.5)) - kProbes / 2);
    bool fresh = any(lessThan(before, ivec3(0))) || any(greaterThanEqual(before, kProbes));
    float since = deltaTime;
#if PROBE_TURNS > 1
    // Far from you the probes take turns, or there would be millions of rays a frame
    ivec3 off = abs(cell - kProbes / 2), part = world >> 2;
    if (max(off.x, off.z) >= 32 || off.y >= 16) {
        int turn = part.x + part.y * 5 + part.z * 3 + frameCounter;
        if (turn - PROBE_TURNS * int(floor(float(turn) / float(PROBE_TURNS))) != 0) {
            if (fresh) for (int s = 0; s < 6; ++s) imageStore(probeImg, probeTexel(world, s), vec4(0.0, 0.0, 0.0, s == 0 ? 0.0 : -1.0));
            return;
        }
        since *= float(PROBE_TURNS);
    }
#endif
    int own = -1;
    if (needed(first)) for (int i = 0; i < 8; ++i) if (!isFull(voxelAt(first + offsetOf(i)))) { own = i; break; }
    vec4 was[6];
    for (int s = 0; s < 6; ++s) was[s] = imageLoad(probeImg, probeTexel(world, s));
    fresh = fresh || was[1].a < -0.5;
    float age = fresh ? 0.0 : was[0].a;
    vec3 sum[6] = vec3[6](vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0), vec3(0.0));
    if (own >= 0) {
        vec3 from = vec3(first + offsetOf(own)) + 0.5, r = hash3Of(vec3(world & 255) + float(frameCounter & 1023) * vec3(0.7548, 0.5698, 0.4301));
        for (int i = 0; i < probeRays; ++i) {
            float y = 1.0 - 2.0 * (float(i) + r.x) / float(probeRays), a = float(i) * 2.39996 + r.y * 6.2831853, h = sqrt(max(1.0 - y * y, 0.0));
            vec3 d = vec3(cos(a) * h, y, sin(a) * h), n, c = vec3(0.0);
            ivec3 v; float t; uint x;
            if (!follow(from, d, v, n, t, x)) continue;
            if (kindOf(x) >= kLamp) {
                // Close to a lamp the game's own light says how bright it is; from afar it is the ray. A single lamp is
                // found too rarely for that and would flicker: only lakes and clusters
                float many = 0.0;
                for (int k = 0; k < 6; ++k) { ivec3 o = ivec3(0); o[k >> 1] = (k & 1) * 2 - 1; many += kindOf(voxelAt(v + o)) >= kLamp ? 1.0 : 0.0; }
                c = colourOf(x) * 4.0 * torchStrength * probeGlow * smoothstep(0.5, 3.0, many) * mix(0.25, 1.0, smoothstep(5.0, 15.0, t));
            } else {
                vec3 q = from + d * t + n * 0.02;
                // (a little more than its colour says: the game's textures are dark, and a room would hardly get any of it)
                c = min(colourOf(x) * 1.7, vec3(0.8)) * lightOn(q, v + ivec3(n), n, fract(r.z + float(i) * 0.618034));
            }
            c = min(c, vec3(8.0));
            vec3 p = max(d, 0.0), m = max(-d, 0.0);
            sum[0] += c * p.x; sum[1] += c * m.x; sum[2] += c * p.y; sum[3] += c * m.y; sum[4] += c * p.z; sum[5] += c * m.z;
        }
    }
    float much = max(1.0 / (age + 1.0), 1.0 - exp(-since / probeSettle));
    for (int s = 0; s < 6; ++s) {
        vec3 c = mix(fresh ? vec3(0.0) : was[s].rgb, sum[s] * 4.0 / float(probeRays), much);
        if (any(isnan(c)) || own < 0) c = vec3(0.0);
        imageStore(probeImg, probeTexel(world, s), vec4(c, s == 0 ? min(age + 1.0, 1000.0) : float(own)));
    }
}
#else
void main() {}
#endif
