#version 300 es
precision highp float;

// Glass without a pane: whatever the shell draws is a piece of glass itself.
// Every letter, digit and sign is a solid body with a surface (field.frag). It
// refracts the backdrop by Snell's law, splits it into its colors, mirrors the
// surroundings by Fresnel, takes the light of one lamp and of the pointer, and
// throws a shadow with its own color in it.
//
// There is no panel, plate or fog behind any of it. Instead
//  - the whole desk steps back when there is something to read: `focus`, one
//    number for the layer, goes out of focus everywhere alike. The shell gives
//    it as the alpha of a magenta mark in the first pixels of the layer
//    (liquid/Focus.qml), which is never shown itself.
//  - the glass answers to what is behind it: bright glass on a dark place, dark
//    glass on a bright one, whatever the scheme.

uniform sampler2D sharpTex;   // the backdrop, half size
uniform sampler2D softTex;    // blurred
uniform sampler2D deepTex;    // blurred until only the light is left
uniform sampler2D drawnTex;   // what the shell drew
uniform sampler2D heightTex;  // r: height squared, px
uniform sampler2D bulkTex;    // r: the same, coarse: how much glass is around
uniform sampler2D colorTex;   // color and amount of the glass, blurred a little
uniform sampler2D castTex;    // and blurred further: shadow and light on the ground
uniform sampler2D hazeTex;

uniform vec2 sizePx;          // the drawn box
uniform vec2 texUVOffset;     // box UV -> sample UV
uniform vec2 texUVScale;
uniform vec4 validUV;
uniform vec2 drawnUVOffset;   // box UV -> drawing
uniform vec2 drawnUVScale;
uniform vec2 workOffset;      // box px -> work textures
uniform vec2 workSize;
uniform vec2 heightTexel;

uniform float scale;
uniform float fade;
uniform float light;          // light scheme (1): dark glass on a bright ground
uniform float white;          // linear framebuffers (HDR): the value of SDR white. 0: gamma encoded
uniform float dispersion;
uniform float bend;
uniform vec2  mark;           // size of the mark, box UV
uniform vec2  lamp;           // unit vector towards the light
uniform vec2  pointer;        // box px
uniform float pointerLight;
uniform vec4  waves[4];       // xy center in box px, z age in s, w strength

in vec2 v_texcoord;
layout(location = 0) out vec4 fragColor;
layout(location = 1) out vec4 fragCopy;

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

vec3  decode(vec3 c) { return white > 0.0 ? pow(max(c, 0.0) / white, vec3(1.0 / 2.2)) : c; }
vec3  encode(vec3 c) { return white > 0.0 ? pow(max(c, 0.0), vec3(2.2)) * white : c; }
float veil(float a)  { return white > 0.0 ? 1.0 - pow(1.0 - a, 2.2) : a; }

vec2 sampleUV(vec2 px) { return clamp((v_texcoord + px / sizePx) * texUVScale + texUVOffset, validUV.xy, validUV.zw); }
vec2 workUV(vec2 px)   { return (v_texcoord * sizePx + px - workOffset) / workSize; }

float hash(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

// The backdrop at any sharpness: 0 as it is, 0.5 blurred, 1 only its light
vec3 backdrop(vec2 px, float blur) {
    vec2 uv = sampleUV(px);
    vec3 c = blur < 0.5 ? mix(texture(sharpTex, uv).rgb, texture(softTex, uv).rgb, blur * 2.0)
                        : mix(texture(softTex, uv).rgb, texture(deepTex, uv).rgb, blur * 2.0 - 1.0);
    return min(decode(c), 1.0);
}

// Only its light, still encoded: to be added up, and decoded once
vec3 glow(vec2 px) { return texture(deepTex, sampleUV(px)).rgb; }

float height(vec2 px) { return texture(heightTex, workUV(px)).r; }

// What the glass sees above it: a wide soft window near the lamp, a thin one
// across from it, a bright sky and a dark ground
float studio(vec3 r) {
    vec3  key  = normalize(vec3(lamp * 0.85, 0.62));
    vec3  back = normalize(vec3(-lamp * 1.0, 0.30));
    float soft = smoothstep(0.80, 0.97, dot(r, key));
    float thin = smoothstep(0.90, 0.985, dot(r, back));
    float sky  = 0.5 + 0.5 * dot(r.xy, normalize(vec2(lamp.x * 0.35, lamp.y)));
    return 1.55 * soft + 0.75 * thin + 0.32 * sky * sky;
}

void main() {
    vec2 px = v_texcoord * sizePx;
    vec4 drawn = texture(drawnTex, v_texcoord * drawnUVScale + drawnUVOffset);
    vec4  told  = texture(drawnTex, mark * 0.4 * drawnUVScale + drawnUVOffset);
    float focus = told.g <= told.a * 0.02 && told.r > told.a * 0.5 && told.b > told.a * 0.5 ? clamp(told.a / fade, 0.0, 1.0) : 0.0;
    if (focus > 0.0 && all(lessThan(v_texcoord, mark))) drawn = vec4(0.0);
    float a = drawn.a / fade;
    float ink   = smoothstep(0.78, 0.96, a);
    float cover = clamp((a - 0.06) / 0.44, 0.0, 1.0);

    // ---- waves run through everything ----
    vec2 sway = vec2(0.0);
    for (int i = 0; i < 4; i++) {
        if (waves[i].w <= 0.0) continue;
        vec2  to = px - waves[i].xy;
        float r  = length(to), age = waves[i].z;
        float q  = (r - 760.0 * scale * age) / (46.0 * scale);
        sway += to / max(r, 1.0) * sin(q * 2.2) * exp(-q * q) * exp(-3.6 * age) * waves[i].w;
    }

    // ---- the ground: out of focus, a shadow, and the light that fell through ----
    vec4  fog  = texture(hazeTex, workUV(vec2(0.0)));
    float haze = focus * fade;
    // How bright the whole desk is, and so which glass stands out from it
    float scene = 0.0, day0 = light;
    vec3  desk = vec3(0.0);
    if (haze > 0.0) {
        for (int i = 0; i < 9; i++) desk += glow(sizePx * (vec2(float(i % 3), float(i / 3)) * 2.0 + 1.0) / 6.0 - px) / 9.0;
        desk  = min(decode(desk), 1.0);
        scene = dot(desk, LUMA);
        day0 = light > 0.5 ? smoothstep(0.36, 0.40, scene) : smoothstep(0.72, 0.76, scene);
    }
    vec3  ground = vec3(0.0);
    float groundA = 0.0;
    if (haze > 0.003 || dot(sway, sway) > 1e-4) {
        ground = backdrop(sway * 9.0 * scale, 0.66 * haze);
        // Its own colors, only calmer: what is much brighter or darker than the
        // whole picture comes closer to it, and leaves room for the glass
        float l = dot(ground, LUMA);
        // a white cloud takes on the sky around it: dimmed as it is it would turn brown
        float peak  = max(ground.r, max(ground.g, ground.b));
        float plain = (1.0 - smoothstep(0.0, 0.5, (peak - min(ground.r, min(ground.g, ground.b))) / max(peak, 1e-3))) * smoothstep(0.35, 0.75, l);
        if (plain * haze > 0.01) {
            vec3 air = vec3(0.0);
            for (int i = 0; i < 4; i++) air += glow(vec2(i < 2 ? -1.0 : 1.0, (i & 1) == 0 ? -0.7 : 0.7) * 150.0 * scale) * 0.25;
            air = decode(air);
            ground = mix(ground, l * mix(air / max(dot(air, LUMA), 0.05), desk / max(dot(desk, LUMA), 0.05), 0.5), 0.60 * plain * haze);
        }
        float to = mix(l, scene, mix(0.40, 0.54, smoothstep(0.0, 0.35, l - scene)) * haze) * mix(1.0, day0 > 0.5 ? 1.12 : mix(0.90, 0.70, smoothstep(0.12, 0.45, scene)), haze) + (day0 > 0.5 ? 0.10 * haze : 0.0);
        ground = min(ground * to / max(l, 0.02), mix(vec3(to), vec3(1.0), 0.75));
        ground  = clamp(ground, 0.0, 1.0);
        groundA = min(smoothstep(0.0, 0.30, haze) + smoothstep(0.0, 0.4, length(sway) * 0.8), 1.0);
    }
    vec2  fall  = -lamp * vec2(3.0, 7.0) * scale;
    vec4  thrown  = texture(castTex, workUV(-fall));
    vec4  close  = texture(colorTex, workUV(-fall * 0.35));
    // ---- bright or dark glass ----
    // What lies behind decides, over the width of a word or so. The scheme only
    // has the better cards in between.
    float day = light;
    if (cover > 0.0 || thrown.a > 0.004) {
        vec3 wide = vec3(0.0);
        for (int i = -2; i <= 2; i++) wide += glow(vec2(float(i) * 70.0, 0.0) * scale) * 0.2;
        float near = min(dot(decode(wide), LUMA), 1.0);
        // (white reads better on a strong color than black does)
        day = light > 0.5 ? smoothstep(0.47, 0.50, near) : smoothstep(0.55, 0.58, near);
        day = mix(day, day0, smoothstep(0.2, 0.8, haze));
    }
    float shade = clamp(0.34 * thrown.a + 0.30 * close.a, 0.0, 0.6) * mix(1.0, 0.2, day);
    // colored glass colors its shadow
    vec3  tone  = thrown.rgb / max(thrown.a, 1e-3);
    float vivid = max(tone.r, max(tone.g, tone.b)) - min(tone.r, min(tone.g, tone.b));
    vec3  spill = tone * vivid * thrown.a * 0.55;

    vec3  col = ground;
    float alpha = groundA;
    // black over it, then the light on top
    col = mix(col * alpha, vec3(0.0), shade);
    alpha = alpha + shade * (1.0 - alpha);
    col += spill * (1.0 - col);
    // colored haze: light in the fog
    float lit = max(fog.r, max(fog.g, fog.b));
    vec3  fogLight = (fog.rgb - 0.75 * min(fog.r, min(fog.g, fog.b))) * fade;
    col += fogLight * 0.42 * (1.0 - col);
    // the pointer carries a light of its own over the resting desk
    if (haze > 0.0 && pointerLight > 0.0) {
        vec2 to = (px - pointer) / (150.0 * scale);
        col += (1.0 - col) * mix(vec3(1.0), desk, 0.35) * exp(-dot(to, to) * 2.0) * 0.13 * pointerLight * haze;
    }

    float turned = abs(day - light);

    // ---- the glass ----
    // How solid it is meant to be, whatever part of this pixel it covers: ice has
    // less alpha than glass, and so does the edge of anything
    float body0 = cover;
    float most  = a;
    if (cover > 0.0) {
        vec2 step1 = 1.5 / sizePx * drawnUVScale, at = v_texcoord * drawnUVScale + drawnUVOffset;
        for (int i = 0; i < 4; i++) {
            vec2 way = vec2(i < 2 ? -1.0 : 1.0, (i & 1) == 0 ? -1.0 : 1.0);
            most = max(most, texture(drawnTex, at + way * step1).a / fade);
        }
        body0 = clamp((most - 0.06) / 0.44, 0.0, 1.0);
    }
    float g = clamp(cover / max(body0, 1e-3), 0.0, 1.0) * smoothstep(0.0, 0.36, body0) * (1.0 - ink);
    if (g > 0.002) {
        float e = 1.0;
        vec2  slope = vec2(height(vec2(e, 0.0)) - height(vec2(-e, 0.0)), height(vec2(0.0, e)) - height(vec2(0.0, -e))) / (2.0 * e);
        float h2 = max(height(vec2(0.0)), 0.02);
        float z  = sqrt(h2);
        vec3  n  = normalize(vec3(-slope, 2.0 * z));
        n = normalize(vec3(n.xy + sway * 0.8, n.z));
        // how massive the glass is here: type is slender, numerals are not
        float bulk = sqrt(max(texture(bulkTex, workUV(vec2(0.0))).r, 0.0)) / scale;
        float mass = smoothstep(2.9, 7.5, bulk);

        vec4  body = texture(colorTex, workUV(vec2(0.0)));
        vec3  own  = clamp(decode(drawn.rgb / max(drawn.a, 1e-4)), 0.0, 1.0);
        vec3  tint = own;
        float hue  = max(tint.r, max(tint.g, tint.b)) - min(tint.r, min(tint.g, tint.b));
        // on the other side: black for white, and a color in another depth
        // (objects have their own colors: from 0.56 on it stays what it is)
        turned *= 1.0 - smoothstep(0.52, 0.55, most);
        vec3  deeper = light > 0.5 ? mix(tint / max(max(tint.r, max(tint.g, tint.b)), 0.1), vec3(1.0), 0.25) : tint * tint * 0.50;
        tint = mix(tint, mix(vec3(1.0) - tint, deeper, smoothstep(0.04, 0.30, hue)), turned);

        // Refraction: the ray enters through the surface and falls through the
        // glass onto the backdrop a little below. Seven colors, seven ways.
        vec3  sum = vec3(0.0), weight = vec3(0.0);
        float gap  = (6.0 + 30.0 * mass) * scale + z;
        float blur = mix(0.42, 0.05, mass);
        for (int i = 0; i < 7; i++) {
            float w = float(i) / 6.0;
            vec3  k = max(vec3(1.0 - 1.6 * w, 1.0 - 2.0 * abs(w - 0.5), 1.6 * w - 0.6), 0.0);
            vec3  t = refract(vec3(0.0, 0.0, -1.0), n, 1.0 / (1.42 + 0.16 * dispersion * w));
            vec2  go = t.xy / max(-t.z, 0.25) * gap * bend * (1.0 + 0.5 * dispersion * (w - 0.5));
            sum += backdrop(go + sway * 12.0 * scale, blur) * k; weight += k;
        }
        vec3 seen = sum / weight;

        // Clear glass is nearly nothing, a little brighter than the ground
        // around it. Colored glass filters.
        float rich = dot(seen, LUMA);
        vec3  clear = mix(mix(vec3(rich), seen, 1.12) * 1.06 + 0.13, seen * 0.80, day);
        vec3  dyed  = pow(tint, vec3(1.45)) * (0.52 + 0.80 * rich) + tint * 0.14;
        // Neutral, but not in the color of the ink: smoked glass on a dark desk,
        // milk glass on a bright one (a black logo, a white sheet)
        float value = dot(tint, LUMA);
        float other = mix(1.0 - smoothstep(0.12, 0.62, value), smoothstep(0.35, 0.85, value), day);
        clear = mix(clear, mix(seen * 0.16 + tint * 0.5, mix(seen, vec3(1.0), 0.72), day), other);
        vec3  inner = mix(clear, dyed, smoothstep(0.04, 0.30, hue));
        // slender type carries more of its own color, or it would not read
        float solid = mix(0.90, mix(0.22 + 0.12 * smoothstep(0.04, 0.30, hue), 0.42, day), mass);
        vec3  c = mix(inner, tint, solid);

        // The flanks: the way through the glass is long there, and at the very
        // edge it only shows the dark
        float flank = 1.0 - n.z;
        c *= 1.0 - (0.06 + 0.26 * mass) * smoothstep(0.18, 0.75, flank);
        c *= 1.0 - (0.10 + 0.38 * mass) * smoothstep(0.70, 0.98, flank);

        // ---- ice ----
        // What is off or waiting is frozen: it scatters what is behind it, and
        // hoarfrost has settled where the body is thin, along its edges
        float ice = 1.0 - smoothstep(0.62, 0.94, body0);
        if (ice > 0.0) {
            vec3  milky = backdrop(n.xy * 20.0 * scale * mass, 0.55);
            float glow  = dot(milky, LUMA);
            milky = mix(vec3(glow), milky, 0.72);
            float rime  = smoothstep(0.10, 0.80, 1.0 - n.z);
            float grain = hash(floor(gl_FragCoord.xy)) - 0.5;
            vec3  snow  = mix(vec3(0.93, 0.965, 1.0), vec3(0.13, 0.15, 0.18), day);
            float dense = mix(0.46, 0.50, day) + 0.36 * rime + 0.05 * grain;
            vec3  pale  = mix(milky, mix(snow, tint, 0.55 * smoothstep(0.10, 0.40, hue)), dense);
            // slender ice: a paler shade of the ink
            vec3  thin  = mix(milky, tint, mix(0.74, 0.66, day));
            c = mix(c, mix(thin, pale, mass), ice);
        }
        float shine = 1.0 - 0.72 * ice;      // rough: it hardly mirrors anything

        // ---- light ----
        vec3  r = reflect(vec3(0.0, 0.0, -1.0), n);
        vec3  around = backdrop(r.xy * 46.0 * scale, 0.7);
        float lum    = dot(around, LUMA);
        float fresnel = 0.03 + 0.97 * pow(1.0 - n.z, 3.5);
        vec3  mirror = around * 0.75 + studio(r) * mix(0.7, 1.0, lum);
        c = mix(c, min(mirror, vec3(1.5)), fresnel * mix(0.30, 0.80, mass) * shine);

        // light that ran through leaves on the far side as a spectrum, and a
        // little of it on the near one
        float turn  = dot(n.xy, -lamp);
        vec3  prism = exp(-pow((vec3(flank) - vec3(0.30, 0.44, 0.62)) / vec3(0.13, 0.13, 0.16), vec3(2.0)));
        float strong = (0.75 * smoothstep(0.1, 0.8, turn) + 0.28 * smoothstep(0.1, 0.8, -turn)) * min(dispersion, 1.8);
        float band = max(prism.r, max(prism.g, prism.b));
        vec3  pure = prism / max(band, 1e-3);
        // bright glass has no room for more light: there the spectrum filters
        c = mix(c, c * pure * 1.05 + pure * 0.22, min(band * strong * mix(0.25, 0.85, mass) * shine, 1.0));

        // the lamp: a window with a clear edge, a glow around it, and its
        // twin deep in the glass
        vec3  toLamp = normalize(vec3(lamp * 0.80, 0.60));
        float s = max(dot(r, toLamp), 0.0);
        float glint = smoothstep(0.945, 0.985, s) * 0.85 + pow(s, 10.0) * 0.14;
        float twin  = smoothstep(0.955, 0.99, dot(r, normalize(vec3(-lamp * 0.92, 0.38)))) * 0.5;
        c += (1.0 - c) * min(glint * mix(0.6, 1.0, mass) + twin * mass, 1.0) * shine * mix(vec3(1.0), tint, 0.08);
        // the pointer is a small lamp that hovers over the desk
        if (pointerLight > 0.0) {
            vec3  to = vec3(pointer - px, 120.0 * scale);
            float far = length(to);
            float ps = max(dot(r, to / far), 0.0);
            c += (pow(ps, 26.0) * 0.9 + pow(ps, 5.0) * 0.14) * pointerLight * exp(-far * far / (90000.0 * scale * scale));
        }

        c += (hash(gl_FragCoord.xy) - 0.5) / 255.0;
        c  = clamp(c, 0.0, 1.0);
        float ga = g * fade;
        col = mix(col, c, ga);
        alpha = ga + alpha * (1.0 - ga);
    }

    // ---- ink on top ----
    vec4 over = drawn * ink;
    vec3 overShown = decode(drawn.rgb / max(drawn.a, 1e-4)) * drawn.a * ink;
    vec3 colOut = alpha > 0.001 ? encode(col / alpha) * alpha : vec3(0.0);
    fragColor = vec4(over.rgb + colOut * (1.0 - over.a), over.a + veil(alpha) * (1.0 - over.a));
    fragCopy  = vec4(overShown + col * (1.0 - over.a), over.a + alpha * (1.0 - over.a));
}
