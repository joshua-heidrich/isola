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
    // (the soft edge of a picture belongs to it: left behind alone it would be a thin line)
    vec2  px = vec2(dFdx(qt_TexCoord0.x), dFdy(qt_TexCoord0.y)) * 1.5;
    float whole = max(d.a, max(max(texture(source, qt_TexCoord0 + vec2(px.x, 0.0)).a, texture(source, qt_TexCoord0 - vec2(px.x, 0.0)).a),
                               max(texture(source, qt_TexCoord0 + vec2(0.0, px.y)).a, texture(source, qt_TexCoord0 - vec2(0.0, px.y)).a)));
    fragColor = d * mix(strength, step(least, strength), smoothstep(0.985, 0.996, whole)) * qt_Opacity;
}
