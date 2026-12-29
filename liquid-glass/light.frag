#version 300 es
precision highp float;

// Two texels about a wallpaper: where its light comes from (UV, and how much it
// stands out), and its mean color.

uniform sampler2D tex;   // blurred
uniform vec4  map;       // screen UV -> its UV: offset, scale
uniform float white;     // see milk.frag

in vec2 v_texcoord;
layout(location = 0) out vec4 fragColor;

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

void main() {
    vec3  mean = vec3(0.0);
    vec2  source = vec2(0.0);
    float weight = 1e-5, high = 0.0;
    for (int y = 0; y < 18; y++)
        for (int x = 0; x < 32; x++) {
            vec2  at = (vec2(float(x), float(y)) + 0.5) / vec2(32.0, 18.0);
            vec3  c  = texture(tex, at * map.zw + map.xy).rgb;
            if (white > 0.0) c = pow(max(c, 0.0) / white, vec3(1.0 / 2.2));
            float l = dot(c, LUMA), w = pow(l, 6.0);
            mean += c; source += at * w; weight += w; high = max(high, l);
        }
    mean /= 576.0;
    // an even picture has no such place: then the light comes from above
    float strength = smoothstep(0.05, 0.30, high - dot(mean, LUMA));
    source = mix(vec2(0.35, -0.4), source / weight, strength);
    fragColor = gl_FragCoord.x < 1.0 ? vec4(source, strength, 1.0) : vec4(mean, 1.0);
}
