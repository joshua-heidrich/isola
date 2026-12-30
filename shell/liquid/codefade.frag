#version 440
// A group that fades in milk: type and chips get weaker, which the material can read,
// a picture stays whole (liquid/Arrival.qml has the reason)
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4  qt_Matrix;
    float qt_Opacity;
    float strength;
    float least;       // pictures leave at once when it is below that
};
layout(binding = 1) uniform sampler2D source;

void main() {
    vec4 d = texture(source, qt_TexCoord0);
    float whole = smoothstep(0.985, 0.996, d.a) * step(least, strength);
    fragColor = d * mix(strength, 1.0, whole) * qt_Opacity;
}
