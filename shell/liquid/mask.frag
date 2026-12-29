#version 440
// What is drawn in `source`, cut out exactly: as a circle, or running out towards
// its ends. A thinner part of a glass thread is clearer glass, no paler one.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4  qt_Matrix;
    float qt_Opacity;
    vec2  size;        // px
    float circle;      // 1: a circle
    float ends;        // px, left and right
    float sharp;       // screen px per px
};
layout(binding = 1) uniform sampler2D source;

void main() {
    vec2  p = qt_TexCoord0 * size;
    float a = 1.0;
    if (circle > 0.5) a = clamp((0.5 * min(size.x, size.y) - length(p - 0.5 * size)) * sharp + 0.5, 0.0, 1.0);
    if (ends > 0.0) a *= smoothstep(0.0, ends, p.x) * smoothstep(0.0, ends, size.x - p.x);
    fragColor = texture(source, qt_TexCoord0) * a * qt_Opacity;
}
