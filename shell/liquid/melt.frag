#version 440
// Letters that melt: the drawing is blurred and cut off again at one height,
// so neighbours run into each other and strokes pull together like drops do.
// `amount` 0 leaves everything as sharp as it is.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4  qt_Matrix;
    float qt_Opacity;
    float amount;
    float radius;      // px, at amount 1
    vec2  size;        // px
};
layout(binding = 1) uniform sampler2D source;

const float GLASS = 0.5;       // Theme.glassA: more than that is a picture

void main() {
    vec4 sharp = texture(source, qt_TexCoord0);
    vec4 sum = sharp;
    float total = 1.0;
    for (int i = 1; i <= 32; i++) {
        float r = sqrt(float(i) / 32.0), a = float(i) * 2.39996;
        float w = exp(-1.6 * r * r);
        sum += texture(source, qt_TexCoord0 + vec2(cos(a), sin(a)) * r * radius * amount / size) * w;
        total += w;
    }
    sum /= total;
    float body = sum.a / GLASS;
    float line = mix(0.5, 0.20, amount), soft = mix(0.5, 0.07, min(1.0, amount * 4.0));
    float a = smoothstep(line - soft, line + soft, body) * GLASS;
    // haze stays, and so do pictures; anything thin in between has not set yet
    a = max(max(a, min(sum.a, 0.06)), sum.a * max(smoothstep(0.5, 0.6, sum.a), 1.0 - min(1.0, amount * 4.0)));
    vec4 melted = vec4(sum.rgb / max(sum.a, 1e-4) * a, a);
    fragColor = mix(sharp, melted, min(1.0, amount * 5.0)) * qt_Opacity;
}
