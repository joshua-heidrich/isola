#version 300 es
precision highp float;

// Milk glass: the islands, pills, chips and type of the shell in one material.
//
//   milk    a pane: what is behind it, deeply blurred, calmed towards its own mean
//           and lifted by a breath
//   chip    a control on a pane: the same glass once more, denser and brighter;
//           switched on it is dyed
//   clear   type, digits, signs, tracks: a window through the milk to the wallpaper,
//           and only to that - never to a window, a pane or anything of the shell
//
// The shell paints a code (Theme.qml, "Milk"), which survives blending. Every kind of layer has
// a ratio of its own between the color it brings (max(rgb)) and what it covers (alpha):
//   pane    black, alpha 0.30                       only ever over nothing
//   chip    black, alpha 0.2857                     color 0. As many on each other as you like
//   dye     alpha 0.7714, brightest channel 0.20    a colored chip
//           with a channel that is 0 it is a tinted window onto the wallpaper, blurred on islands
//           and sharp on sheets. The channel between the two says the hue, and whether it is lightly
//           tinted (what is on) or strongly (a color that means something). Two channels 0: untinted.
//           Without one it is dyed milk, and the type on it is what one sees the wallpaper through
//   type    alpha 0.90, brightest channel the same  white or its dye; less for quiet type
//           a figure, a headline, a large sign in its color: with a channel that is 0
//   picture alpha 1: stays as it is painted
// So whatever is blended, faded or antialiased can be taken apart again, at every step in
// between: what lets through (1 - alpha) and what is dark (1 - max) are both products of the
// layers. Type takes the same share of both, and (1 - alpha) / (1 - max) is that of the ground,
// however thin the type is. A dye takes more of the one, and by how much says how much of it
// there is. No state is ever a mere number on the way to another one.
//
// FILM: the small passes before it, which find out where the panes end and where the
// middle of a figure is.

uniform sampler2D drawnTex;  // what the shell painted, framebuffer coordinates, gamma encoded (HDR: see FILM, mode 7)
uniform float sheet;         // 1: it covers the screen
uniform vec2  pointer;       // px of the surface
uniform float white;         // linear framebuffers (HDR): the value of SDR white. 0: gamma encoded

in vec2 v_texcoord;
#ifdef TONE
const float faded = 1.0;
const vec4  way   = vec4(1.0, 1.0, 1.0, 0.0);
#else
flat in highp float faded;   // the layer's own alpha
flat in highp vec4  way;     // how far it has come: milk, what is on it, pictures; is there a mark (Milk.cpp, MILK_VERT)
#endif
layout(location = 0) out vec4 fragColor;
layout(location = 1) out vec4 fragCopy;   // for screen sharing: always gamma encoded

// DYED: what 1 - (1-A) / (1-k) gives for a dyed chip on a pane; three chips without a dye have 0.745
const float PANE = 0.30, CHIP = 0.50, DYED = 0.80, DYE = 0.20, COAT = 0.7714, STEP = 0.2857, TYPE = 0.90;
const vec3  LUMA = vec3(0.2126, 0.7152, 0.0722);

// ---- clear glass, the numbers to turn. What is made of it says Theme.qml ----
const float TINT_ON = 0.50, TINT_SAYS = 0.90, TINT_SIGN = 0.80; // how far the picture takes the color of the glass
const float SHRINK = 3.0;       // digits and signs show the best part of the wallpaper that much smaller
const float BENDS = 9.0;        // how far glass bends it at its edge, logical px

// ---- the panes on a sheet, the numbers to turn (their corners: Theme.qml, slab()) ----
// Many of them lie side by side, so they are flat: no light of their own inside, no bulge
const float SLAB = 0.60;                            // how much lighter than the sheet: 1 is a chip on an island
const float SLAB_ROUND = 0.0, SLAB_TOP = 0.15;      // their hairline: all round, and where it faces up

vec3 decode(vec3 c) { return white > 0.0 ? pow(max(c, 0.0) / white, vec3(1.0 / 2.2)) : c; }
vec3 encode(vec3 c) { return white > 0.0 ? pow(max(c, 0.0), vec3(2.2)) * white : c; }

float peak(vec3 c) { return max(c.r, max(c.g, c.b)); }

// Premultiplied and in gamma, as the shell blended it
vec4 painted(vec2 uv) {
    return min(textureLod(drawnTex, uv, 0.0) / faded, 1.0);
}

// The mark itself, with what its edge could touch
bool marked(vec2 at, float scale) { return way.w > 0.5 && at.y < 9.0 * scale && at.x < 261.0 * scale; }

float lum(vec3 c) { return dot(pow(max(c, 0.0), vec3(2.2)), LUMA); }

// Back into the cube along its own gray, so a color never clips to another hue
vec3 fit(vec3 c) {
    float y = clamp(dot(c, LUMA), 0.0, 1.0);
    vec3  d = c - y;
    float over = max(peak(d) / max(1.0 - y, 1e-3), peak(-d) / max(y, 1e-3));
    return y + d / max(over, 1.0);
}

// How much of a dye there is, over a ground that lets `base` through, in a pixel of the ratio r:
// exact, with any type on it
float dyeing(float base, float r) { return clamp((base - r) / max(COAT * base - DYE * r, 0.02), 0.0, 1.0); }

// Whether it is a dye at all: the thin edge of a letter has a color too, but lets too much through for it.
// (a figure has a channel that is 0 as well, there it is measured closer)
bool dyeable(vec4 o) {
    float m = peak(o.rgb), low = min(o.r, min(o.g, o.b));
    return dyeing(0.70, (1.0 - o.a) / (1.0 - m)) > min(m / DYE, 1.0) - (low > 0.07 * m - 0.002 ? 0.08 : 0.04) && low < 0.90 * m + 0.008;
}

// Type on a dye may be painted in anything, and a figure on clear glass has a channel that is 0 just as the
// glass has. Read as white it would leave its own color in that of the glass, which then is another hue all
// around the ink. So before anything is read, type on a dye is made the white type it stands for. That is
// exact: every type has a channel at full strength, and there it says how much of it there is.
// `on`: the dye with nothing on it. Returns how much type there was, 0 where it is not on that dye
float whiten(inout vec4 o, vec4 on) {
    float s = clamp(peak((o.rgb - on.rgb) / (1.0 - on.rgb)), 0.0, 1.0), through = 1.0 - on.a;
    // (what is on it lets no more through than the dye does. Beside it the milk lets through a lot more)
    float gap = 1.0 / (1.0 - COAT * min(peak(on.rgb) / DYE, 1.0)) - 1.0;
    float f = smoothstep(0.004, 0.030, s) * (1.0 - smoothstep(0.25, 0.60, ((1.0 - o.a) / max(1.0 - s, 0.004) / through - 1.0) / gap)) * step(o.a, 0.9965);
    o.rgb = mix(o.rgb, on.rgb + s * (1.0 - on.rgb), f);
    return s * f;
}
// The same dye, but more of it, or less that is on it: of a finished one what lets the most through
float purity(vec4 o) {
    float m = peak(o.rgb), low = min(o.r, min(o.g, o.b));
    // (clear glass has a channel that is 0, and with a trace of white on it not any more)
    return (low < 0.03 * m ? 4.0 : 0.0) + (m > 0.195 ? 2.0 - o.a : m - low + 0.25 * (1.0 - o.a));
}
void cleaner(inout vec4 on, vec4 o) {
    float m = peak(o.rgb);
    if (m < 0.2035 && m - min(o.r, min(o.g, o.b)) > 0.02 && purity(o) > purity(on) && dyeable(o)) on = o;
}

// White has to stand out on a pane, whatever is behind
vec3 calm(vec3 c, float light, float most) { return light < 0.5 ? c * pow(min(1.0, most / max(lum(c), 1e-4)), 1.0 / 2.2) : c; }
vec3 calm(vec3 c, float light) { return calm(c, light, 0.152); }

struct Code { float pane, chip, dyed, type, picture; };

Code read(vec4 d) {
    float m = peak(d.rgb), a = d.a;
    Code c;
    c.picture = smoothstep(0.9945, 0.9985, a);
    float ground = clamp(1.0 - (1.0 - a) / max(1.0 - m, 0.004), 0.0, 1.0);
    // (eight bits: 0.30 may come as 0.298)
    c.pane = clamp(ground / (PANE - 0.004), 0.0, 1.0);
    c.chip = clamp((ground - PANE - 0.004) / (CHIP - PANE - 0.008), 0.0, 1.0);
    c.dyed = clamp((ground - 0.755) / (DYED - 0.755), 0.0, 1.0);
    float k = DYE * c.dyed;
    c.type = clamp((m - k) / (TYPE * (1.0 - k)), 0.0, 1.0);
    // (under solid type nothing of the ground is left to be read)
    float seen = 1.0 - smoothstep(0.86, 0.98, c.type);
    c.chip *= seen; c.dyed *= seen;
    c.pane = mix(1.0, c.pane, seen) * step(0.004, a);
    return c;
}

#ifdef FILM

uniform sampler2D tex;
uniform int  mode;
uniform sampler2D farTex;    // mode 8
uniform float black;         // linear framebuffers: the value of SDR black
uniform bool  pieces;        // which curve led there, see linearWhite (Kit.hpp)
uniform vec2 texel;     // of the source
uniform vec2 uvOffset, uvScale;   // target -> drawing (mode 0)
uniform float reach;    // mode 4: a step, in texels

// Cubic: the blur is far smaller than the screen, and linear filtering would show its grid
vec3 smoothly(sampler2D tex, vec2 uv) {
    vec2 size = vec2(textureSize(tex, 0)), p = uv * size - 0.5, f = fract(p), i = floor(p);
    vec2 w0 = (1.0 - f) * (1.0 - f) * (1.0 - f) / 6.0, w3 = f * f * f / 6.0;
    vec2 w1 = 2.0 / 3.0 - 0.5 * f * f * (2.0 - f), w2 = 1.0 - w0 - w1 - w3;
    vec2 a = w0 + w1, b = w2 + w3;
    vec2 at0 = (i - 0.5 + w1 / a) / size, at1 = (i + 1.5 + w3 / b) / size;
    return a.y * (a.x * texture(tex, at0).rgb + b.x * texture(tex, vec2(at1.x, at0.y)).rgb)
         + b.y * (a.x * texture(tex, vec2(at0.x, at1.y)).rgb + b.x * texture(tex, at1).rgb);
}

void main() {
    if (mode == 7) {            // HDR: back to the eight bits the shell painted, once. The codes are exact again, and cheap to read
        vec4 d = texelFetch(tex, ivec2(gl_FragCoord.xy), 0);
        // (black comes lifted, and read as a trace of type it would cost every pixel the long way)
        vec3 c = max(d.rgb / max(d.a, 1e-4) - black, 0.0) / max(white - black, 1e-4);
        // (by the other curve the smallest channel of a dye comes back too bright: that is another hue)
        c = pieces ? mix(1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, c * 12.92, lessThan(c, vec3(0.0031308))) : pow(c, vec3(1.0 / 2.2));
        fragColor = vec4(c * d.a, d.a);
    } else if (mode == 0) {     // 1/4: type, pane, chip
        vec2 uv = v_texcoord * uvScale + uvOffset;
        vec4 d = 0.25 * (painted(uv + texel * vec2(-1.0, -1.0)) + painted(uv + texel * vec2(1.0, -1.0))
                       + painted(uv + texel * vec2(-1.0, 1.0)) + painted(uv + texel * vec2(1.0, 1.0)));
        Code c = read(d);
        // (and what of the type is a figure or a headline)
        float m    = peak(d.rgb), low = min(d.g, d.b);
        low = min(low, d.r);
        float hold = m > 0.02 ? smoothstep(0.085, 0.040, low / m) : 0.0;
        // (a window that only comes or goes is neither)
        if (m < 0.21 && c.type > 0.0 && c.picture <= 0.0 && dyeable(d)) c.type = 0.0;
        float mid = (d.r + d.g + d.b - low) / max(m, 1e-3) - 1.0;
        if (mid < 0.10 ? d.r < 0.5 * m : mid < 0.51) hold *= 0.30;
        fragColor = vec4(c.type * (1.0 - c.picture), max(c.pane, c.picture), max(c.chip, c.dyed), c.type * hold);
        if (marked(uv * vec2(textureSize(drawnTex, 0)), reach)) fragColor = vec4(0.0, sheet, 0.0, 0.0);
    } else if (mode == 1) {     // 1/8
        fragColor = 0.25 * (texture(tex, v_texcoord + texel * vec2(-0.75, -0.75)) + texture(tex, v_texcoord + texel * vec2(0.75, -0.75))
                          + texture(tex, v_texcoord + texel * vec2(-0.75, 0.75)) + texture(tex, v_texcoord + texel * vec2(0.75, 0.75)));
    } else if (mode == 2) {     // 1/16
        fragColor = 0.25 * (texture(tex, v_texcoord + texel * vec2(-0.5, -0.5)) + texture(tex, v_texcoord + texel * vec2(0.5, -0.5))
                          + texture(tex, v_texcoord + texel * vec2(-0.5, 0.5)) + texture(tex, v_texcoord + texel * vec2(0.5, 0.5)));
    } else if (mode == 3) {     // blurred
        vec4 sum = texture(tex, v_texcoord) * 4.0;
        for (int i = 0; i < 4; i++) {
            float x = i < 2 ? -1.0 : 1.0, y = (i & 1) == 0 ? -1.0 : 1.0;
            sum += 2.0 * texture(tex, v_texcoord + texel * vec2(x, y) * 1.5);
            sum += texture(tex, v_texcoord + texel * (i < 2 ? vec2(x * 2.0 * y, 0.0) : vec2(0.0, 2.0 * y)));
        }
        fragColor = sum / 16.0;
    } else if (mode == 5) {     // the milk itself: a wide, even blur along `texel`
        vec3  sum = vec3(0.0);
        float weight = 0.0;
        for (int i = -5; i <= 5; i++) {
            float x = float(i) * 1.7, w = exp(-x * x / 20.0);
            sum += w * texture(tex, v_texcoord + texel * x).rgb; weight += w;
        }
        fragColor = vec4(sum / weight, 1.0);
    } else if (mode == 6) {     // and larger again, so that a pixel of the pane takes a single read
        fragColor = vec4(smoothly(tex, v_texcoord), 1.0);
    } else if (mode == 4) {     // how much sign there is in the line around, and on which side. zw: the same without headlines
        vec4 found = vec4(0.0);
        // Only as far as it goes: what stands beside it at a distance is another one, with a middle of its own
        for (int way = -1; way <= 1; way += 2)
            for (int i = way < 0 ? 0 : 1, empty = 0; i <= 12 && empty < 2; i++) {
                float x = float(i * way), w = texture(tex, v_texcoord + vec2(x * 2.4 * reach * texel.x, 0.0)).a, sign = max(w - 0.32, 0.0) * 1.47;
                empty = w < 0.02 ? empty + 1 : 0;
                found += vec4(w, w * x, sign, sign * x);
            }
        fragColor = found;
    } else {                    // and from that the way to the middle of the figure around, px
        float near = 0.0;
        for (int i = 0; i < 9; i++) near += texture(farTex, v_texcoord + vec2(float(i % 3 - 1), float(i / 3 - 1)) * 1.6 * texel).a;
        if (near < 0.004) { fragColor = vec4(0.0); return; }
        // From everywhere in a sign all of it has to be seen, or its middle is another one here and there.
        // Of a line of type only that line: a headline comes in fainter than any sign (mode 0)
        vec2  way = vec2(0.0);
        float sum = 1e-4, square = 0.0;
        for (int side = -1; side <= 1; side += 2)
            for (int i = side < 0 ? 0 : 1, empty = 0; i <= 12 && empty < 2; i++) {
                float y    = float(i * side);
                vec4  o    = texture(tex, v_texcoord + vec2(0.0, y * 1.4 * reach * texel.y));
                vec2  line = i > 4 ? o.zw : o.xy;
                empty = line.x < 0.04 ? empty + 1 : 0;
                way += vec2(line.y * 2.4, line.x * y * 1.4); sum += line.x; square += line.x * y * y * 1.96;
            }
        way *= reach * 16.0 / sum;
        // And how high it is: that of an even stripe as wide as this, without what the passes before blurred
        float high = sqrt(max(12.0 * (square / sum * reach * reach * 256.0 - way.y * way.y) - 6000.0, 0.0));
        fragColor = vec4(way, high, 1.0);
    }
}

#elif defined(TONE)

// The color of a pane without anything on it, and in alpha how bright it is behind it.
// All of it is soft, so it is worked out at 1/8 and only read where a pane is drawn
uniform sampler2D wallDeep;  // the wallpaper, blurred
uniform sampler2D liveDeep;  // what is really behind, windows and all, blurred
uniform sampler2D lightTex;
uniform sampler2D farTex;       // see below
uniform vec2  sizePx, origin, frame; // the drawn box, where it lies in the framebuffer, and that, px
uniform float scale;
uniform vec4  wallMap, liveMap; // framebuffer px -> their UV: offset, scale
uniform vec2  live;          // from this y on (box px) windows count, and how softly that begins. x < 0: nowhere
uniform float light;         // the scheme
uniform float chip;          // 0: a pane, 1: a chip on it

void main() {
    vec2 px = v_texcoord * sizePx, at = px + origin;
    vec3 mean   = texelFetch(lightTex, ivec2(1, 0), 0).rgb;
    if (sheet > 0.5) {
        // A whole screen of it is a ground for small type: one broad soft glow where the picture
        // has its light, and the color of its sky everywhere. A chip is a step of light on it
        vec3  wide = vec3(0.0), sky = vec3(0.0);
        float sum  = 0.0;
        for (int i = 0; i < 49; i++) {
            vec2  to = vec2(float(i % 7 - 3), float(i / 7 - 3));
            float w  = exp(-0.16 * dot(to, to));
            vec2  p  = at + to * vec2(0.10, 0.13) * frame;
            p = abs(p); p = frame - 1.0 - abs(frame - 1.0 - p);    // (mirrored: a border would weigh too much)
            wide += w * min(decode(texture(wallDeep, p * wallMap.zw + wallMap.xy).rgb), 1.0); sum += w;
        }
        for (int i = 0; i < 6; i++) sky += min(decode(texture(wallDeep, vec2(0.1 + 0.16 * float(i), 0.10 + 0.12 * float(i & 1)) * frame * wallMap.zw + wallMap.xy).rgb), 1.0) / 6.0;
        wide = mix(wide / sum, mean, mix(0.12, 0.35, light));
        float y   = dot(wide, LUMA), ym = dot(mean, LUMA), lit = clamp(ym + mix(1.0, 0.5, light) * (y - ym), 0.0, 1.0);
        vec3  own = (wide - y) / max(y, 0.10);
        float most = peak(own) + peak(-own);
        own *= min(1.0, mix(1.1, 0.42, light) / max(most, 1e-3));
        if (light < 0.5) {
            // A dark yellow is olive or brown: the warm light only leans the color of the sky
            float ys = dot(sky, LUMA);
            vec3  up = (sky - ys) / max(ys, 0.10);
            up *= min(1.0, 1.0 / max(peak(up) + peak(-up), 1e-3));
            own = 0.62 * up + 0.50 * own;
            own.g = min(own.g, max(max(own.r, own.b) - 0.30 * abs(own.r - own.b), up.g));
            own -= dot(own, LUMA);
        }
        float glow = 0.090 + 0.330 * pow(lit, 0.90);
        float base = light > 0.5 ? 0.80 + 0.10 * lit : glow;
        // (on a wallpaper that is nearly white the sheet is so as well: there a pane still has a step to stand out by)
        float tone = light > 0.5 ? max(mix(base, 0.955, 0.66 * SLAB * chip), base + 0.045 * chip) : glow + (0.070 + 0.10 * glow) * SLAB * chip;
        fragColor  = vec4(calm(fit(tone + own * base * mix(0.95, mix(0.40, 0.22, SLAB * chip), light)), light), y);
        return;
    }
    vec4 source = texelFetch(lightTex, ivec2(0, 0), 0);
    // Milk carries light: further down, a pane is lit by what glows below it
    vec2 from   = at + (source.xy * frame - at) * vec2(0.10, 0.46) * source.z * smoothstep(40.0 * scale, 430.0 * scale, at.y);
    vec3 behind = decode(texture(wallDeep, from * wallMap.zw + wallMap.xy).rgb);
    float to = 0.0;
    if (live.x >= 0.0) {
        to = smoothstep(live.x, live.x + live.y, px.y);
        if (to > 0.0) behind = mix(behind, decode(texture(liveDeep, at * liveMap.zw + liveMap.xy).rgb), to);
    }
    behind = min(mix(behind, mean, 0.14), 1.0);
    float y = dot(behind, LUMA);
    vec3  own = behind - y;
    // Dimmed, a white cloud would turn to mud: what has little color of its own takes that of the whole
    float ym  = max(dot(mean, LUMA), 0.02);
    float lit = clamp(ym + (y - ym) * 1.35, 0.0, 1.0);
    own = mix(own, (mean - ym) * y / ym, 0.75 * (1.0 - 0.7 * to) * smoothstep(0.30, 0.06, (peak(own) + peak(-own)) / max(y, 0.05)));
    vec3  milk;
    if (light > 0.5) {
        float tone = mix(0.77 + 0.17 * lit, 0.955, 0.70 * chip);
        milk = tone + own * mix(0.56, 0.36, chip);
    } else {
        float tone = 0.150 + 0.290 * pow(lit, 0.85) + 0.066 * chip;
        milk = tone + own * min(1.08 * tone / max(y, 0.06), 1.45);
    }
    // It has a body: where it ends, the light of the wallpaper comes in from the side
    float inside = texture(farTex, v_texcoord).g, e = 24.0 * scale;
    vec2  slope  = vec2(texture(farTex, v_texcoord + vec2(e / sizePx.x, 0.0)).g - texture(farTex, v_texcoord - vec2(e / sizePx.x, 0.0)).g,
                        texture(farTex, v_texcoord + vec2(0.0, e / sizePx.y)).g - texture(farTex, v_texcoord - vec2(0.0, e / sizePx.y)).g);
    vec2  sun    = source.xy * frame - at;
    float facing = 0.5 - 0.5 * dot(slope, sun / max(length(sun), 200.0 * scale)) / max(length(slope), 0.25);
    vec3  glow   = texelFetch(lightTex, ivec2(1, 0), 0).rgb;
    glow = mix(vec3(1.0), glow / max(peak(glow), 0.02), 0.5);
    milk += glow * (1.0 - inside) * facing * facing * mix(0.15, 0.10, light);
    fragColor = vec4(calm(fit(milk), light), y);
}

#else

uniform highp sampler2D profileTex;
uniform sampler2D wallTex;   // the wallpaper in focus, with its mipmaps
uniform sampler2D paneTex, chipTex; // the color of a pane and of a chip (TONE)
uniform sampler2D lightTex;  // x 0: where the wallpaper is brightest and how much; x 1: its mean
uniform sampler2D filmTex, farTex, middleTex;  // type, pane, chip at 1/4 and 1/16; mode 4

uniform vec2  sizePx;        // the drawn box
uniform vec2  origin;        // and where it lies in the framebuffer, px
uniform vec2  frame;         // the framebuffer
uniform float scale;
uniform float light;         // the scheme

float hash(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

float least3(vec3 c) { return min(c.r, min(c.g, c.b)); }

// The hue of a dye at full strength
vec3 pure(vec3 c) {
    float high = peak(c), low = min(c.r, min(c.g, c.b));
    return high > 0.004 && high - low > 0.05 * high ? mix(c / high, (c - low) / (high - low), 0.6 * smoothstep(0.05, 0.25, (high - low) / high)) : vec3(1.0);
}

// A color of the wallpaper as a letter of a headline: its hue, in a tone that can be read
vec3 headline(vec3 c, float fall) {
    // (green alone is a paint, with some blue in it it is glass)
    if (light > 0.5) {
        float leaf = smoothstep(0.0, 0.05, c.g - max(c.r, c.b));
        c = mix(c, vec3(0.55 * c.r, 0.94 * c.g, max(c.b, 1.02 * c.g)), 0.85 * leaf);
    }
    float y    = dot(c, LUMA);
    vec3  hue  = (c - y) / max(y, 0.12);
    float wide = peak(hue) + peak(-hue);
    float tone = light > 0.5 ? mix(0.26, 0.40, y) + 0.04 * fall : mix(0.74, 0.95, smoothstep(0.15, 0.85, y)) - 0.03 * fall;
    hue *= min(mix(1.15, 2.1, light), mix(0.66, 1.15, light) / max(wide, 1e-3));
    return fit(tone + hue * tone);
}

// The light of the picture in the color of the glass: `t` its tone from dark to bright, `own` its own
// color, `h` that of the glass, and how far it goes there. A pure yellow is light and a pure red deep
vec3 tinted(float t, vec3 own, vec3 h, float far, vec2 range) {
    float yh = dot(h, LUMA), strong = smoothstep(0.3, 0.9, far);
    vec2  to = mix(range, mix(vec2(0.34, 0.50), vec2(0.72, 0.95), smoothstep(0.20, 0.80, yh)), strong);
    float y  = mix(to.x, to.y, t);
    return fit(y + own * (1.0 - far) + (h - yh) * mix(0.92, 0.62, t) * smoothstep(0.0, 0.8, far));
}

// What a color with a channel that is 0 says: a hue, or white
vec3 hueOf(vec3 q, float low, float mid) {
    return mix(vec3(clamp(mix((mid - 0.56) / 0.44, (mid - 0.14) / 0.32, step(mid, 0.51)), 0.0, 1.0)), vec3(1.0), step(0.985, q)) * step(0.5 * (low + mid), q);
}

// At least this contrast against a ground of luminance `on`: exact, whatever comes in
vec3 stand(vec3 c, float on, float ratio) {
    vec3  l = pow(max(c, 0.0), vec3(2.2));
    float y = dot(l, LUMA);
    if (light > 0.5) {
        float most = max((on + 0.05) / ratio - 0.05, 0.0);
        if (y > most) l *= most / y;
    } else {
        float least = min(ratio * (on + 0.05) - 0.05, 1.0);
        if (y < least) l = mix(l, vec3(1.0), (least - y) / max(1.0 - y, 1e-4));
    }
    return pow(l, vec3(1.0 / 2.2));
}

// The same without knowing that ground: a pixel with nothing on it. x: the dye, y: the light of
// the pointer on it (one more chip, above it), z: what the ground below lets through
vec3 bareDye(float m, float x) {
    float o = clamp(m / DYE, 0.0, 1.0), full = smoothstep(1.05, 0.85, x / max(m, 1e-3));
    return vec3(mix(o, 1.0, full), full * clamp((1.0 - o) / STEP, 0.0, 1.0), clamp(x / (1.0 - COAT * mix(o, 1.0, full)), 0.255, 0.70));
}

// What runs on past the lower edge of a sheet fades into the page
float leaving(float y) { return sheet * smoothstep(sizePx.y - 150.0 * scale, sizePx.y - 14.0 * scale, y); }

// A sheet fades in and out as a whole, and what is on it with it: nothing runs, nothing goes out of focus. (On
// another sheet the milk is there already, and only what is on it changes.) `c`: a pixel of it as it will be;
// returns how much of it is there
float arrive(inout vec3 c) {
    if (sheet < 0.5 || way.w < 0.5) return faded;
    c = mix(texture(paneTex, v_texcoord).rgb, c, way.y);
    return faded * way.x;
}

void show(vec3 c) { float there = arrive(c); fragCopy = vec4(c * there, there); fragColor = vec4(encode(c) * there, there); }

// Pictures have a progress of their own. In the bar it is that of the open island; the
// cover in the pill, whose place is the green of the mark, has nothing to do with it
float pictured(vec2 at) {
    bool pill = at.y < 66.0 * scale && abs(at.x - way.y * frame.x) < 26.0 * scale;
    return way.w > 0.5 && (sheet > 0.5 || !pill) ? way.z : 1.0;
}

// The pointer carries a light: 1 right below it, 0 from this many logical px on (pointerMoved() in
// hyprglass.patch redraws as far as that). It is strong on what the pointer is on, a breath on the chips
// around it, and it runs along their edges: from one to the next it travels, and never blinks
const float BEAM = 220.0;
float beam(vec2 px) {
    float d = clamp(1.0 - dot(px - pointer, px - pointer) / (BEAM * BEAM * scale * scale), 0.0, 1.0);
    return d * d;
}
vec3 beamed(vec3 c, float g) { return mix(c, light > 0.5 ? vec3(1.0) : fit(c * 1.5 + 0.06), g * mix(0.18, 0.65, light)); }

// A small texture enlarged without its grid: linear filtering shows its squares on a screen this fine
vec4 even4(sampler2D tex, vec2 uv, float level) {
    vec2 size = vec2(textureSize(tex, int(level))), p = uv * size - 0.5, f = fract(p), i = p - f;
    vec2 w0 = (1.0 - f) * (1.0 - f) * (1.0 - f) / 6.0, w3 = f * f * f / 6.0;
    vec2 w1 = 2.0 / 3.0 - 0.5 * f * f * (2.0 - f), b = 1.0 - w0 - w1;
    vec2 at0 = (i - 0.5 + w1 / (w0 + w1)) / size, at1 = (i + 1.5 + w3 / b) / size;
    return (1.0 - b.y) * ((1.0 - b.x) * textureLod(tex, at0, level) + b.x * textureLod(tex, vec2(at1.x, at0.y), level))
         + b.y * ((1.0 - b.x) * textureLod(tex, vec2(at0.x, at1.y), level) + b.x * textureLod(tex, at1, level));
}
// Only the wallpaper contributes fine detail. Keep most of the original
// ink, including its hue, even over a bright or strongly colored picture.
vec3 wallpaper(vec2 uv) { return clamp(decode(textureLod(wallTex, uv, 0.0).rgb), 0.0, 1.0); }

vec3 transmit(vec3 base, vec3 wall, float amount) {
    return mix(base, mix(vec3(dot(wall, LUMA)), wall, 0.45), amount);
}

// The two drawing passes resolve the same surface. Smaller selections
// precede the surrounding track in each cell of the spatial index.
vec4 anchor, bounds, treatment, material;
void locate(vec2 at) {
    anchor = bounds = treatment = vec4(0.);
    material = vec4(0.);
    if (way.w < .5) return;
    anchor = texelFetch(profileTex,ivec2(0,0),0);
    if (anchor.w < 0.) {
        ivec2 cell = clamp(ivec2(at/frame*vec2(64.,36.)),ivec2(0),ivec2(63,35));
        vec4 candidates = texelFetch(profileTex,cell+ivec2(0,3),0);
        for (int j=0; j<4; j++) {
            int id = int(candidates[j]);
            if (id == 0) break;
            vec4 b = texelFetch(profileTex,ivec2(id,0),0);
            if (any(greaterThan(abs(at-b.xy-.5*b.zw),.5*b.zw+1.))) continue;
            vec4 m = texelFetch(profileTex,ivec2(id,2),0);
            vec2 d = abs(at-b.xy-.5*b.zw)-.5*b.zw+m.w;
            if (length(max(d,vec2(0.))) > m.w+1.) continue;
            bounds = b;
            material = m;
            treatment = texelFetch(profileTex,ivec2(id,1),0);
            return;
        }
        return;
    }
    // A shell with only the original eight-pixel mark.
    if (anchor.w <= 0.) return;
    vec2 p = at-anchor.xy;
    if (p.x < -2. || p.x > anchor.z+2. || p.y < -2. || p.y > 2.2*anchor.w) return;
    int i = 0;
    if (sheet > .5 && p.y > 1.035*anchor.w)
        i = 1 + (p.x > .5*anchor.z ? 1 : 0) + (p.y > 1.62*anchor.w ? 2 : 0);
    bounds = texelFetch(profileTex,ivec2(i,0),0);
    if (all(lessThanEqual(abs(at-bounds.xy-.5*bounds.zw),.5*bounds.zw+2.)))
        treatment = texelFetch(profileTex,ivec2(i,1),0);
}

vec3 wallLevel(vec2 uv, float level) {
    return min(decode(even4(wallTex,uv,level).rgb),1.);
}

// Focus is independent of lettering, graph strokes and engraved signs.
float seenThrough(vec2 at, out vec3 seen, out float y, out vec2 slope) {
    // it has a thickness: toward its edge it bends what is behind
    vec2  e = 14.0 * scale / sizePx;
    float inside = even4(farTex, v_texcoord, 0.0).b;
    slope = vec2(0.0);
    // (evenly as well: from where it is bent comes what is seen, and a fine line would have steps)
    if (inside < 0.999)
        slope = vec2(even4(farTex, v_texcoord + vec2(e.x, 0.0), 0.0).b - even4(farTex, v_texcoord - vec2(e.x, 0.0), 0.0).b,
                     even4(farTex, v_texcoord + vec2(0.0, e.y), 0.0).b - even4(farTex, v_texcoord - vec2(0.0, e.y), 0.0).b);
    vec2  to = abs(at + slope * BENDS * scale);
    to = frame - 1.0 - abs(frame - 1.0 - to);
    vec2 uv = to / frame;
    // On islands the soft contrast reference is also the entire background of a selected control.
    float blur = treatment.x;
    vec3 far = wallLevel(uv, 4. + floor(.65 * blur));
    if (sheet < .5) seen = far;
    else if (blur <= 0.) seen = wallpaper(uv);
    else {
        float level = floor(blur);
        vec3 first = level < 1. ? wallpaper(uv) : wallLevel(uv,level);
        seen = mix(first,wallLevel(uv,level+1.),fract(blur));
    }
    vec4  best  = texelFetch(lightTex, ivec2(2, 0), 0);
    y = dot(seen, LUMA);
    // All its tones, moved to where they can be written on
    float t = clamp(mix((y - best.z) / max(best.w - best.z, 0.12), 0.5, 0.25) + 1.5 * (y - dot(far, LUMA)), 0.0, 1.0);
    return mix(t,.5,.055*blur+.45*smoothstep(5.4,6.4,blur));
}

// Island chips start with the soft live backdrop. When detail competes
// with their content, bring its tones closer to the local average. Only
// the ink may still transmit sharp detail.
vec3 islandChip(vec3 wallPixel, float detail) {
    vec3 base = texture(chipTex, v_texcoord).rgb;
    if (anchor.w < 0. && treatment.x > 0.) {
        float y = dot(material.rgb,LUMA);
        float tone = light > .5 ? .90 : .23+.19*y;
        vec3 quiet = fit(tone + (material.rgb-y)*mix(.48,.16,light));
        base = mix(base,calm(quiet,light),.55*smoothstep(0.,5.6,treatment.x));
    }
    return transmit(base, wallPixel, .10*detail);
}

// What is not on is a window too, with the light out: the same picture in the same place, in its own colors, as dark
// as white type needs it. (In the light scheme a pale one, a little darker than the sheet)
const vec2 DIM = vec2(0.085, 0.37), DIM_LIGHT = vec2(0.67, 0.90);
vec3 dimmed(vec2 at) {
    vec3  seen;
    vec2  slope;
    float y, t = seenThrough(at, seen, y, slope);
    vec2  range = light > 0.5 ? DIM_LIGHT : DIM;
    float tone = mix(range.x, range.y, t);
    seen = mix(seen,vec3(y),.52*smoothstep(5.4,6.4,treatment.x));
    vec3  c = fit(tone + (seen - y) * clamp(tone / max(y, 0.08), 0.25, 1.6) * mix(1.0, 0.70, light));
    // (paled, the shadows of a wood are gray: there the sheet lends its color)
    if (light > 0.5) { vec3 pane = texture(paneTex, v_texcoord).rgb; c = mix(c, pane * tone / max(dot(pane, LUMA), 0.2), 0.55); }
    return c;
}

// Most of what is drawn is a pane, a chip or a picture with nothing on it, or nothing at all: a few
// reads. With BARE that is all this draws, and it leaves the rest out, for a second pass
bool plain, even;
bool bare(vec2 px, vec4 d, vec4 film) {
    float thick = peak(d.rgb);
    if (marked(px + origin, scale)) {
        if (sheet > 0.5) show(texture(paneTex, v_texcoord).rgb);
        else fragColor = fragCopy = vec4(0.0);
        return true;
    }
    if (sheet > 0.5 && way.y <= 0.0) { show(texture(paneTex, v_texcoord).rgb); return true; }
    if (d.a > 0.9985) {     // the inside of a picture
        float gone = max(leaving(px.y), 1.0 - pictured(px + origin));
        show(gone > 0.0 ? mix(d.rgb, texture(paneTex, v_texcoord).rgb, gone) : d.rgb);
        return true;
    }
    // (a chip may be of any strength: then it is the same all around)
    float own  = clamp((d.a - PANE - 0.004) / (CHIP - PANE - 0.008), 0.0, 1.0);
    // (a layer that fades has fewer steps to say it in)
    float off = 0.006 + 0.002 / faded, chips = 0.004 + 0.012 * (1.0 / faded - 1.0);
    even  = fwidth(d.a) < 0.003 && abs(film.b - own) < 0.02;
    // (the soft edge of an icon is black as well, and as dense as a chip at some point of a fade: a chip is that all around)
    plain = thick < 0.004 && (abs(d.a - PANE) < off || even && d.a > PANE && d.a < 0.80);
    if (sheet > 0.5 && plain && film.g > 0.985) {
        bool pane = film.b < chips && abs(d.a - PANE) < off, chip = film.b > 0.994 - chips && abs(d.a - CHIP) < off && texture(farTex, v_texcoord).b > 0.999 - chips;
        if (pane || chip) {
            vec3 c = transmit(texture(paneTex, v_texcoord).rgb, wallpaper((px + origin) / frame), 0.045);
            if (chip) c = mix(beamed(dimmed(px + origin), beam(px)), c, leaving(px.y));
            show(c + (hash(gl_FragCoord.xy) - 0.5) / 255.0);
            return true;
        }
    }
    if (d.a < 0.004 && texture(farTex, v_texcoord - vec2(0.0, 9.0 * scale / sizePx.y)).g < 0.004) { fragColor = fragCopy = vec4(0.0); return true; }
    return false;
}

#ifdef BARE

void main() {
    vec2 px = v_texcoord * sizePx;
    locate(px + origin);
    if (!bare(px, painted((px + origin) / frame), texture(filmTex, v_texcoord))) discard;
}

#else

// Clear glass: the wallpaper behind it, and only that. `q`: its code, `above`: how close its upper edge is
// A sign engraved in a window (Theme.qml, etched): a whole chip on the dye, where the pointer's own is only a part
// of one. 0..1
float etched(vec4 d) {
    float m = peak(d.rgb);
    return m > 0.10 && m < 0.21 && least3(d.rgb) < 0.012 && dyeable(d) ? clamp((bareDye(m, 1.0 - d.a).y - 0.66) / 0.30, 0.0, 1.0) : 0.0;
}

// Calm, active surfaces pick up a fine edge and a gradient from the wider scene.
// Keep the original colour for semantic controls and never sharpen an island.
vec3 relief(vec3 base, vec2 at, vec3 accent) {
    if (treatment.y <= 0. && treatment.w <= 0.) return base;
    float cornerPx = anchor.w < 0. ? material.w : (sheet > .5 ? 11. * anchor.w / 164. : bounds.w * .5);
    vec2 halfSize = .5*bounds.zw;
    vec2 pos = at-(bounds.xy+halfSize);
    vec2 q=abs(pos)-halfSize+cornerPx;
    float inside = max(0.,cornerPx-length(max(q,vec2(0)))-min(0.,max(q.x,q.y)));
    vec2 normal = max(q,vec2(0))+4.*exp((q-max(q.x,q.y))*.16);
    normal=normalize(normal)*sign(pos);
    vec2 uv=pos/(halfSize*2.)+.5;
    float small=1.-sheet;
    float thickness=mix(13.,6.,small);
    float slope=exp(-inside/thickness);
    float top=clamp(dot(normal,normalize(vec2(-.28,-1.))),0.,1.);
    float bottom=clamp(dot(normal,normalize(vec2(.38,1.))),0.,1.);
    // The wider scene in the glass is out of focus, even on an island.
    vec2 env=vec2(.15+.65*uv.x, .15+.64*uv.y)+normal*slope*.06;
    vec3 sky=wallLevel(env,7.);
    float skyLight=dot(sky,LUMA);
    vec3 glass=vec3(.831,.870,.901) + vec3(.085,.028,-.010)*(.5-smoothstep(.04,.75,uv.y));
    glass+=.18*(sky-vec3(skyLight))+.078*(skyLight-.65);
    glass+=.035*(.5-uv.x);
    // A bright mist can be nearly neutral. Over darker coloured regions
    // pick up their hue and keep depth instead of laying white over them.
    vec3 axis=accent-dot(accent,LUMA);
    float y=dot(glass,LUMA);
    float amplitude=length(glass-y);
    vec3 warm=fit(y+axis*(amplitude/max(length(axis),.0001)));
    vec3 body=mix(glass,warm,treatment.z);
    if (anchor.w < 0.) {
        float luminance = dot(material.rgb,LUMA);
        vec3 local = material.rgb-luminance;
        float chroma = length(local);
        float depth = (1.-smoothstep(.26,.72,luminance))*smoothstep(.025,.105,chroma);
        depth *= 1.-.94*treatment.w; // keep the light of a starry sky
        vec3 dye = mix(axis/max(length(axis),.001),local/max(chroma,.001),.64);
        float value = .655 + .62*(y-.84) + .10*(.5-uv.y);
        float disc = (1.-sheet)*(1.-smoothstep(1.,1.4,bounds.z/bounds.w));
        vec3 coloured = fit(value + .095*disc + dye*(.30-.12*disc)/max(length(dye),.45));
        body = mix(body,coloured,depth);
        // A small state marker sits beside ink, often on top of a live
        // window. Borrow colour from that soft pane as well as the wall.
        float compact = (1.-sheet)*(1.-smoothstep(48.,96.,max(bounds.z,bounds.w)/scale));
        if (compact > 0.) {
            vec3 pane = texture(paneTex,v_texcoord).rgb;
            vec3 hue = pane-dot(pane,LUMA);
            float tone = mix(.76,.67,light) + .13*(.5-uv.y);
            vec3 marker = fit(tone + hue*(.16/max(length(hue),.16)));
            body = mix(body,marker,.65*compact);
        }
    }
    // Keep the outside bevel fine even on a large, flat card.
    body += (skyLight-.55)*.060*slope;
    body -= vec3(.12,.091,.068)*slope*(.22+.46*bottom);
    body += vec3(.042,.044,.045)*slope*top;
    body=mix(body,vec3(1.),(.24+.54*top+.19*bottom)*exp(-inside/1.45));
    vec3 pane=mix(base,clamp(body,0.,1.),treatment.y);
    if(treatment.w<=0. || sheet<.5) return pane;
    vec2 sampleUV=at/frame;
    // Keep the tint, light at the rim and mean luminance. Restore local detail only.
    float contrast=dot(wallpaper(sampleUV)-wallLevel(sampleUV,6.),LUMA);
    float amount=treatment.w*smoothstep(0.,6.,inside);
    return fit(pane + amount*clamp(contrast*1.6,-.19,.24));
}

vec3 through(vec3 q, float low, vec2 at, float above) {
    float mid = q.r + q.g + q.b - 1.0 - low;
    bool  untinted = mid < 0.10;
    vec3  seen;
    vec2  slope;
    float y, t = seenThrough(at, seen, y, slope);
    vec2  range = light > 0.5 ? vec2(0.50, 0.88) : vec2(0.53, 0.95);
    vec3  own   = (seen - y) * clamp(mix(range.x, range.y, t) / max(y, 0.12), 0.8, 1.9);
    vec3  c     = untinted ? fit(mix(range.x, range.y, t) + own) : tinted(t, own, hueOf(q, low, mid), mid > 0.51 ? TINT_SAYS : TINT_ON, range);
    // Let ordinary selections share the local colour even when the
    // picture has too much detail for a full frosted gradient. Warning
    // colours and untinted windows keep their original meaning.
    if (!untinted && mid <= .51 && anchor.w < 0. && bounds.w > 0.) {
        vec3 local = material.rgb-dot(material.rgb,LUMA);
        float amount = smoothstep(.035,.18,length(local));
        vec3 dye = hueOf(q,low,mid);
        dye -= dot(dye,LUMA);
        vec3 shade = mix(dye*.24,local*.85,amount*.65);
        vec3 glass = fit(dot(c,LUMA)+shade+.24*own);
        c = mix(c,glass,.42*(1.-treatment.y)*(1.-treatment.w));
    }
    // the upper edge throws a breath of shade, the lower one catches the light
    c *= 1.0 - 0.08 * above;
    c  = mix(c, vec3(1.0), 0.16 * clamp(-1.6 * slope.y, 0.0, 1.0));
    // (ink: 4.5 at least)
    if (!untinted && mid <= .51) c = relief(c,at,hueOf(q,low,mid));
    float dark = lum(c);
    return dark < 0.215 ? mix(c, vec3(1.0), (0.215 - dark) / (1.0 - dark)) : c;
}

// What a pixel of type lets through is the ground below it: a pane, a chip, that with the pointer on it
// (Theme.qml, hoverOn()), or two. As far as eight bits can be off, and else as it is
float ground(float r) {
    float known = r > 0.60 ? 1.0 - PANE : r > 0.455 ? 1.0 - CHIP : (1.0 - CHIP) * (1.0 - (r > 0.385 ? 0.62 : 1.0) * STEP);
    return abs(r - known) < 0.042 ? known : r;
}

// The way from here to the middle of the figure around, px. The field knows it about; asked again where it
// points, and again, every pixel of a sign ends at the same place: the picture in it is never bent.
// z: how high the figure is
vec3 middle() {
    vec2 to = v_texcoord;
    for (int i = 0; i < 4; i++) to += texture(middleTex, to).rg / sizePx;
    return vec3((to - v_texcoord) * sizePx, texture(middleTex, to).z);
}

void main() {
    vec2 px = v_texcoord * sizePx, at = px + origin, uv = at / frame;
    locate(at);
    vec4 d  = painted(uv);
    vec4 film = texture(filmTex, v_texcoord);
    if (bare(px, d, film)) return;
    float thick = peak(d.rgb);
    float own   = least3(d.rgb) / max(thick, 1e-4);     // how much of a color it has, as it was painted
    float fallen = plain ? 0.0 : texture(farTex, v_texcoord - vec2(0.0, 9.0 * scale / sizePx.y)).g;

    Code  c = read(d);
    vec4  source = texelFetch(lightTex, ivec2(0, 0), 0);
    vec3  mean   = texelFetch(lightTex, ivec2(1, 0), 0).rgb;

    // What the ground of a letter is can be read beside it: there is always a pixel close by that
    // has least color of all. And quiet type is as thin all over as strong type is at an edge:
    // `most` is the most there is around
    float most = c.type, two = 0.0, lit = 0.0;
    vec3  dye  = d.rgb, stained = vec3(0.0);
    vec4  next = vec4(1.0);    // the ground next to a picture, where there is least of the picture
    bool  framed = false, sure = false;     // sure: `stained` is the color of the dye, read where nothing is on it
    float ends   = 0.0;        // whether a pane or a chip ends close by
    float x = 1.0 - d.a, r = x / max(1.0 - thick, 0.004);
    float base = plain || thick < 0.004 ? r : -1.0;
    // Inside a finished window (or dye) that is the same all around the pixel says it all by itself
    bool  quiet = !plain && film.r < 0.004 && film.g > 0.985 && film.b > 0.985 && abs(thick - DYE) < 0.008 && dyeable(d) && max(fwidth(d.a), fwidth(thick)) < 0.002;
    vec3  whole = quiet ? bareDye(thick, x) : vec3(0.0);
    if (whole.x > 0.97) {
        c.dyed = whole.x; lit = whole.y; base = whole.z;
        c.type = most = 0.0;
        stained = d.rgb;
        sure = true;
        dye = vec3(1.0);
    } else if (!plain && c.picture < 1.0) {
        // (all read at once, and nothing below branches: this is the most frequent work there is)
        vec2 step = 1.9 * scale / frame, wide = step * 0.9239, slim = step * 0.3827;
        vec4 ring[8] = vec4[8](painted(uv + wide.xy * vec2(1.0, 0.0) + slim * vec2(0.0, 1.0)), painted(uv + slim * vec2(1.0, 0.0) + wide * vec2(0.0, 1.0)),
                               painted(uv - slim * vec2(1.0, 0.0) + wide * vec2(0.0, 1.0)), painted(uv - wide * vec2(1.0, 0.0) + slim * vec2(0.0, 1.0)),
                               painted(uv - wide * vec2(1.0, 0.0) - slim * vec2(0.0, 1.0)), painted(uv - slim * vec2(1.0, 0.0) - wide * vec2(0.0, 1.0)),
                               painted(uv + slim * vec2(1.0, 0.0) - wide * vec2(0.0, 1.0)), painted(uv + wide * vec2(1.0, 0.0) - slim * vec2(0.0, 1.0)));
        // The dye here with nothing on it, and the type on it as white type
        vec4  clean = vec4(0.0, 0.0, 0.0, 1.0);
        cleaner(clean, d);
        for (int i = 0; i < 8; i++) cleaner(clean, ring[i]);
        if (clean.a > 0.999 && r < 0.24 && thick > 0.21)   // (in the middle of a bold sign: further away. A dye lets 0.20 through, give or take eight bits)
            for (int i = 0; i < 16 && (i != 8 || clean.a > 0.999); i++)
                cleaner(clean, painted((at + vec2(cos(float(i) * 0.7854), sin(float(i) * 0.7854)) * (i < 8 ? 5.2 : 11.0) * scale) / frame));
        bool  onto = clean.a < 0.999;
        float inks = 0.0;
        vec3  ink  = vec3(1.0);     // and the color it was painted in
        if (onto) {
            for (int i = -1; i < 8; i++) {
                vec4  o = i < 0 ? d : ring[i], was = o;
                float s = whiten(o, clean);
                if (s > inks) { inks = s; ink = max(was.rgb - clean.rgb * (1.0 - s), 0.0) / s; }
                if (i < 0) d = o; else ring[i] = o;
            }
            c = read(d); thick = peak(d.rgb); r = x / max(1.0 - thick, 0.004); most = c.type;
            base = thick < 0.004 ? r : -1.0;
        }
        vec4  bed = d;          // the pixel with the least color
        float least = thick, off = 2.0, high = thick;
        int   same = 0;         // how many look like it: an area, and not the thin edge of a letter
        for (int i = 0; i < 8; i++) {
            vec4  o = ring[i];
            bool  legible = o.a <= 0.9965;    // (otherwise a picture)
            float m = peak(o.rgb), dense = 1.0 - (1.0 - o.a) / max(1.0 - m, 0.004);
            next   = o.a < next.a ? o : next;
            framed = framed || !legible;
            ends   = legible ? max(ends, 1.0 - min(dense / (PANE - 0.004), max(clamp((dense - PANE - 0.004) / (CHIP - PANE - 0.008), 0.0, 1.0), m))) : ends;
            high   = max(high, m);
            bed    = legible && m < least ? o : bed;
            least  = legible ? min(least, m) : least;
            // of several grounds without a color the one that explains this pixel: never a denser one than it is
            float gap = 1.0 - o.a - r;
            gap = gap < -0.06 ? 1.0 - gap : abs(gap);
            bool  better = legible && m < 0.004 && gap < off && thick >= 0.004;
            base = better ? 1.0 - o.a : base;
            off  = better ? gap : off;
        }
        for (int i = 0; i < 8; i++) same += abs(peak(ring[i].rgb) - least) < 0.012 && abs(ring[i].a - bed.a) < 0.012 ? 1 : 0;
        // (inside a bold letter, or on a dyed chip: further away, and once more in a large sign)
        // and where a sign or a dye is only on its way (a finished dye lets 0.20 through): thin type on a
        // chip and a thin dye look the same from inside, but not from their edge
        bool  coming = base < 0.0 && r > 0.25;
        if (base < 0.0 && high - least > 0.006 || least > 0.22 || coming)
            for (int i = 0; i < 16; i++) {
                if (i == 8 && (base >= 0.0 || least < 0.22 && !coming)) break;
                vec4  o = painted((at + vec2(cos(float(i) * 0.7854), sin(float(i) * 0.7854)) * (i < 8 ? 5.2 : 11.0) * scale) / frame);
                if (o.a > 0.9965) continue;
                if (onto) whiten(o, clean);
                float m = peak(o.rgb), gap = 1.0 - o.a - r;
                same = abs(m - least) < 0.012 && abs(o.a - bed.a) < 0.012 ? same + 1 : m < least ? 0 : same;
                if (m < least) { least = m; bed = o; }
                gap = gap < -0.06 ? 1.0 - gap : abs(gap);
                if (m < 0.004 && gap < off) { base = 1.0 - o.a; off = gap; }
            }
        // (what was found beside a bar that fills its track is what the track lies on, and not the track: more
        // color than a dye has is type, and what it lets through is the better witness)
        if (base >= 0.0 && off > 0.05 && thick > 0.30 && r > 0.30) base = ground(r);
        float k = 0.0;          // the color of the ground right here
        bool  known = base >= 0.0;
        float under = dyeing(base, r), near = 1.0;
        if (base >= 0.0) {
            // (eight bits: under type little is left to tell by)
            float blur = min(0.012 + 0.0065 / max((1.0 - thick) * (COAT * base - DYE * r), 0.004), 0.45);
            c.dyed = thick < 0.004 ? 0.0 : clamp((dyeing(base, r) - blur) / (1.0 - 2.0 * blur), 0.0, 1.0);
            // (and what is under solid type may be a chip that ends where it does: a dye would show beside it)
            if (thick > 0.21 && c.dyed > 0.0) {
                float seen = 0.0;
                for (int i = 0; i < 8; i++) {
                    float m = peak(ring[i].rgb);
                    if (m > 0.004 && m < 0.22 && dyeable(ring[i])) seen = max(seen, m / DYE);
                }
                c.dyed = min(c.dyed, seen);
            }
            k      = DYE * c.dyed;
            // (less color than that takes: the rest of it is one more chip, below the dye or above it)
            if (thick >= 0.004 && thick < k) { vec3 g = bareDye(thick, x); c.dyed = g.x; lit = g.y; base = g.z; k = thick; }
        } else if (least < 0.22 && same > 1 && dyeable(bed)) {
            vec3 g = bareDye(least, 1.0 - bed.a);
            c.dyed = g.x; lit = g.y; base = g.z; k = min(least, DYE);   // (more color than a dye has is type, all around)
        } else if (thick < 0.22 && dyeable(d)) {    // (the edge of a chip on its way to a dye. A large sign that fades in is as thin, but no dye lets that much through)
            vec3 g = bareDye(thick, x);
            c.dyed = g.x; lit = g.y; base = g.z; k = min(thick, DYE);
        } else {
            // The middle of a sign, its edge out of reach
            base   = r < 0.30 ? mix(1.0 - PANE, 1.0 - CHIP, film.b) : ground(r);
            c.dyed = smoothstep(0.60, 0.95, dyeing(base, r));
            k      = DYE * c.dyed;
        }
        c.type = clamp((thick - k) / (TYPE * (1.0 - k)), 0.0, 1.0);
        most   = c.type;
        // (the color of the dye without the type on it, which is white there: a trace of it would close a window)
        // (white is in all three channels: never more of it than there is in the lowest. A step too much, and
        // a dye that comes in loses its smallest channel and with it its hue)
        stained = max(d.rgb - min(TYPE * c.type, least3(d.rgb)), 0.0) * (1.0 - smoothstep(0.02, 0.30, c.type)) * c.dyed;
        // (bare milk beside a letter has nothing to ask its neighbors: around type that is most of it)
        if (c.type > 0.0 || c.dyed > 0.0 || framed) for (int i = 0; i < 8; i++) {
            vec4  o = ring[i];
            if (o.a > 0.9965) continue;
            float m  = peak(o.rgb), by = dyeing(base, (1.0 - o.a) / max(1.0 - m, 0.004)), oi = min(by, clamp(m / DYE, 0.0, 1.0));
            under += by; near += 1.0;
            float ki = c.dyed > 0.0 ? max(DYE * oi * (1.0 - STEP * lit), min(k, m)) : 0.0;
            float type = clamp((m - ki) / (TYPE * (1.0 - ki)), 0.0, 1.0);
            if (type > most) { most = type; dye = o.rgb; }
            stained += max(o.rgb - min(TYPE * type, least3(o.rgb)), 0.0) * (1.0 - smoothstep(0.02, 0.30, type)) * oi;
        }
        stained = onto ? clean.rgb : stained + bed.rgb * 0.02;
        sure = onto;
        // (what is under solid type is told by a few steps of eight bits only, and the edge of a dye would cut a
        // letter pixel by pixel: all around it together know it better, and the ink changes over two pixels)
        if (known && under > 0.0) c.dyed = mix(c.dyed, smoothstep(0.2, 0.8, under / near), smoothstep(0.35, 0.70, c.type));
        // (and the type its own color, without that of the dye under it)
        if (inks > 0.0) dye = ink;
        else if (c.dyed > 0.0) {
            vec3 own = max(dye - stained / max(peak(stained), 1e-4) * k * (1.0 - TYPE * most), 0.0);
            dye = mix(vec3(1.0), own / max(peak(own), 1e-3), smoothstep(0.01, 0.04, peak(own)));
        }
        // (a cover has a soft edge: its outermost, faintest pixels are further away from it)
        if (!framed && most < 0.5 && c.type > 0.003)
            for (int i = 0; i < 8; i++) {
                vec4 o = painted((at + vec2(cos(float(i) * 0.7854), sin(float(i) * 0.7854)) * 3.8 * scale) / frame);
                if (o.a > 0.997) { framed = true; break; }
            }
        // the edge of a picture looks like type of its color
        if (framed) {
            float m = peak(next.rgb);
            vec3  g = m < 0.004 || !dyeable(next) ? vec3(0.0, 0.0, (1.0 - next.a) / max(1.0 - m, 0.1)) : bareDye(m, 1.0 - next.a);
            c.picture = clamp((d.a - next.a) / max(1.0 - next.a, 1e-3), 0.0, 1.0);
            c.type = 0.0; c.dyed = g.x; base = g.z; c.pane = max(c.pane, clamp(next.a / (PANE - 0.004), 0.0, 1.0));
        }
    }
    // A chip, and a second and third one on it
    c.chip = clamp((1.0 - PANE - 0.004 - base) / (CHIP - PANE - 0.008), 0.0, 1.0);
    two    = clamp((0.496 - base) / 0.139, 0.0, 1.7);

    dye /= max(peak(dye), 1e-3);
    float pale = min(dye.r, min(dye.g, dye.b)), mid = dye.r + dye.g + dye.b - 1.0 - pale, some = smoothstep(0.02, 0.05, c.type);
    // Special kinds of type have a channel that is 0: with two of them a figure or a headline, with one
    // it is the other that says which (Theme.qml)
    float special = smoothstep(0.085, 0.040, pale) * smoothstep(0.012, 0.024, thick) * some, single = special * smoothstep(0.10, 0.06, mid);
    float large = single * step(0.5, dye.r);
    // a headline is too small for a picture: it gets the light of one
    float line  = single * step(0.5, dye.g);
    // (and one that leans toward a color)
    float lean  = (special - single) * smoothstep(0.53, 0.49, mid);
    // a large sign in its color: the picture of a figure, seen through that color
    float loud  = special - single - lean;
    vec3  hue   = hueOf(dye, pale, mid);
    vec3  toward = hue;
    dye  = mix(dye, mix(hue, vec3(1.0), 0.26), special - single);
    line = max(line, lean);
    // type on a dyed chip: in the dark that is a light glass, and the ink on it dark, whatever it is painted in
    // (measured by the type itself: where both fade in together it is dark from the start, and never white first)
    float onDye = smoothstep(0.35, 0.65, c.dyed / clamp(most, 0.10, 1.0)), inked = (1.0 - light) * onDye;
    // On dyed milk, painted in the color of that, it is a hole, in both schemes: the wallpaper itself. (That dye has
    // 0.26 in its lowest channel at least, Theme.qml, dye(). On a window type is white, and there the pixel comes from
    // a channel that is 0. Where the dye cannot be seen, in the middle of a sign, the sign alone says it)
    if (sure) own = pale;       // (the type without the dye below it)
    float alike = smoothstep(0.97, 0.90, own) * smoothstep(0.15, 0.22, own);
    if (sure) alike *= smoothstep(0.16, 0.22, least3(stained) / max(peak(stained), 1e-4));
    float hole = onDye * alike;
    dye = mix(dye, vec3(1.0), max(max(large, line * (1.0 - lean)), onDye));
    line *= 1.0 - onDye; lean *= 1.0 - onDye; loud *= 1.0 - onDye; large *= 1.0 - onDye;

    // ---- the shadow ----
    float shade = pow(fallen, 1.4) * mix(0.62, 0.30, light) * (1.0 - c.pane);
    vec3  col   = vec3(0.0);
    float alpha = shade;

    float solid = max(c.pane, c.picture);
    if (solid > 0.0 || c.type > 0.0) {
        // ---- milk ----
        vec4  tone = texture(paneTex, v_texcoord);
        // Keep the original ground for the ink contrast check. On islands its
        // sharp detail follows glyph coverage, including antialiased edges.
        float detail = max(sheet * (1. - smoothstep(0.,4.,treatment.x)), c.type);
        vec3  wallPixel = detail > 0.0 ? wallpaper(uv) : vec3(0.0);
        vec3  milk = transmit(tone.rgb, wallPixel, 0.045 * detail);
        if (c.chip > 0.0) milk = mix(milk, sheet > 0.5 ? dimmed(at) : islandChip(wallPixel, detail), c.chip);
        // Chips have a body: the light comes in at the upper edge and fades on the way down
        float above = 0.0;
        // (none far inside)
        vec2  rise = vec2(0.0, 3.8 * scale / sizePx.y);
        if (c.dyed > 0.0 && min(texture(farTex, v_texcoord).b, texture(filmTex, v_texcoord - 7.0 * rise).b) < 0.998) {
            for (int i = 1; i < 8; i++) {
                vec4 o = texture(filmTex, v_texcoord - float(i) * rise);
                above += 0.143 * (1.0 - min(o.b + 1.2 * o.r, 1.0) / clamp(film.b + 1.2 * film.r, 0.2, 1.0));    // (type is no edge)
            }
            above = clamp(above, 0.0, 1.0) * max(c.chip, c.dyed);
        }
        float glow = beam(px);
        milk = beamed(milk, glow * max(c.chip - min(two, 1.0), 0.0));
        // One more chip on it: one step further, without a color. The pointer's own is lit by it
        // (light milk: a real second chip stands out by being darker, but the field under the pointer, which is
        // thinner, must not dim what the light falls on)
        float field = two * mix(1.0, mix(0.22, 1.0, smoothstep(0.64, 0.95, two)), light);
        if (two > 0.0) milk = mix(milk, calm(light > 0.5 ? milk - (1.0 - milk) * 0.55 - 0.030 : milk * 1.10 + 0.045, light, 0.162), 0.86 * field * (light > 0.5 ? 1.0 - 0.80 * glow : 1.0 + 2.0 * glow));
        if (c.dyed > 0.0) {
            // The color of the type that says the same, and the milk still shows through
            vec3 on = stained + 1e-4;
            on = light > 0.5 ? pure(on) : on / peak(on);
            // (in the dark a light glass with dark ink on it: as dark as white ink needs it, amber is brown)
            // The light of the milk runs through it: bright where it enters, deeper in the middle
            float deep = texture(farTex, v_texcoord).b;
            float to = mix(0.745, 0.72, light) + 0.085 * above + 0.050 * (1.0 - deep) + 0.10 * (tone.a - 0.35) + 0.055 * lit;
            vec3 stain = to + (on - dot(on, LUMA)) * mix(0.88 - 0.16 * above, 0.60, light);
            vec3 made = mix(milk, fit(stain + (milk - lum(milk)) * 0.25 + (tone.a - 0.4) * 0.10), 0.86 * c.dyed);
            if (light > 0.5) {
                // Never as bright as the glass around it: under a blue sky a blue dye would vanish. So
                // the glass says how bright it is, and the dye only which color
                float most = (lum(tone.rgb) + 0.05) / (1.55 - 0.13 * above - 0.05 * (1.0 - deep)) - 0.05;
                vec3  full = fit(0.70 + (on - dot(on, LUMA)) * 0.48 + (milk - dot(milk, LUMA)) * 0.35);
                made = mix(milk, fit(full * pow(most / max(lum(full), 1e-3), 1.0 / 2.2)), c.dyed);
            }
            vec3  q = stained / max(peak(stained), 1e-4);
            float low = min(q.r, min(q.g, q.b)), window = smoothstep(0.105, 0.060, low);
            made = transmit(made, wallPixel, 0.12 * c.dyed * detail);
            if (window > 0.0) {
                float etch = etched(d);
                vec3  seen = through(q, low, at, above);
                // It is cut into the glass: the upper edge throws its shade into it, the lower one catches the
                // light, and so does the rim behind that. (From above, wherever the wallpaper is bright: lit from
                // below it would stand out instead)
                if (window > 0.99 && c.dyed > 0.5) {
                    vec2  sun = vec2(-0.45, -0.89) * scale / frame;
                    float near = 0.0;
                    for (int i = 0; i < 5; i++) near += 0.2 * etched(painted(uv + sun * (0.7 + 1.1 * float(i))));
                    float away = etched(painted(uv - sun * 0.9)), rim = etched(painted(uv + sun * 0.9));
                    seen *= 1.0 - etch * (mix(0.36, 0.30, light) + 0.26 * (1.0 - near));
                    seen  = mix(seen, vec3(1.0), 0.16 * etch * (1.0 - away) + 0.55 * (1.0 - etch) * rim);
                }
                made = mix(made, mix(milk, seen, smoothstep(0.0, 1.0, c.dyed)), window);
                lit *= 1.0 - etch;
            }
            milk = mix(made, vec3(1.0), c.dyed * (0.05 * lit + 0.24 * lit * glow + 0.05 * glow));
        }

        // ---- the edge ----
        // One hairline, bright where it faces the brightest place of the wallpaper
        bool rimmed = film.g < 0.985 || film.b > 0.015 && film.b < 0.985 && !(plain && even);
        if (rimmed && !framed && c.type < 0.9 && (plain || ends > 0.01)) {
            float low = 1.0, lowChip = 1.0, chip = max(c.chip, c.dyed);
            // (what there is less of around than here: a chip that is only half there has no edge in its middle)
            Code  own = read(d);
            float here = max(max(own.chip, own.dyed), own.type);
            vec2  slope = vec2(0.0), slopeChip = vec2(0.0);
            for (int i = 0; i < 8; i++) {
                vec2  way = vec2(cos(float(i) * 0.7854), sin(float(i) * 0.7854));
                Code  o   = read(painted((at + way * 1.15 * scale) / frame));
                float oc  = max(max(o.chip, o.dyed), o.type);
                low = min(low, o.pane); lowChip = min(lowChip, oc);
                slope -= way * o.pane; slopeChip -= way * oc;
            }
            low = min(low / max(own.pane, 0.02), 1.0); lowChip = min(lowChip / max(here, 0.02), 1.0);
            vec2  sun = source.xy * frame - at;
            sun /= max(length(sun), 200.0 * scale);
            if (sheet > 0.5) sun = vec2(-0.25, -0.95);
            float lit  = 0.5 + 0.5 * dot(slope / max(length(slope), 1e-3), sun) * mix(0.45, 1.0, source.z);
            float lit2 = 0.5 + 0.5 * dot(slopeChip / max(length(slopeChip), 1e-3), sun) * mix(0.45, 1.0, source.z);
            float slabs = sheet * (1.0 - c.dyed);
            float line = c.pane * (1.0 - low) * mix(0.10, 0.62, lit * lit) + chip * c.pane * (1.0 - lowChip) * low * mix(mix(0.05, SLAB_ROUND, slabs), mix(mix(0.30, SLAB_TOP, slabs), mix(0.55, 0.38, sheet), c.dyed), lit2 * lit2 * mix(1.0, lit2 * lit2, slabs));
            vec3  ray  = mix(vec3(1.0), pure(mean + 0.02), 0.22 * (1.0 - light));
            line = min(line * (1.0 + 1.6 * glow), 0.95);
            milk = mix(milk, ray, line * (1.0 - c.type) * mix(0.85, 1.0, light));
        }
        vec3 ground = milk;

        // ---- clear ----
        if (c.type > 0.003) {
            float dyed  = smoothstep(0.06, 0.24, 1.0 - min(dye.r, min(dye.g, dye.b)));
            float on    = lum(ground);

            // The wallpaper around, as light: what tints a small letter
            vec3  air  = min(decode(textureLod(wallTex, uv, 5.5).rgb), 1.0);
            vec3  tint = pure(air + 0.02);
            vec3  small = light > 0.5 ? fit(vec3(0.085) + (tint - dot(tint, LUMA)) * 0.10)
                                      : fit(vec3(0.955) + (tint - dot(tint, LUMA)) * 0.16);
            small = mix(small, light > 0.5 ? fit(0.36 + (pure(dye) - dot(pure(dye), LUMA)) * 0.66) : fit(max(dot(dye, LUMA), 0.66) + (dye - dot(dye, LUMA)) * 0.92), dyed);
            vec3  ink = small;
            float little = 0.0;         // a line of type or a small sign, not a figure

            if (line > 0.0) {
                // One slow run along the line, from the one color of the picture in the figures to
                // the other, and a little from top to bottom. Never an edge inside a letter
                vec3  mid  = texture(middleTex, v_texcoord).xyz;
                vec2  off  = -mid.xy / scale;
                little = smoothstep(1.6, 2.2, 58.0 * scale / max(mid.z, 1.0));
                float run  = smoothstep(-0.50, 0.50, off.x / (abs(off.x) + 170.0)), fall = clamp(off.y / 24.0, -1.0, 1.0);
                vec3  one  = texelFetch(lightTex, ivec2(3, 0), 0).rgb, two = texelFetch(lightTex, ivec2(4, 0), 0).rgb;
                // (a little further apart than they are, the way is short)
                vec3  apart = 0.22 * (two - one);
                ink = mix(headline(max(one - apart, 0.0), fall), headline(max(two + apart, 0.0), fall), run);
                // (toward its color: less of its own, or red on teal would be gray)
                float yl = dot(ink, LUMA);
                ink = mix(ink, fit(yl + (ink - yl) * mix(0.30, 0.25, light) + (toward - dot(toward, LUMA)) * mix(0.42, 0.52, light)), lean);
                ink = mix(small, ink, line);
            } else if (large + loud > 0.0) {
                // A window: the picture itself, never what lies in front of it. Straight behind
                // it is mostly an empty sky. So a figure looks at the best part of the wallpaper,
                // and shows it smaller than it is: then clouds and a horizon find room in two digits
                vec4  best = texelFetch(lightTex, ivec2(2, 0), 0);
                // The smaller it is the more of the picture goes in, or a number would be nothing but leaves
                vec3  mid  = middle();
                // (as long as it comes the picture behind it still moves, and then it stands)
                float settle = way.w < 0.5 ? 0.0 : 1.0 - (sheet > 0.5 ? way.y : way.z);
                float more = clamp(58.0 * scale / max(mid.z, 1.0), 1.0, 2.4); little = smoothstep(1.6, 2.2, more);
                float k = SHRINK * frame.y / 2160.0 * 1.25 / scale * more;
                // (not as far as the border of the picture, there it is often signed)
                vec2  edge = 0.06 * frame, to = edge + abs(best.xy * frame - mid.xy * k - vec2(0.0, 0.05 * frame.y) * settle * settle - edge);
                to = frame - edge - abs(frame - edge - to);
                float lod  = log2(k) + 0.4 + 1.3 * (more - 1.0);     // (and only its large shapes)
                vec3  seen = min(decode(textureLod(wallTex, to / frame, lod).rgb), 1.0);
                float ys   = dot(seen, LUMA);
                float ya2  = dot(min(decode(textureLod(wallTex, to / frame, lod + 3.5 - 1.3 * (more - 1.0)).rgb), 1.0), LUMA);
                vec3  hue  = seen - ys;
                // (darkened, a white cloud would be mud: it takes the color of the whole)
                float gray = smoothstep(0.30, 0.06, (peak(hue) + peak(-hue)) / max(ys, 0.05));
                vec3  tone0 = pure(mix(air, mean, 0.5) + 0.02);
                hue = mix(hue, (tone0 - dot(tone0, LUMA)) * mix(0.12, 0.50, light), gray * mix(0.30, 0.80, light));
                // All its tones, from its darkest to its brightest, moved to where they can be read
                float least = pow(clamp((light > 0.5 ? (on + 0.05) / 3.2 - 0.05 : 3.2 * (on + 0.05) - 0.05), 0.0, 1.0), 1.0 / 2.2);
                float tone1 = smoothstep(0.0, 1.0, clamp((ys + 0.35 * (ys - ya2) - best.z) / max(best.w - best.z, 0.12), 0.0, 1.0));
                float to2   = light > 0.5 ? mix(0.27, least + 0.02, tone1) : mix(least, 0.98, tone1);
                vec3  tinge = hue * clamp(to2 / max(ys, 0.10), 1.0, 2.4);
                tinge *= min(1.0, 0.62 / max(peak(tinge) + peak(-tinge), 1e-3));
                vec3  view  = fit(to2 + tinge);
                vec3  stain = light > 0.5 ? tinted(0.55 * tone1, tinge, toward, TINT_SIGN, vec2(0.26, 0.50)) : tinted(tone1, tinge, toward, TINT_SIGN, vec2(0.52, 0.95));
                ink = mix(mix(small, view, large), stain, loud);
                // the milk has a thickness: at the side of the light its edge throws a little shade
                vec2  sun = source.xy * frame - at;
                sun /= max(length(sun), 200.0 * scale);
                float wall = texture(filmTex, v_texcoord + sun * 2.4 * scale / sizePx).r;
                ink *= 1.0 - 0.08 * (1.0 - wall) * (1.0 - light);
            }
            // (dark on dyed glass)
            ink = mix(ink, fit(vec3(0.09) + (milk - dot(milk, LUMA)) * 0.16), inked);
            // Paths, glyphs and labels share this pass. A black symbol on a
            // bright control still reads as dark ink. Keep the contrast check below.
            ink = transmit(ink, wallPixel, mix(0.20, 0.14, max(light, inked)));
            // Quiet type steps back toward the milk, and only as far as it can still be read. It stays on
            // the straight way from the one to the other: type that fades comes by here, and pulled
            // toward white instead a yellow sign would flash white half way
            float full = smoothstep(0.45, 0.95, most), dim = mix(mix(0.45, 1.0, full), 1.0, full);
            float ratio = mix(4.7, mix(mix(3.2, 1.8, loud), 4.7, light * little), max(max(large, line), loud));
            float dark = (1.0 - light) * smoothstep(0.0, mix(0.45, 0.05, alike), c.dyed);    // (on its way to dark ink it must not turn white first)
            ink = mix(stand(ink, on, mix(ratio, 1.0, dark)), ink, inked);
            ratio = mix(ratio * mix(clamp(most * 2.2, 0.3, 1.0), 1.0, smoothstep(0.42, 0.60, most)), 1.0, dark);
            float goal = clamp(light > 0.5 ? (on + 0.05) / ratio - 0.05 : ratio * (on + 0.05) - 0.05, 0.0, 1.0);
            float from = pow(on, 1.0 / 2.2), over = pow(lum(ink), 1.0 / 2.2) - from;
            float need = abs(over) < 0.01 ? 1.0 : clamp((pow(goal, 1.0 / 2.2) - from) / over, 0.0, 1.0);
            ink = mix(ground, ink, mix(max(dim, need), dim, inked));
            // (as it is, only never too bright to be read on the dye)
            if (hole > 0.0) {
                vec3 seen = wallPixel * 1.15;
                ink = mix(ink, mix(ground, calm(seen, 0.0, max((on + 0.05) / mix(2.4, 4.7, max(c.dyed * c.dyed, light)) - 0.05, 0.004)), dim), hole);
            }
            ground = mix(ground, ink, clamp(c.type / max(most, 0.02), 0.0, 1.0) * smoothstep(0.0, 0.30, most));
        }
        ground += (hash(gl_FragCoord.xy) - 0.5) / 255.0;
        // (a pane is painted black: at the edge of a picture all the color there is comes from the picture)
        if (c.picture > 0.0) ground = mix(ground, framed ? ground * (1.0 - c.picture) + min(d.rgb, vec3(c.picture)) : mix(ground, clamp(d.rgb / c.picture, 0.0, 1.0), c.picture), pictured(at + origin));
        if (sheet > 0.5) ground = mix(ground, tone.rgb, leaving(px.y));
        float full = max(solid, c.type);
        col   = clamp(ground, 0.0, 1.0) * full + col * (1.0 - full);
        alpha = full + shade * (1.0 - full);
    }
    float there = arrive(col);
    alpha = clamp(alpha, 0.0, 1.0) * there;
    vec3 shown = col * there;
    fragCopy  = vec4(shown, alpha);
    fragColor = vec4(alpha > 0.001 ? encode(shown / alpha) * alpha : vec3(0.0), white > 0.0 && solid <= 0.0 ? 1.0 - pow(1.0 - alpha, 2.2) : alpha);
}

#endif
#endif
