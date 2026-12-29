#version 300 es
precision highp float;

// Liquid glass: one pane, lit and bent as a solid piece of glass.
//
//   body   the backdrop, blurred, with its large-scale color mixed in, then
//          compressed in brightness. Dark glass caps the highlights, light
//          glass lifts the shadows; hue and saturation stay, so nothing
//          turns to mud and text always has the same ground
//   rim    a rounded wall. Rays bend inwards by Snell's law and see the
//          backdrop sharper than the body does; color splits as a spectrum
//   light  one lamp. A hairline that is bright where the edge faces it,
//          lit again on the far side where the light leaves the glass, and
//          almost gone in between
//   shadow under the pane (shell only; windows have the compositor's)
//
// Windows know their shape (rounded box). The shell's shapes are traced
// from what it draws: LIQUID_LAYER reads a distance field and refines the
// last pixels from the drawn edge itself.

uniform sampler2D sharpTex;   // the backdrop, half size
uniform sampler2D softTex;    // blurred
uniform sampler2D deepTex;    // blurred until only the light is left

uniform vec2 sizePx;          // the drawn box
uniform vec2 texUVOffset;     // box UV -> sample UV
uniform vec2 texUVScale;
uniform vec4 validUV;

uniform float scale;          // monitor scale: all lengths below are logical px
uniform float radiusPx;
uniform float opacity;
uniform float light;          // light glass (1) or dark glass (0)
uniform float white;          // linear framebuffers (HDR): the value of SDR white. 0: gamma encoded

uniform float rimPx;          // width of the rounded wall
uniform float heightPx;       // how thick the glass is
uniform float bend;
uniform float dispersion;
uniform float clarity;        // how much sharper the rim sees

uniform float frost;          // 0..1, further towards deepTex
uniform float cohesion;       // share of the large-scale color
uniform float saturation;
uniform float gain;           // brightness of dark backdrops
uniform float ceiling;        // brightness white ends up at
uniform vec4  tint;

uniform float hairline;
uniform float hairlinePx;
uniform float sheen;
uniform float glow;           // light gathered at the far edge
uniform float reflection;
uniform vec2  lamp;           // unit vector towards the light

#ifdef LIQUID_LAYER
uniform sampler2D maskTex;    // what the shell drew
uniform vec2 maskUVOffset;
uniform vec2 maskUVScale;
uniform float bodyAlpha;      // alpha of the shell's base: full coverage
uniform highp sampler2D fieldTex; // r: signed distance in px, gb: its gradient
uniform vec2 fieldUVScale;
uniform float fieldReachPx;   // 0: no field, only the drawn alpha
uniform float shadowAlpha;
uniform float shadowPx;
uniform float shadowDropPx;
#endif

in vec2 v_texcoord;
layout(location = 0) out vec4 fragColor;
layout(location = 1) out vec4 fragCopy; // Hyprland's SDR copy for screenshots, bound in HDR only

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);
const float IOR = 1.5;

vec2 sampleUV(vec2 px) {
    return clamp((v_texcoord + px / sizePx) * texUVScale + texUVOffset, validUV.xy, validUV.zw);
}

// All of the look is made in gamma encoded colors, whatever the framebuffer holds
vec3 decode(vec3 c) { return white > 0.0 ? pow(max(c, 0.0) / white, vec3(1.0 / 2.2)) : c; }
vec3 encode(vec3 c) { return white > 0.0 ? pow(max(c, 0.0), vec3(2.2)) * white : c; }
// Black over linear light looks weaker than its alpha says
float veil(float a) { return white > 0.0 ? 1.0 - pow(1.0 - a, 2.2) : a; }

float bell(float x) { return exp(-x * x); }
vec3  fringe(vec3 x) { return exp(-x * x); }

float hash(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

// Rounded box: distance (negative inside) and outward normal. Inside, the
// contours are boxes that get rounder with depth, so the normal turns
// smoothly around a corner and leaves no crease on the diagonal.
vec3 paneShape(vec2 px) {
    vec2  h = sizePx * 0.5;
    vec2  p = px - h;
    float r = min(radiusPx, min(h.x, h.y));
    vec2  q = abs(p) - h + r;
    float d = length(max(q, 0.0)) + min(max(q.x, q.y), 0.0) - r;

    float w = min(max(r, rimPx * 1.6), min(h.x, h.y));
    vec2  s = max(abs(p) - h + w, 0.0);
    // a superellipse: runs into the straight edges without a visible joint
    vec2  g = s * s * s;
    // on the outline itself the true circle's normal
    vec2  c = max(q, 0.0);
    float onCorner = smoothstep(-0.35 * r, 0.0, d) * step(0.001, c.x) * step(0.001, c.y);
    vec2  n = dot(g, g) > 0.0 ? normalize(g) : (h.x - abs(p.x) < h.y - abs(p.y) ? vec2(1.0, 0.0) : vec2(0.0, 1.0));
    if (onCorner > 0.0) n = normalize(mix(n, normalize(c), onCorner));
    return vec3(d, n * vec2(p.x < 0.0 ? -1.0 : 1.0, p.y < 0.0 ? -1.0 : 1.0));
}

#ifdef LIQUID_LAYER
vec4 drawnAt(vec2 px) {
    return texture(maskTex, clamp((v_texcoord + px / sizePx) * maskUVScale + maskUVOffset, 0.0, 1.0));
}
float coverAt(vec2 px) { return clamp(drawnAt(px).a / bodyAlpha, 0.0, 1.0); }
#endif

// Where a vertical eye ray that enters the wall at depth t (0 edge, 1 flat)
// lands, in px towards the inside. The wall is a superellipse between a
// quarter circle and a squircle: steep at the very edge, and it runs into the
// flat body without a visible end.
const float WALL = 2.5;
float bendPx(float t) {
    float u     = 1.0 - t;
    float up    = pow(u, WALL);
    float h     = pow(max(1.0 - up, 1e-4), 1.0 / WALL);
    float slope = up / max(u, 1e-3) / pow(h, WALL - 1.0) * heightPx / max(rimPx, 1.0);
    float a     = atan(slope);
    float b     = asin(sin(a) / IOR);
    return heightPx * (0.35 + 0.65 * h) * tan(a - b);
}

// `wall`: 1 at the steep edge, 0 in the body. The wall stays brighter and
// keeps its own colors, the body settles into one calm ground.
vec3 tone(vec3 c, vec3 around, float wall) {
    float calm = 1.0 - wall;
    c = mix(c, around, cohesion * calm);

    // White over blue has to stay a light blue. Left neutral it turns gray,
    // and gray next to blue reads as brown: the look of cheap glass.
    float l    = dot(c, LUMA);
    float peak = max(c.r, max(c.g, c.b));
    float pure = (peak - min(c.r, min(c.g, c.b))) / max(peak, 1e-3);
    vec3  hue  = around / max(dot(around, LUMA), 0.04);
    float plain = 1.0 - smoothstep(0.0, 0.75, pure);
    c = mix(c, min(l * hue, vec3(1.2)), 0.55 * calm * plain);

    l = dot(c, LUMA);
    c = clamp(mix(vec3(l), c, saturation + 0.25 * wall), 0.0, 1.0);
    if (light > 0.5) c = 1.0 - c;

    // A shoulder: slope `gain` at black, `ceiling` at white. Measured mostly
    // by the strongest channel, so what was brighter stays brighter: by luma
    // alone, white would end up below a saturated blue.
    float v   = max(mix(dot(c, LUMA), max(c.r, max(c.g, c.b)), 0.7), 1e-4);
    float top = mix(ceiling, 0.92, 0.4 * wall);
    c *= gain / (1.0 + v * max(gain / top - 1.0, 0.0));

    if (light > 0.5) c = 1.0 - c;
    // what has no color of its own takes the theme's
    return mix(c, tint.rgb * (light > 0.5 ? 1.0 : 0.75 + l), min(tint.a * (1.0 + 0.9 * plain), 1.0) * (1.0 - 0.6 * wall));
}

// White light split across a unit of depth, red outside. Sums to about white
// where it is wide, so a thin line only shows fringes.
vec3 prism(float x) {
    vec3 q = (vec3(x) - vec3(0.20, 0.46, 0.74)) / vec3(0.22, 0.21, 0.24);
    return exp(-q * q);
}

void main() {
    vec2 px = v_texcoord * sizePx;
    float cover;
    float d;      // px, negative inside
    vec2  n;      // outward

#ifdef LIQUID_LAYER
    vec4 drawn = drawnAt(vec2(0.0));
    vec4 shown = vec4(decode(drawn.rgb / max(drawn.a, 1e-4)) * drawn.a, drawn.a);
    vec4 field = fieldReachPx > 0.0 ? texture(fieldTex, v_texcoord * fieldUVScale) : vec4(-1e4, 0.0, 0.0, 0.0);
    cover = clamp(drawn.a / bodyAlpha, 0.0, 1.0);
    d     = field.r;
    float steep = length(field.gb);
    n = steep > 0.05 ? field.gb / steep : vec2(0.0);

    float shadow = 0.0;
    if (fieldReachPx > 0.0 && cover < 0.999 && shadowAlpha > 0.0) {
        // two lamps' worth: a wide soft one that falls, a tight one that holds the pane down
        float fall = texture(fieldTex, (v_texcoord - vec2(0.0, shadowDropPx) / sizePx) * fieldUVScale).r;
        float wide = 1.0 - smoothstep(-0.6 * shadowPx, shadowPx, fall);
        float near = 1.0 - smoothstep(-0.10 * shadowPx, 0.22 * shadowPx, field.r);
        shadow = shadowAlpha * (0.72 * wide * wide + 0.28 * near);
    }
    if (cover <= 0.004) {
        fragColor = vec4(drawn.rgb, drawn.a + veil(shadow) * (1.0 - drawn.a));
        fragCopy  = vec4(shown.rgb, drawn.a + shadow * (1.0 - drawn.a));
        return;
    }
    if (d > -5.0 && steep > 0.05) {
        // the field is coarse: count the drawn coverage outwards for the exact edge
        float exact = cover;
        for (int i = 1; i <= 5; i++) exact += coverAt(n * float(i));
        d = mix(-exact + 0.5, d, smoothstep(3.0, 5.0, -d));
    }
    // edge effects end before the field does
    float inReach = fieldReachPx > 0.0 ? 1.0 - smoothstep(0.6 * fieldReachPx, 0.95 * fieldReachPx, -d) : 0.0;
#else
    vec3 shape = paneShape(px);
    d = shape.x;
    n = shape.yz;
    cover = 1.0 - smoothstep(-0.5, 0.5, d);
    if (cover <= 0.0) discard;
    const float inReach = 1.0;
#endif

    float depth = max(-d, 0.0);
    float t     = clamp(depth / rimPx, 0.0, 1.0);
    float steepness = pow(1.0 - t, 2.0);

    // ---- the backdrop through the glass ----
    vec3 around = decode(texture(deepTex, sampleUV(vec2(0.0))).rgb);
    vec3 c;
    if (t < 1.0 && inReach > 0.0) {
        float run = bendPx(max(t, 0.02)) * bend;
        run = rimPx * 1.5 * tanh(run / (rimPx * 1.5)) * inReach;
        vec2  ray  = -n * run;
        // steeper wall, shorter way through the glass: sharper
        float sharp = clarity * smoothstep(0.0, 0.35, run / rimPx) * (1.0 - frost);
        float split = dispersion * run;
        vec3 sum = vec3(0.0), weight = vec3(0.0);
        // red to blue in seven steps: a spectrum, not three ghosts
        for (int i = 0; i < 7; i++) {
            float w  = float(i) / 6.0;
            vec3  k  = max(vec3(1.0 - 1.6 * w, 1.0 - 2.0 * abs(w - 0.5), 1.6 * w - 0.6), 0.0);
            vec2  uv = sampleUV(ray - n * split * (w - 0.5));
            vec3  s  = mix(texture(softTex, uv).rgb, texture(sharpTex, uv).rgb, sharp);
            sum += s * k; weight += k;
        }
        c = sum / weight;
    } else {
        c = texture(softTex, sampleUV(vec2(0.0))).rgb;
    }
    around = min(around, 1.0);
    c = mix(clamp(decode(c), 0.0, 1.0), around, frost * 0.7);
    vec3 col = tone(c, around, steepness * inReach);

    // ---- light ----
    float lumAround = dot(around, LUMA);
    // light on glass is as strong as the scene it stands in
    float power  = mix(0.55, 1.0, sqrt(lumAround));
    vec3  spark  = mix(vec3(1.0), around / max(max(around.r, max(around.g, around.b)), 0.05), 0.3);
    float facing = dot(n, lamp);
#ifndef LIQUID_LAYER
    // along a straight edge the light still travels: brightest near the lamp
    vec2  pos   = (px / sizePx - 0.5) * 2.0;
    float along = dot(pos, lamp) * 0.7071;
#else
    float along = facing * 0.6;
#endif
    float key  = pow(max(facing, 0.0), 1.8) * mix(0.35, 1.0, smoothstep(-0.7, 0.9, along));
    float exit = pow(max(-facing, 0.0), 1.8) * mix(0.35, 1.0, smoothstep(-0.7, 0.9, -along)) * 0.6;
    key *= inReach; exit *= inReach;

    // the wall mirrors what lies outside, most where it is steepest
    if (reflection > 0.0 && t < 0.7) {
        vec3  seen = min(decode(texture(softTex, sampleUV(n * (depth + 14.0 * scale))).rgb), 1.0);
        float f    = pow(1.0 - t / 0.7, 3.0) * reflection * inReach;
        col = mix(col, light > 0.5 ? mix(seen, vec3(1.0), 0.4) : seen, f * (0.35 + 0.65 * (key + exit)));
    }

    // inner wall in shade on the lamp's side: gives the edge its thickness
    float wall = bell((depth - 3.2 * scale) / (2.6 * scale));
    col *= 1.0 - (light > 0.5 ? 0.05 : 0.16) * wall * (0.35 + 0.65 * key) * inReach;

    // light runs through the pane and gathers at the far edge
    float gather = exp(-depth / (9.0 * scale)) * exit * glow;
    col += (1.0 - col) * mix(around, vec3(1.0), 0.45) * gather * power;
    float skin = exp(-depth / (7.0 * scale)) * key * sheen;
    col += (1.0 - col) * spark * skin * power;

    // the wall is a prism: where the lamp reaches it, its light comes out split
    if (dispersion > 0.0 && t < 0.75) {
        vec3 split = prism(t / 0.62);
        float lit = key * key + 1.6 * exit * exit; // gathers around the two lit corners
        float k   = dispersion * (0.10 * (key + exit) + 0.55 * lit);
        // on light glass there is no room above white: the spectrum filters instead
        if (light > 0.5) col *= 1.0 - clamp(0.8 * k, 0.0, 0.6) * (max(split.r, max(split.g, split.b)) - split);
        else             col += (1.0 - col) * split * k * power;
    }

    // the hairline, its colors just out of step
    float w    = hairlinePx;
    vec3  off  = 0.55 * w + vec3(-0.30, 0.0, 0.38) * w * min(dispersion, 1.5);
    vec3  line = fringe((vec3(depth) - off) / (0.62 * w));
    float lit  = hairline * (0.20 * inReach + 1.25 * key + 1.15 * exit) * power;
    col += (1.0 - col) * spark * clamp(line * lit, 0.0, 1.0);

    // half a step of noise: no bands in the soft gradients
    col += (hash(gl_FragCoord.xy) - 0.5) / 255.0;
    col  = clamp(col, 0.0, 1.0);

    float a = cover * opacity;
#ifdef LIQUID_LAYER
    // shadow under glass under what the shell drew
    fragColor = drawn + vec4(encode(col) * a, a + veil(shadow * opacity) * (1.0 - a)) * (1.0 - drawn.a);
    fragCopy  = shown + vec4(col * a, a + shadow * opacity * (1.0 - a)) * (1.0 - drawn.a);
#else
    fragColor = vec4(encode(col) * a, a);
    fragCopy  = vec4(col * a, a);
#endif
}
