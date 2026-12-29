#version 440
// A slider made of glass: a thread, cut straight at rest, with a bead on it.
// While the bead moves it drags the thread along and leaves a neck behind.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4  qt_Matrix;
    float qt_Opacity;
    vec4  full;        // up to the bead (Qt hands colors over premultiplied)
    vec4  rest;        // behind it
    vec4  bead;
    vec2  size;        // px
    float at;          // px, center of the bead
    float pull;        // px, how far it trails (sign: direction)
    float thick;       // half the thread
    float lean;        // the same behind the bead
    float r;           // the bead
    float inset;       // px, both ends
};

float capsule(vec2 p, float x0, float x1, float r) {
    return length(vec2(p.x - clamp(p.x, x0 + r, x1 - r), p.y)) - r;
}
float join(float a, float b, float k) {
    if (k < 0.01) return min(a, b);
    float h = max(k - abs(a - b), 0.0) / k;
    return min(a, b) - h * h * k * 0.25;
}

void main() {
    vec2  p = qt_TexCoord0 * size - vec2(0.0, size.y * 0.5);
    float s = min(abs(pull), 1.8 * r);
    // moving, the bead gets longer and thinner; its volume stays
    float rr = r * r / (r + 0.35 * s);
    float back = pull > 0.0 ? at - s : at, front = pull > 0.0 ? at : at + s;
    float drop = length(vec2(p.x - clamp(p.x, back, front), p.y)) - mix(rr, rr * (1.0 - 0.45 * abs(p.x - at) / max(s, 1.0)), step(0.5, s));
    float line = min(capsule(p, inset, max(at, inset + 2.0 * thick), thick), capsule(p, inset, size.x - inset, lean));
    float d = join(line, drop, min(s * 0.9, 16.0));
    float body = 1.0 - smoothstep(-0.5, 0.5, d * 1.0);
    vec4  ink = mix(full, rest, smoothstep(-0.5, 0.5, p.x - at));
    ink = mix(ink, bead, 1.0 - smoothstep(-1.0, 1.0, drop));
    fragColor = ink * body * qt_Opacity;
}
