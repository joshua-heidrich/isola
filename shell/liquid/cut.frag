#version 440
// Glass where the compositor's plugin does not reach, the lock and the login
// screen: whatever lies in `source` is cut from glass, over `behind`. The same
// optics as liquid-glass/matter.frag, on a body found in one pass: the drawing
// blurred by about the width of a stroke is how deep inside a pixel lies, and
// which way the surface leans.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4  qt_Matrix;
    float qt_Opacity;
    vec4  tone;        // a pure color, or white for clear glass
    vec2  size;        // px
    vec4  place;       // this item in `behind`, as x y w h of 0..1
    float body;        // px, half a stroke
    float light;       // 1: dark glass on a bright desk
};
layout(binding = 1) uniform sampler2D source;
layout(binding = 2) uniform sampler2D behind;

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);
const vec2 LAMP = vec2(-0.6402, -0.7682);

float ink(vec2 px) { return textureLod(source, qt_TexCoord0 + px / size, max(log2(body * 0.4), 0.0)).a; }
vec3 desk(vec2 px) { return texture(behind, place.xy + clamp(qt_TexCoord0 + px / size, vec2(-0.2), vec2(1.2)) * place.zw).rgb; }

float studio(vec3 r) {
    float soft = smoothstep(0.80, 0.97, dot(r, normalize(vec3(LAMP * 0.85, 0.62))));
    float thin = smoothstep(0.90, 0.985, dot(r, normalize(vec3(-LAMP, 0.30))));
    float sky  = 0.5 + 0.5 * dot(r.xy, normalize(vec2(LAMP.x * 0.35, LAMP.y)));
    return 1.55 * soft + 0.75 * thin + 0.32 * sky * sky;
}

void main() {
    // ---- the body ----
    vec4  drawn = textureLod(source, qt_TexCoord0, 0.0);
    float deep = 0.0, sum = 0.0, shade = 0.0;
    vec2  lean = vec2(0.0);
    for (int ring = 1; ring <= 6; ring++) {
        float r = float(ring) * body * 0.31, w = exp(-float(ring * ring) * 0.058) * float(ring);
        for (int i = 0; i < 20; i++) {
            float t = (float(i) + 0.381966 * float(ring)) * 0.3141593;
            vec2  to = vec2(cos(t), sin(t));
            float a = ink(to * r);
            deep += a * w; lean += to * a * w; sum += w;
            shade += ink(to * r * 1.9 + LAMP * body * vec2(0.5, 1.1)) * w;
        }
    }
    deep /= sum; lean /= sum; shade /= sum;
    float ga = drawn.a;
    float far = 0.30 * shade * (1.0 - ga) * mix(1.0, 0.4, light);
    if (ga < 0.003) { fragColor = vec4(0.0, 0.0, 0.0, far) * qt_Opacity; return; }

    // a round edge: steep where the outline is near, flat on top
    // (corners lie closer to the outside than any edge: they level off softly)
    float t  = max(0.92 - deep, 0.0) / 0.46;
    float up = t / pow(1.0 + t * t * t * t, 0.25);
    vec2  dir = lean / max(length(lean), 1e-4);
    float tilt = up * smoothstep(0.0, 0.12, length(lean));
    vec3  n = normalize(vec3(-dir * tilt * 0.94, sqrt(max(1.0 - tilt * tilt, 0.05))));

    // ---- through it: seven colors, seven ways ----
    vec3  seen = vec3(0.0), weight = vec3(0.0);
    for (int i = 0; i < 7; i++) {
        float w = float(i) / 6.0;
        vec3  k = max(vec3(1.0 - 1.6 * w, 1.0 - 2.0 * abs(w - 0.5), 1.6 * w - 0.6), 0.0);
        vec3  ray = refract(vec3(0.0, 0.0, -1.0), n, 1.0 / (1.42 + 0.24 * w));
        seen += desk(ray.xy / max(-ray.z, 0.25) * body * 3.6 * (1.0 + 0.75 * (w - 0.5))) * k;
        weight += k;
    }
    seen /= weight;
    float rich = dot(seen, LUMA);
    vec3  tint = tone.rgb;
    float hue  = max(tint.r, max(tint.g, tint.b)) - min(tint.r, min(tint.g, tint.b));
    vec3  clear = light > 0.5 ? seen * 0.80 : mix(vec3(rich), seen, 1.12) * 1.06 + 0.13;
    vec3  dyed  = pow(tint, vec3(1.45)) * (0.52 + 0.80 * rich) + tint * 0.14;
    vec3  c = mix(mix(clear, dyed, smoothstep(0.04, 0.30, hue)), tint, mix(0.80, light > 0.5 ? 0.42 : 0.26, smoothstep(2.0, 6.0, body)));

    float flank = 1.0 - n.z;
    c *= 1.0 - 0.30 * smoothstep(0.18, 0.75, flank);
    c *= 1.0 - 0.40 * smoothstep(0.70, 0.98, flank);

    // ---- light ----
    vec3  r = reflect(vec3(0.0, 0.0, -1.0), n);
    vec3  around = desk(r.xy * 46.0);
    float fresnel = 0.03 + 0.97 * pow(1.0 - n.z, 3.5);
    c = mix(c, min(around * 0.75 + studio(r) * mix(0.7, 1.0, dot(around, LUMA)), vec3(1.5)), fresnel * 0.80);
    float turn  = dot(n.xy, -LAMP);
    vec3  prism = exp(-pow((vec3(flank) - vec3(0.26, 0.40, 0.58)) / vec3(0.13, 0.13, 0.16), vec3(2.0)));
    float band  = max(prism.r, max(prism.g, prism.b));
    vec3  pure  = prism / max(band, 1e-3);
    c = mix(c, c * pure * 1.05 + pure * 0.22, min(band * (1.1 * smoothstep(0.1, 0.8, turn) + 0.4 * smoothstep(0.1, 0.8, -turn)) * 0.85, 1.0));
    float s = max(dot(r, normalize(vec3(LAMP * 0.80, 0.60))), 0.0);
    c += (1.0 - c) * min(smoothstep(0.945, 0.985, s) * 0.85 + pow(s, 10.0) * 0.14
        + 0.5 * smoothstep(0.955, 0.99, dot(r, normalize(vec3(-LAMP * 0.92, 0.38)))), 1.0);

    fragColor = (vec4(clamp(c, 0.0, 1.0), 1.0) * ga + vec4(0.0, 0.0, 0.0, far)) * qt_Opacity;
}
