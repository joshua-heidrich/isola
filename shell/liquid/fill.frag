#version 440
// A shape as a vessel: up to `level` it is full of colored glass, above that
// it is ice. The surface is level at rest and sloshes when it has been moved.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4  qt_Matrix;
    float qt_Opacity;
    vec4  full;        // premultiplied, as Qt hands colors over
    vec4  rest;
    vec2  size;        // px
    float level;       // 0..1
    float slosh;       // px
    float phase;
    float crest;        // of the shape in its box, 0..1
    float ground;
};
layout(binding = 1) uniform sampler2D source;

void main() {
    float body = texture(source, qt_TexCoord0).a;
    vec2  p = qt_TexCoord0 * size;
    float y = mix(ground, crest, level) * size.y;
    y += slosh * (0.65 * sin(p.x * 0.055 + phase) + 0.35 * sin(p.x * 0.11 - 1.7 * phase));
    // at the glass the liquid climbs a little, and its surface catches the light
    vec4 wet = mix(full, vec4(1.0), 0.55 * exp(-pow((p.y - y - 1.6) / 1.5, 2.0)) * step(40.0, size.y));
    vec4 ink = mix(rest, wet, smoothstep(-0.6, 0.6, p.y - y));
    fragColor = ink * body * qt_Opacity;
}
