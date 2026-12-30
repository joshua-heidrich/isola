#version 300 es
precision highp float;

// What the desk behind a scene gives to every pixel of it (matter.frag), and what is
// so soft that it need not be asked for in every pixel: at a fraction of the size.
//
// `mode` 0  the desk as a whole, in three texels: its mean and how much of a light it
//           has; the color of that light; where it is, in parts of the box
//        1  the ground once only its light is left (1/8)
//        2  the light that falls through the glass and trails off behind it (1/4)

uniform int       mode;
uniform sampler2D deepTex;
uniform sampler2D colorTex;
uniform sampler2D castTex;
uniform sampler2D deskTex;    // the result of mode 0

uniform vec2  sizePx;
uniform vec2  texUVOffset;
uniform vec2  texUVScale;
uniform vec4  validUV;
uniform vec2  workOffset;
uniform vec2  workSize;
uniform float scale;
uniform float light;
uniform float white;

in vec2 v_texcoord;
layout(location = 0) out vec4 fragColor;

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

vec3 decode(vec3 c) { return white > 0.0 ? pow(max(c, 0.0) / white, vec3(1.0 / 2.2)) : c; }
vec3 glow(vec2 at)  { return texture(deepTex, clamp(at / sizePx * texUVScale + texUVOffset, validUV.xy, validUV.zw)).rgb; }
vec2 workUV(vec2 at) { return (at - workOffset) / workSize; }
vec3 deskHue(vec3 c) { return c / max(max(c.r, max(c.g, c.b)), 0.08); }

void main() {
    vec2 px = v_texcoord * sizePx;
    if (mode == 0) {
        vec3  desk = vec3(0.0), flame = vec3(0.0);
        vec2  source = vec2(0.0);
        float most = 0.0;
        for (int i = 0; i < 12; i++) {
            vec2  at = (vec2(float(i % 4), float(i / 4)) * 2.0 + 1.0) / vec2(8.0, 6.0);
            vec3  c  = min(decode(glow(at * sizePx)), 1.0);
            float w  = pow(dot(c, LUMA), 3.0) + 1e-5;
            desk  += c / 12.0;
            flame += c * w; source += at * w; most += w;
        }
        flame /= most; source /= most;
        int texel = int(gl_FragCoord.x);
        fragColor = texel == 0 ? vec4(desk, smoothstep(0.03, 0.22, dot(flame, LUMA) - dot(desk, LUMA))) : texel == 1 ? vec4(flame, 1.0) : vec4(source, 0.0, 1.0);
    } else if (mode == 1) {
        vec3 wide = vec3(0.0);
        // (dark: so wide that nothing in the desk keeps an edge)
        float reach = mix(400.0, 240.0, light) * scale;
        for (int i = 0; i < 28; i++) {
            float turn = float(i) * 2.39996, far = sqrt((float(i) + 0.5) / 28.0) * reach;
            wide += glow(px + vec2(cos(turn), sin(turn)) * far) / 28.0;
        }
        fragColor = vec4(min(decode(wide), 1.0), 1.0);
    } else {
        vec3  flame  = texelFetch(deskTex, ivec2(1, 0), 0).rgb;
        vec2  source = texelFetch(deskTex, ivec2(2, 0), 0).xy * sizePx;
        vec2  way    = (source - px) / max(length(source - px), 60.0 * scale);
        vec3  shaft  = vec3(0.0);
        for (int i = 1; i <= 14; i++) {
            float far = float(i) / 14.0;
            vec2  at  = px + way * far * far * 300.0 * scale;
            vec4  in2 = mix(texture(colorTex, workUV(at)), texture(castTex, workUV(at)), far);
            if (in2.a <= 0.0) continue;
            vec3  dye = in2.rgb / max(in2.a, 1e-3);
            float own = max(dye.r, max(dye.g, dye.b)) - min(dye.r, min(dye.g, dye.b));
            shaft += in2.a * mix(deskHue(mix(flame, decode(glow(at)), 0.5)), dye, smoothstep(0.05, 0.3, own)) * (1.0 - far) * (1.0 - far);
        }
        shaft *= 0.042;
        // close behind the glass it gathers to a bright seam
        vec2 near = px + way * 13.0 * scale;
        shaft += texture(colorTex, workUV(near)).a * deskHue(mix(flame, decode(glow(near)), 0.6)) * 0.06;
        fragColor = vec4(shaft, 1.0);
    }
}
