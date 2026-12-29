#version 300 es
precision highp float;

// One step of the blur pyramid (dual Kawase): `up` 0 halves the source,
// 1 doubles it. Reads stay inside `validUV`, the part of the sample that was
// on the screen, so a pane at the screen edge does not pull in black.

uniform sampler2D tex;
uniform vec2 texel;     // half a source texel, times the blur's spread
uniform vec4 validUV;   // min.xy, max.xy
uniform int up;
uniform float top;       // SDR white: brighter highlights are cut there

in vec2 v_texcoord;
layout(location = 0) out vec4 fragColor;

vec3 at(vec2 offset) {
    // clamped: a float framebuffer holds unbounded values, and one of them
    // would light up everything around it. HDR's SDR white is above 1
    return clamp(texture(tex, clamp(v_texcoord + offset, validUV.xy, validUV.zw)).rgb, 0.0, top);
}

void main() {
    vec3 sum;
    if (up == 0) {
        sum = at(vec2(0.0)) * 4.0;
        sum += at(vec2(-texel.x, -texel.y)) + at(vec2(texel.x, -texel.y));
        sum += at(vec2(-texel.x, texel.y)) + at(vec2(texel.x, texel.y));
        sum /= 8.0;
    } else {
        sum = at(vec2(-2.0 * texel.x, 0.0)) + at(vec2(2.0 * texel.x, 0.0));
        sum += at(vec2(0.0, -2.0 * texel.y)) + at(vec2(0.0, 2.0 * texel.y));
        sum += 2.0 * (at(vec2(-texel.x, texel.y)) + at(vec2(texel.x, texel.y)));
        sum += 2.0 * (at(vec2(-texel.x, -texel.y)) + at(vec2(texel.x, -texel.y)));
        sum /= 12.0;
    }
    fragColor = vec4(sum, 1.0);
}
