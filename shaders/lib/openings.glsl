// lib/openings.glsl: a portal's opening as the hyperbolic plane, for lib/portal.glsl and lib/endportal.glsl: squares,
// eight to a corner, that get smaller and denser toward every edge
const float squareHalf = 0.76428;             // from a square's middle to its side; next, what one square's step does
const float stepCh = 2.41421356, stepSh = 2.19736823, sideTanh = 0.64359425;

vec2 sinC(vec2 z) { float a = exp(z.y), b = 1.0 / a; return 0.5 * vec2(sin(z.x) * (a + b), cos(z.x) * (a - b)); }
vec2 cosC(vec2 z) { float a = exp(z.y), b = 1.0 / a; return 0.5 * vec2(cos(z.x) * (a + b), -sin(z.x) * (a - b)); }
// at: from the opening's middle; size: half the opening, the short way first. Where that is in the upper half plane; the middle is (0, 1)
vec2 halfPlaneOf(vec2 at, vec2 size) {
    const float pi = 3.14159265;
    float q = exp(-2.0 * pi * size.y / size.x);
    vec2 z = 0.5 * pi * vec2(at.x, at.y + size.y) / size.x;
    vec2 over = 2.0 * pow(q, 0.25) * (sinC(z) - q * q * sinC(3.0 * z));
    vec2 under = vec2(1.0, 0.0) - 2.0 * q * cosC(2.0 * z);
    return vec2(dot(over, under), over.y * under.x - over.x * under.y) / dot(under, under);
}
// a place of the half plane as a point of the plane (x, y, and how far out)
vec3 planeOf(vec2 u, bool turned) {
    float d = dot(u, u);
    vec3 x = vec3(2.0 * u.x, d - 1.0, d + 1.0) / (2.0 * max(u.y, 1e-5));
    return turned ? x.yxz : x;
}
// moved by a step of the plane
vec3 stepped(vec3 x, vec2 by) {
    float len = length(by);
    if (len < 1e-5) return x;
    vec2 way = by / len;
    float along = dot(x.xy, way), s = sinh(len), c = cosh(len);
    return vec3(x.xy + way * (along * (c - 1.0) + x.z * s), x.z * c + along * s);
}
// as a place in its square (0..1 both ways, copies times)
vec2 squareOf(vec3 x, float copies) {
    for (int i = 0; i < 16; ++i) {
        vec2 a = abs(x.xy);
        if (max(a.x, a.y) <= x.z * sideTanh) break;
        if (a.x > a.y) x.xz = vec2(x.x * stepCh - sign(x.x) * x.z * stepSh, x.z * stepCh - a.x * stepSh);
        else x.yz = vec2(x.y * stepCh - sign(x.y) * x.z * stepSh, x.z * stepCh - a.y * stepSh);
    }
    // (even steps along its middle lines, and the same along both of two sides that meet)
    vec2 k = clamp(x.xy / x.z, -sideTanh, sideTanh);
    return fract((0.5 + vec2(0.5, -0.5) * atanh(k) / squareHalf) * copies);
}
vec2 squareAt(vec2 u, vec2 by, bool turned, float copies) { return squareOf(stepped(planeOf(u, turned), by), copies); }
