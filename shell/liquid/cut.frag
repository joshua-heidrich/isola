#version 440
// Glass where the compositor's plugin does not reach, the lock and the login
// screen: whatever lies in `source` is cut from glass, over `behind`. The same
// material as liquid-glass/matter.frag: the glass is a lens, nothing is painted
// on it, and what light lies on its edges comes from the brightest place of the
// picture. Only the body is found another way, in one pass: rings around a pixel
// say how far the edge is, the blurred drawing which way the surface leans.
layout(location = 0) in vec2 qt_TexCoord0;
layout(location = 0) out vec4 fragColor;
layout(std140, binding = 0) uniform buf {
    mat4  qt_Matrix;
    float qt_Opacity;
    vec4  tone;        // a pure color, or white for clear glass
    vec2  size;        // px
    vec4  place;       // this item in `behind`, as x y w h of 0..1
    float body;        // px, half a stroke
    float light;       // 1: the light scheme (its tones are dark)
};
layout(binding = 1) uniform sampler2D source;
layout(binding = 2) uniform sampler2D behind;  // with mipmaps

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

float ink(vec2 px, float lod) { return textureLod(source, qt_TexCoord0 + px / size, lod).a; }
vec3 desk(vec2 px, float lod) { return textureLod(behind, clamp(place.xy + (qt_TexCoord0 + px / size) * place.zw, vec2(0.004), vec2(0.996)), lod).rgb; }

// The picture out of focus by `r` px
vec3 soft(vec2 px, float r) {
    vec3  sum = vec3(0.0);
    float lod = max(log2(r * 0.30), 0.0);
    for (int i = 0; i < 12; i++) {
        float turn = float(i) * 2.39996, far = sqrt((float(i) + 0.5) / 12.0) * r;
        sum += desk(px + vec2(cos(turn), sin(turn)) * far, lod);
    }
    return sum / 12.0;
}

vec3 hueOf(vec3 c) { return c / max(max(c.r, max(c.g, c.b)), 0.08); }

float hash(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

void main() {
    vec2  field = size / place.zw;
    float mass  = smoothstep(6.0, 18.0, body);

    // ---- where the light comes from, and which glass stands out ----
    vec3  all = vec3(0.0), flame = vec3(0.0);
    vec2  sunAt = vec2(0.0);
    float most = 0.0;
    for (int i = 0; i < 12; i++) {
        vec2  at = (vec2(float(i % 4), float(i / 4)) * 2.0 + 1.0) / vec2(8.0, 6.0);
        vec3  c  = textureLod(behind, at, 7.0).rgb;
        float w  = pow(dot(c, LUMA), 3.0) + 1e-5;
        all += c / 12.0; flame += c * w; sunAt += at * w; most += w;
    }
    flame /= most; sunAt /= most;
    float scene  = dot(all, LUMA);
    float bright = smoothstep(0.03, 0.22, dot(flame, LUMA) - scene);
    // what lies behind the whole of it decides, never a single letter
    float near = 0.0;
    for (int i = 0; i < 5; i++) near += dot(textureLod(behind, place.xy + vec2((float(i) + 0.5) / 5.0, 0.5) * place.zw, 5.5).rgb, LUMA) / 5.0;
    float day    = smoothstep(-0.02, 0.02, near - mix(0.62, 0.68, mass));

    // ---- where it touches there is a little shade ----
    float ga   = textureLod(source, qt_TexCoord0, 0.0).a;
    // (type is slender and needs more of it, on a busy picture it would drown)
    float wide = 0.0, reach = body * mix(4.2, 1.9, mass);
    for (int i = 0; i < 28; i++) {
        float turn = float(i) * 2.39996, out1 = (float(i) + 0.5) / 28.0;
        wide += ink(vec2(cos(turn), sin(turn)) * sqrt(out1) * reach - vec2(0.0, 0.35 * body), max(log2(reach * 0.22), 0.0)) * (1.0 - out1) / 14.0;
    }
    float shade = min(wide * mix(1.9, 1.0, mass), 1.0) * mix(mix(mix(0.50, 0.30, mass), mix(0.62, 0.46, mass), smoothstep(0.45, 0.70, near)), 0.10, day) * (1.0 - ga);
    if (ga < 0.003) { fragColor = vec4(0.0, 0.0, 0.0, shade) * qt_Opacity; return; }

    // ---- the cut ----
    float bevel = mix(body, body * 0.56, mass);
    // (each ring as soft as the next one is far, or they would show as steps)
    float step1 = max(log2(bevel / 16.0 * 2.4), 0.0);
    float d = 0.0, still = 1.0;
    vec2  lean = vec2(0.0);
    for (int ring = 0; ring < 16; ring++) {
        float r = (float(ring) + 0.5) / 16.0 * bevel, open = 0.0;
        for (int i = 0; i < 24; i++) {
            float turn = (float(i) + 0.382 * float(ring)) * 0.261799;
            vec2  to = vec2(cos(turn), sin(turn));
            float a = ink(to * r, step1);
            open  = max(open, clamp(1.6 * (1.0 - a) - 0.3, 0.0, 1.0));
            lean += to * (1.0 - ink(to * r * 1.7, max(log2(bevel * 0.14), 0.0)));
        }
        still = min(still, 1.0 - open);
        d += still * bevel / 16.0;
    }
    vec2  out2 = lean / max(length(lean), 1e-3);
    float t    = clamp(d / bevel, 0.0, 1.0);
    float tilt = clamp(pow(1.0 - t, mix(1.0, 1.5, mass)) * mix(0.80, 0.96, mass), 0.0, 0.975) * smoothstep(0.0, 10.0, length(lean));
    vec3  n    = vec3(out2 * tilt, sqrt(1.0 - tilt * tilt));

    vec2  toward = (sunAt - place.xy - qt_TexCoord0 * place.zw) * field / 420.0;
    vec2  sun  = mix(vec2(-0.6402, -0.7682), toward / max(length(toward), 1.0), bright);
    sun = sun / max(length(sun), 0.35);
    vec3  ray  = mix(vec3(1.0), hueOf(mix(all, flame, bright)), 0.75);
    float face = dot(out2, sun);

    // ---- through it ----
    vec3  into = refract(vec3(0.0, 0.0, -1.0), n, 1.0 / 1.5);
    vec2  go   = into.xy / max(-into.z, 0.3) * mix(4.0, 90.0, mass);
    // (a figure is a lens as a whole: it draws the picture towards its middle)
    go *= 1.0 + 0.6 * mass;
    // As large as it is it holds a whole picture: seen smaller than it is, from
    // where the light is
    if (mass > 0.0) {
        float mid = (0.5 - qt_TexCoord0.y) * size.y;                    // from here to its middle
        float at  = (place.y + 0.5 * place.w) * field.y;
        go.y += (-0.85 * mid + (sunAt.y * field.y - at) * 0.7 * bright) * mass;
    }
    // (smaller, so what is small in it melts together instead of speckling)
    vec3  seen = soft(go, mix(60.0, 26.0, mass));
    seen = mix(mix(soft(vec2(0.0), 150.0), seen, 0.25), seen, mass);
    float rich = dot(seen, LUMA);

    float gather = smoothstep(-0.2, 1.0, -face) * smoothstep(0.0, 0.5, tilt) * (1.0 - smoothstep(0.80, 0.98, tilt));
    vec3  air   = mix(vec3(1.0), hueOf(seen), 0.45);
    // (a color that is loud already gets no louder)
    float loud  = max(seen.r, max(seen.g, seen.b)) - min(seen.r, min(seen.g, seen.b));
    vec3  clear = mix(vec3(rich), seen, mix(1.15, 0.72, smoothstep(0.25, 0.65, loud))) * (1.15 + 0.5 * gather) + mix(air, ray, 0.6 * gather) * (0.16 + 0.22 * gather);
    // it has to stand out from this picture, which is not out of focus
    float under = dot(soft(vec2(0.0), 90.0), LUMA);
    float want  = max(under + 0.30, 0.56);
    clear += max(want - dot(clear, LUMA), 0.0) * mix(air, vec3(1.0), 0.55);
    vec3  pane  = hueOf(mix(soft(vec2(0.0), 220.0), all, 0.4));
    pane = clamp(1.0 + (pane - 1.0) * 1.9, 0.0, 1.0);
    // (it never swallows all of it: colored glass, not coal)
    vec3  smoke = mix(vec3(rich), seen, 1.25) * exp(-(1.0 - pane) * 0.9) * (0.66 + 0.30 * gather);
    float goal = clamp(under * 0.52, 0.17, 0.40), is = max(dot(smoke, LUMA), 0.02);
    smoke = mix(smoke * goal / is, smoke, 0.35 * smoothstep(0.0, 0.1, goal - is + 0.1)) + pane * max(goal - is, 0.0) * 0.4;
    vec3  c = mix(clear, smoke, day);

    vec3  tint = tone.rgb;
    float dyed = smoothstep(0.04, 0.30, max(tint.r, max(tint.g, tint.b)) - min(tint.r, min(tint.g, tint.b)));
    c = mix(c, tint * (0.50 + 0.55 * rich) + 0.12 * tint, dyed);
    // slender type carries its own color, or it would not read
    vec3  own = mix(mix(vec3(1.0), air, 0.20), pane * 0.17, day);
    c = mix(c, mix(own, tint, dyed), mix(0.66 + 0.24 * face * tilt, mix(0.12, 0.06, day), mass));

    // ---- the edge ----
    vec3  r = reflect(vec3(0.0, 0.0, -1.0), n);
    vec3  around  = desk(r.xy * 620.0, 6.0);
    float fresnel = 0.03 + 0.97 * pow(1.0 - n.z, 3.0);
    c *= 1.0 - 0.16 * mass * smoothstep(0.55, 0.97, tilt) * (1.0 - 0.8 * max(face, 0.0));
    // over something bright it needs a contour: at the edge glass is thick and dark
    c *= 1.0 - 0.42 * smoothstep(0.50, 0.75, under) * (1.0 - day) * mass * exp(-d / 7.0);
    c = mix(c, around * 1.25 + 0.06, fresnel * 0.55 * mass);
    float core = 1.0 - smoothstep(0.8, 2.6, d), fall = exp(-d / 9.0);
    c = mix(c, ray, clamp(pow(max(face, 0.0), 3.2) * (0.85 * core + 0.42 * fall) * mix(1.0, 0.7, day), 0.0, 1.0) * mix(0.4, 1.0, mass));
    c += (1.0 - c) * ray * pow(max(-face, 0.0), 4.0) * fall * 0.26 * mass;

    // no part of it burns out
    c = c / max(1.0, max(c.r, max(c.g, c.b)) / 0.97);
    c += (hash(gl_FragCoord.xy) - 0.5) / 255.0;
    fragColor = (vec4(clamp(c, 0.0, 1.0), 1.0) * ga + vec4(0.0, 0.0, 0.0, shade)) * qt_Opacity;
}
