#version 300 es
precision highp float;

// Glass without a pane: whatever the shell draws is a piece of glass itself.
// Every letter, digit and sign is cut from it (field.frag): a polished face with
// a rounded edge all around. It bends what is behind it by Snell's law, holds
// the light that falls through and throws a shadow with its own color in it.
//
// There is no panel, plate or fog behind any of it. Instead
//  - the desk dissolves into its light when there is something to read: `focus`,
//    one number for the layer. The shell gives it as the alpha of a magenta mark
//    in the first pixels of the layer (liquid/Focus.qml), which is never shown
//    itself. The glass is the lens: only in it the desk stays in focus.
//  - the glass answers to what is behind it: bright glass on a dark place, dark
//    glass on a bright one, whatever the scheme.

uniform sampler2D sharpTex;   // the backdrop, half size
uniform sampler2D softTex;    // blurred
uniform sampler2D deepTex;    // blurred until only the light is left
uniform sampler2D drawnTex;   // what the shell drew
uniform sampler2D heightTex;  // r: height squared, px
uniform sampler2D bulkTex;    // r / g: how stout the glass around is (field.frag, mode 5)
uniform sampler2D middleTex;  // the way to the middle of the figure, px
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

// The color of the light, at full brightness
vec3 deskHue(vec3 c) { return c / max(max(c.r, max(c.g, c.b)), 0.08); }

void main() {
    vec2 px = v_texcoord * sizePx;
    vec4 drawn = texture(drawnTex, v_texcoord * drawnUVScale + drawnUVOffset);
    vec4  told  = texture(drawnTex, mark * 0.4 * drawnUVScale + drawnUVOffset);
    float focus = told.g <= told.a * 0.02 && told.r > told.a * 0.5 && told.b > told.a * 0.5 ? clamp(told.a / fade, 0.0, 1.0) : 0.0;
    if (focus > 0.0 && all(lessThan(v_texcoord, mark))) drawn = vec4(0.0);
    float a = drawn.a / fade;
    float ink   = smoothstep(0.78, 0.96, a);
    float cover = clamp((a - 0.06) / 0.44, 0.0, 1.0);

    // ---- a press sends out light: a ring of it runs through the glass ----
    float pulse = 0.0;
    for (int i = 0; i < 4; i++) {
        if (waves[i].w <= 0.0) continue;
        float age = waves[i].z;
        float q   = (length(px - waves[i].xy) - (40.0 + 1500.0 * age) * scale) / ((60.0 + 260.0 * age) * scale);
        pulse += exp(-q * q) * exp(-4.6 * age) * waves[i].w;
    }
    pulse = min(pulse, 1.0);

    // ---- the ground: out of focus, a shadow, and the light that fell through ----
    vec4  fog  = texture(hazeTex, workUV(vec2(0.0)));
    float haze = focus * fade;
    // How bright the whole desk is, and so which glass stands out from it
    float scene = 0.0, day0 = light;
    vec3  desk = vec3(0.0), flame = vec3(0.0);
    vec2  source = vec2(0.0);
    float bright = 0.0;
    if (haze > 0.0) {
        // where in the picture the light comes from: a sun, a window, a sky
        float most = 0.0;
        for (int i = 0; i < 12; i++) {
            vec2  at = sizePx * (vec2(float(i % 4), float(i / 4)) * 2.0 + 1.0) / vec2(8.0, 6.0);
            vec3  c  = min(decode(glow(at - px)), 1.0);
            float w  = pow(dot(c, LUMA), 3.0) + 1e-5;
            desk  += c / 12.0;
            flame += c * w; source += at * w; most += w;
        }
        flame /= most; source /= most;
        scene = dot(desk, LUMA);
        // an even picture has no such place: then it is the lamp
        bright = smoothstep(0.03, 0.22, dot(flame, LUMA) - scene) * haze;
    }
    vec3  ground = vec3(0.0);
    float groundA = 0.0;
    if (haze > 0.003) {
        // First it goes out of focus, then only its light is left
        ground = backdrop(vec2(0.0), haze);
        vec3 wide = vec3(0.0);
        // (dark: so wide that nothing in the desk keeps an edge)
        float reach = mix(400.0, 240.0, light) * scale;
        for (int i = 0; i < 28; i++) {
            float turn = float(i) * 2.39996, far = sqrt((float(i) + 0.5) / 28.0) * reach;
            wide += glow(vec2(cos(turn), sin(turn)) * far) / 28.0;
        }
        ground = mix(ground, min(decode(wide), 1.0), smoothstep(0.3, 1.0, haze));
        float l = dot(ground, LUMA);
        // Its own colors, only calmer: what is much brighter or darker than the
        // whole picture comes closer to it, and leaves room for the glass. On the
        // way it takes on the hue around it: a dimmed yellow would turn olive, a
        // dimmed white gray
        vec3  air  = desk / max(scene, 0.05);
        if (light > 0.5) {
            // daylight: the desk turns into bright air of its own colors
            float to = mix(0.84, 0.95, smoothstep(0.0, 1.0, l));
            vec3  hueOf = mix(ground / max(l, 0.05), air, 0.35);
            hueOf = mix(vec3(1.0), hueOf, 0.26);
            ground = mix(ground, clamp(hueOf * to / max(dot(hueOf, LUMA), 0.05), 0.0, 1.0), haze);
        } else {
            float over = smoothstep(0.0, 0.22, l - scene) * haze;
            float to   = mix(l, scene, mix(0.42, 0.72, over) * haze);
            ground = mix(ground * to / max(l, 0.02), air * to, 0.60 * over);
            ground *= mix(1.0, mix(0.92, 0.44, smoothstep(0.10, 0.75, scene)), haze);
            // darkened orange would be brown: it turns to wine instead
            float brown = clamp((ground.r - ground.b) / max(ground.r, 0.02), 0.0, 1.0) * smoothstep(-0.05, 0.15, (ground.r - ground.g) / max(ground.r, 0.02)) * haze;
            float keep  = dot(ground, LUMA);
            ground = mix(ground, vec3(ground.r, 0.70 * ground.g, max(ground.b, 0.80 * ground.r)), min(1.5 * brown, 1.0));
            ground *= keep / max(dot(ground, LUMA), 0.004);
        }
        ground  = clamp(ground, 0.0, 1.0);
        groundA = smoothstep(0.0, 0.30, haze);
    }
    vec2  fall  = -lamp * vec2(3.0, 5.0) * scale;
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
    // Glass is no lid: only where it touches there is a little shade
    float shade = clamp(0.10 * thrown.a + 0.26 * close.a, 0.0, 0.4) * mix(1.0, 0.34, day);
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
    // the light of the desk falls through the glass and onto what is behind: away
    // from its source everything throws a soft trail of colored light
    if (haze > 0.0 && bright > 0.0) {
        vec2  way = (source - px) / max(length(source - px), 60.0 * scale);
        vec3  shaft = vec3(0.0);
        for (int i = 1; i <= 14; i++) {
            float far = float(i) / 14.0;
            vec2  at  = way * far * far * 300.0 * scale;
            vec4  in2 = mix(texture(colorTex, workUV(at)), texture(castTex, workUV(at)), far);
            vec3  dye = in2.rgb / max(in2.a, 1e-3);
            float own = max(dye.r, max(dye.g, dye.b)) - min(dye.r, min(dye.g, dye.b));
            shaft += in2.a * mix(deskHue(mix(flame, decode(glow(at)), 0.5)), dye, smoothstep(0.05, 0.3, own)) * (1.0 - far) * (1.0 - far);
        }
        shaft *= 0.042 * bright;
        // close behind the glass it gathers to a bright seam
        vec4  seam = texture(colorTex, workUV(way * 13.0 * scale));
        shaft += seam.a * deskHue(mix(flame, decode(glow(way * 13.0 * scale)), 0.6)) * 0.06 * bright;
        if (light > 0.5) col = mix(col, col * (0.70 + 0.30 * shaft / max(max(shaft.r, max(shaft.g, shaft.b)), 1e-3)), min(1.6 * max(shaft.r, max(shaft.g, shaft.b)), 0.6));
        else             col += shaft * 0.55 * (1.0 - col);
    }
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
        vec2 step1 = 2.6 / sizePx * drawnUVScale, at = v_texcoord * drawnUVScale + drawnUVOffset;
        for (int i = 0; i < 8; i++) {
            vec2 way = vec2(cos(float(i) * 0.7854), sin(float(i) * 0.7854));
            most = max(most, texture(drawnTex, at + way * step1).a / fade);
        }
        body0 = clamp((most - 0.06) / 0.44, 0.0, 1.0);
    }
    float g = clamp((a - 0.06) / max(most - 0.06, 0.02), 0.0, 1.0) * smoothstep(0.0, 0.24, body0) * (1.0 - ink);
    if (g > 0.002) {
        // ---- the cut ----
        // The height field solves lap(h) = -2, so in a stroke of half width R it
        // is R^2 - x^2: from it and its slope follow both R and the way to the
        // edge, smooth everywhere, for a hairline as for a headline
        vec2  slope = vec2(height(vec2(1.0, 0.0)) - height(vec2(-1.0, 0.0)), height(vec2(0.0, 1.0)) - height(vec2(0.0, -1.0))) * 0.25;
        float x  = length(slope);
        float R  = sqrt(max(height(vec2(0.0)), 0.05) + x * x);
        float d  = R - x;
        vec2  out2 = x > 1e-3 ? -slope / x : vec2(0.0);
        // type is slender, numerals are not. What counts is the glass around, not
        // this point: in the corner of a large body the surface is as low as in a
        // hairline, and where two strokes of a letter meet as high as in a numeral
        vec2  bulk = texture(bulkTex, workUV(vec2(0.0))).rg;
        float deep = bulk.g > 1e-4 ? 100.0 * bulk.r / bulk.g : R * R;
        float mass = smoothstep(12.6, 16.0, sqrt(deep) / scale);
        // a headline: one light over the line, none for every letter
        float head = smoothstep(6.0, 8.5, sqrt(deep) / scale) * (1.0 - mass);
        // One volume, not a plate with a rim: it curves over the better part of
        // the stroke and comes to rest in a nearly flat middle. A slender stroke
        // is a single soft dome
        float bevel = mix(R, clamp(mix(0.64, 0.46, haze) * R, 8.0 * scale, 26.0 * scale), mass);
        float t     = clamp(d / max(bevel, 1.0), 0.0, 1.0);
        float tilt  = clamp(pow(1.0 - t, mix(1.0, 1.35, mass)) * mix(0.80, 0.96, mass) + 0.06 * x / R * mass, 0.0, 0.975);
        vec3  n     = vec3(out2 * tilt, sqrt(1.0 - tilt * tilt));

        // ---- the light ----
        // It comes from the brightest place of the desk, in its color; without
        // one from the lamp. While the desk is out of focus the pointer moves it
        // a little.
        vec2  toward = (source - px) / (420.0 * scale);
        vec2  sun  = mix(lamp, toward / max(length(toward), 1.0), bright);
        sun = sun / max(length(sun), 0.35) + vec2(0.5, 0.3) * (pointer / sizePx - 0.5) * haze;
        sun = sun / max(length(sun), 0.6);
        vec3  ray  = mix(vec3(1.0), deskHue(mix(desk, flame, bright) + 0.02), haze > 0.0 ? 0.80 : 0.0);
        float face = dot(out2, sun);        // 1: this flank looks at the lamp

        vec3  own  = clamp(decode(drawn.rgb / max(drawn.a, 1e-4)), 0.0, 1.0);
        vec3  tint = own;
        // (a color on a desk of the same color: then it is the brightness that tells)
        vec3  sky0 = turned > 0.0 ? decode(glow(vec2(0.0))) : vec3(0.0);
        float hue  = max(tint.r, max(tint.g, tint.b)) - min(tint.r, min(tint.g, tint.b));
        // on the other side: black for white, and a color in another depth
        // (objects have their own colors: from 0.56 on it stays what it is)
        turned *= 1.0 - smoothstep(0.52, 0.55, most);
        vec3  deeper = light > 0.5 ? mix(tint / max(max(tint.r, max(tint.g, tint.b)), 0.1), vec3(1.0), 0.25 + 0.40 * smoothstep(0.1, 0.4, dot(normalize(tint + 0.01), normalize(sky0 + 0.01)) - 0.55)) : tint * tint * 0.50;
        tint = mix(tint, mix(vec3(1.0) - tint, deeper, smoothstep(0.04, 0.30, hue)), turned);
        float dyed = smoothstep(0.04, 0.30, hue);
        if (day > 0.0 && haze > 0.0) tint = mix(tint, mix(vec3(1.0), deskHue(desk), 0.75) * 0.17, day * haze * (1.0 - dyed) * (1.0 - smoothstep(0.2, 0.5, dot(tint, LUMA))));
        // How present it is: all of it, or thin and clear (secondary, off, or
        // on its way in and out - then the light in it comes first)
        float full = smoothstep(0.58, 0.98, body0);
        // On its way in or out it is no lid that fades but glass that clears: the
        // color leaves it, what stays to the last is the light on its edges
        float clear = 1.0 - smoothstep(0.06, 0.60, body0);
        float shine = max(full, 0.85 * clear) * smoothstep(0.0, 0.16, body0);

        // ---- what is seen through it ----
        // The glass is the lens: in it the desk stays in focus. At the edges the
        // light comes from further inside, and red a little less far than blue
        float gap  = (4.0 + 58.0 * mass) * scale;
        float blur = mix(mix(0.90, 0.42, smoothstep(2.0, 8.0, R / scale)), mix(0.25, 0.36, haze), mass);
        vec3  into = refract(vec3(0.0, 0.0, -1.0), n, 1.0 / 1.5);
        vec2  go   = into.xy / max(-into.z, 0.3) * gap * bend;
        // A large figure is a lens as a whole as well: it draws what is behind it
        // towards its middle, so the picture breaks from one to the next
        if (mass > 0.0 && haze < 1.0) {
            float e = 46.0 * scale;
            vec2  mid = vec2(texture(castTex, workUV(vec2(e, 0.0))).a - texture(castTex, workUV(vec2(-e, 0.0))).a,
                             texture(castTex, workUV(vec2(0.0, e))).a - texture(castTex, workUV(vec2(0.0, -e))).a);
            go += mid * 46.0 * scale * mass * bend * (1.0 - haze);
        }
        // In a scene whatever is as large as a word holds a whole picture: seen much
        // smaller than it is, and from where the light is, not the bit of sky behind
        // it. It is one picture for the whole figure, only its edges bend it
        float shown = max(mass, head) * haze;
        vec2  turn  = go;
        if (shown > 0.0) {
            float mid = texture(middleTex, workUV(vec2(0.0))).g;
            float to  = px.y + mid - mid * mix(3.4, 2.1, mass);
            to += (source.y - (px.y + mid)) * 0.86 * bright;
            float low = 0.03 * sizePx.y, high = 0.97 * sizePx.y;
            to = low + abs(to - low); to = high - abs(high - to);
            go.y += (to - px.y) * shown;
        }
        vec3  seen;
        vec2  split = turn * min(0.10, 1.3 * scale / max(length(turn), 1.0)) * dispersion * mass;
        if (length(split) > 0.3)
            seen = vec3(backdrop(go - split, blur).r, backdrop(go, blur).g, backdrop(go + split, blur).b);
        else
            seen = backdrop(go, blur);
        // Type is lit as a whole: a letter must not look chosen because something
        // bright happens to be behind it. A headline holds the picture from top to
        // bottom, but the same for the whole line
        if (mass < 1.0) {
            vec3 around2 = vec3(0.0);
            for (int i = 0; i < 9; i++) around2 += glow((vec2(float(i % 3), float(i / 3)) - 1.0) * vec2(190.0, 110.0) * scale) / 9.0;
            around2 = min(decode(around2), 1.0);
            float share = 0.22;
            vec3  line  = seen;
            if (haze > 0.0) {
                float lum = dot(around2, LUMA);
                around2 = mix(around2, desk, 0.93 * haze);
                around2 *= mix(lum, scene, 0.93 * haze) / max(dot(around2, LUMA), 0.02);
                if (head > 0.0) {
                    line = vec3(0.0);
                    for (int i = 0; i < 11; i++) line += backdrop(vec2(source.x - px.x + (float(i) - 5.0) * 0.09 * sizePx.x, go.y), 0.7) / 11.0;
                }
                share = mix(0.22 * (1.0 - haze), 0.85, head * haze);
            }
            seen = mix(mix(around2, line, share), seen, mass);
        }
        // what is off shows no picture, it is the same calm glass everywhere
        seen = mix(seen, desk * dot(seen, LUMA) / max(scene, 0.02), 0.85 * (1.0 - full) * mass * haze * (1.0 - smoothstep(13.0, 24.0, sqrt(deep) / scale)));
        float rich = dot(seen, LUMA);

        // ---- the body ----
        // Light enters where the lamp is and gathers across from it
        float gather = smoothstep(-0.2, 1.0, -face) * smoothstep(0.0, 0.5, tilt) * (1.0 - smoothstep(0.80, 0.98, tilt));
        // (what is dark in the picture glows in the color of the light, not in gray)
        vec3  air    = mix(mix(vec3(1.0), deskHue(desk * vec3(1.0, 0.86, 1.0)), 0.80), mix(vec3(1.0), deskHue(seen), 0.45), haze > 0.0 ? smoothstep(0.02, 0.34, rich) : 1.0);
        // (nor do dark places keep a color of their own: a hill at dusk would be olive)
        vec3  lucid = mix(vec3(rich), seen, mix(1.18, mix(0.35, 1.18, smoothstep(0.08, 0.32, rich)), haze)) * (1.22 + 0.75 * gather) + mix(air, ray, 0.6 * gather) * (0.19 + 0.26 * gather);
        // By day it holds the picture itself, darkened the way colored glass does:
        // it swallows light, so what is white in it stays the brightest and takes
        // the color of the sky
        vec3  sky    = decode(glow(vec2(0.0)));
        if (haze > 0.0) sky = mix(sky, desk, 0.25);
        sky = sky / max(dot(sky, LUMA), 0.05) - 1.0;
        sky = max(1.0 + sky * min(1.15 / max(max(sky.r, max(sky.g, sky.b)) - min(sky.r, min(sky.g, sky.b)), 0.02), 9.0), 0.0);
        vec3  pane   = sky / max(sky.r, max(sky.g, sky.b));
        vec3  calm   = mix(vec3(0.62) * mix(vec3(1.0), pane, 0.5), seen, 0.66);
        vec3  smoke  = calm * exp(-(1.0 - pane) * 0.95 - 0.04) * (0.92 + 0.42 * gather);
        vec3  c = mix(lucid, smoke, day);
        // Color filters what falls through, and glows in the depth
        vec3  filtered = pow(tint, vec3(1.35)) * mix(vec3(0.50 + 0.95 * rich), 0.34 + 1.25 * mix(vec3(rich), seen, 0.5), mass) + tint * (0.20 - 0.08 * mass) + pow(tint, vec3(1.35)) * 0.5 * gather;
        // Neutral, but not in the color of the ink (a black logo, a white sheet)
        float value = dot(tint, LUMA);
        float other = mix(1.0 - smoothstep(0.12, 0.62, value), smoothstep(0.35, 0.85, value), day);
        c = mix(c, mix(seen * 0.16 + tint * 0.5, mix(seen, vec3(1.0), 0.72), day), other);
        // (a large body lets the picture through beside its color)
        c = mix(c, filtered, dyed * (1.0 - 0.30 * mass * (1.0 - smoothstep(0.52, 0.55, most))));
        // Slender type carries more of its own color, or it would not read. The
        // light lies over the line as a whole, no letter has one of its own: from
        // the glass around it follows where in the line this is
        vec2  far2  = sun * 26.0 * scale;
        float upper = texture(castTex, workUV(-far2)).a - texture(castTex, workUV(far2)).a;
        float dense = mix(mix(0.80, 0.56, head), 0.10 + 0.06 * dyed, mass) + 0.16 * upper * (1.0 - mass);
        dense *= mix(mix(mix(0.70, 0.94, day), 0.55, mass), 1.0, full);
        c = mix(c, tint, dense);
        // Thin glass: most of what lies behind comes straight through
        c = mix(c, mix(seen, ground, haze), (1.0 - full) * (mix(0.24, mix(0.16, 0.32, mass), day) + 0.44 * mass + 0.29 * (1.0 - haze)) * (1.0 - smoothstep(0.52, 0.55, most)));
        // On a dark picture full glass still has to glow, or on would look like off
        float floor2 = dot(ground, LUMA) + 0.30 - dot(c, LUMA);
        if (haze > 0.0 && floor2 > 0.0) c += floor2 * mix(air, vec3(1.0), 0.35) * full * mass * (1.0 - day) * (1.0 - dyed) * haze;
        // Nor may a word drown in it, whatever part of the picture it holds
        // (large and off it may stay faint, but not vanish)
        floor2 = dot(ground, LUMA) + mix(mix(0.24, 0.17, mass), 0.36, full) - dot(c, LUMA);
        if (haze > 0.0 && floor2 > 0.0) c += floor2 * mix(air, vec3(1.0), 0.35) * (1.0 - mass * full) * (1.0 - day) * (1.0 - dyed) * haze;
        // An object is colored glass all through: its picture, and a third of what
        // falls through it, softened, whatever color it has
        float object = smoothstep(0.52, 0.56, most);
        if (object > 0.0) {
            vec3  soft = backdrop(turn * 0.6, 0.62);
            float glows = dot(soft, LUMA);
            vec3  stained = own * mix(0.72 + 0.42 * gather + 0.55 * glows, 0.80 + 0.30 * gather, day) + soft * mix(vec3(0.10) + 0.20 * own, 0.16 * own, day);
            c = mix(c, mix(stained, mix(soft * 1.2 + 0.05, soft, day), 0.13), object);
        }

        if (clear > 0.0) c = mix(c, mix(mix(backdrop(turn, 0.35), mix(ground * 1.04, seen, 0.24), haze), c, 0.10), clear);

        // ---- the edge ----
        // Nothing is painted on, no line, window, spot or stripe. What the glass
        // mirrors is the desk itself, far off and without any detail, and only
        // where it turns away; and where it looks at the light, there is light
        vec3  r = reflect(vec3(0.0, 0.0, -1.0), n);
        vec3  around = min(decode(glow(r.xy * 620.0 * scale)), 1.0);
        float fresnel = 0.03 + 0.97 * pow(1.0 - n.z, 3.0);
        // the long way through at the very edge takes light
        c *= 1.0 - mix(0.06, 0.20, mass) * smoothstep(0.55, 0.97, tilt) * (1.0 - 0.8 * max(face, 0.0));
        c = mix(c, around * 1.25 + 0.06, fresnel * 0.62 * mass);
        float facing = pow(max(face, 0.0), 3.2);
        float core   = 1.0 - smoothstep(0.7 * scale, 1.9 * scale, d);
        float fall2  = exp(-d / (6.0 * scale));
        float rim = mix(smoothstep(2.6, 4.6, R / scale) * 0.5, 1.0, mass);
        c = mix(c, mix(vec3(1.0), ray, mix(0.35, 1.0, mass)), clamp(facing * (0.85 * core + 0.42 * fall2 * mass) * rim * shine * mix(1.0, 0.7, day), 0.0, 1.0));
        // a little of it comes out again across from there
        c += (1.0 - c) * ray * pow(max(-face, 0.0), 4.0) * fall2 * 0.26 * mass * shine;
        float near2 = pointerLight > 0.0 ? exp(-dot(px - pointer, px - pointer) / (62500.0 * scale * scale)) * pointerLight : 0.0;
        c = mix(c, mix(vec3(1.0), around, 0.4), 0.7 * near2 * core);

        // ---- a breath of color ----
        // where the light leaves a large body, warm and cool lie side by side
        float prism = mass * dispersion * 0.11 * smoothstep(0.2, 0.9, -face) * full * (1.0 - 0.7 * dyed);
        c += prism * (vec3(1.0, 0.45, 0.15) * exp(-pow((tilt - 0.52) / 0.10, 2.0)) + vec3(0.15, 0.45, 1.0) * exp(-pow((tilt - 0.72) / 0.10, 2.0)));

        // ---- light that moves ----
        // the pointer brings some along: it lies in the glass, and on the edges
        c += (1.0 - c) * near2 * mix(0.10, 0.22, mass);
        if (pulse > 0.0) c += (1.0 - c) * pulse * mix(0.55, 0.20 + 0.75 * smoothstep(0.15, 0.7, tilt), mass);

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
