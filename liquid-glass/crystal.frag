#version 300 es
precision highp float;
precision highp int;
precision highp sampler2D;   // (else the driver takes half floats, in which 65535 is infinite)

// A terminal that hands over a material (isola-material-v1.xml): what every pixel is made of is
// known, here it gets its light. The type is the wallpaper in its real place, lifted until it can
// be read. The wall it stands in is the same picture, softly out of focus and dark (in light: pale),
// in its own colors as the islands have them: blue stays blue. Tones are moved in OKLab, where that leaves the hue alone, and contrast is
// not hoped for but made: per pixel, against the ground that is really there.
//
//   default type   the picture, lifted: its light and dark and its color, and the color drifts too
//                  slowly to split a word. How much of it: `strength`
//   a color        its own hue, a few degrees at most from the palette's, stronger and a touch heavier
//                  than any type that has its color from the picture; the picture's light
//   areas          large enough for the picture itself
//
// Three small passes run once for every capture of the wallpaper: RANGE says how dark and bright it
// is, WALL is the wall, LOOK the light for the type. What is left for a pixel is one fetch of each.

uniform float white, black;  // linear framebuffers (HDR): the values of SDR white and black. white 0: gamma encoded
uniform bool  pieces;        // see linearWhite (Kit.hpp)
uniform float light;         // the scheme
uniform vec2  frame;         // the framebuffer, px
uniform sampler2D wallTex;   // the wallpaper in focus, with its mipmaps

in vec2 v_texcoord;
layout(location = 0) out vec4 fragColor;

vec3 toLinear(vec3 c) { return mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))); }
vec3 toGamma(vec3 c) { return mix(1.055 * pow(max(c, 0.0), vec3(1.0 / 2.4)) - 0.055, c * 12.92, lessThan(c, vec3(0.0031308))); }
// The framebuffer's values <-> linear light, 1 is white
vec3 decode(vec3 c) {
    if (white <= 0.0) return toLinear(clamp(c, 0.0, 1.0));
    c = clamp((c - black) / (white - black), 0.0, 1.0);
    return pieces ? c : toLinear(pow(c, vec3(1.0 / 2.2)));
}
vec3 encode(vec3 c) {       // (from gamma: what Hyprland would make of an SDR color)
    if (white <= 0.0) return c;
    return (pieces ? toLinear(c) : pow(c, vec3(2.2))) * (white - black) + black;
}

vec3 toLab(vec3 c) {
    vec3 l = mat3(0.4122214708, 0.2119034982, 0.0883024619, 0.5363325363, 0.6806995451, 0.2817188376, 0.0514459929, 0.1073969566, 0.6299787005) * c;
    l = pow(max(l, 0.0), vec3(1.0 / 3.0));
    return mat3(0.2104542553, 1.9779984951, 0.0259040371, 0.7936177850, -2.4285922050, 0.7827717662, -0.0040720468, 0.4505937099, -0.8086757660) * l;
}
vec3 fromLab(vec3 c) {
    vec3 l = mat3(1.0, 1.0, 1.0, 0.3963377774, -0.1055613458, -0.0894841775, 0.2158037573, -0.0638541728, -1.2914855480) * c;
    l = l * l * l;
    return mat3(4.0767416621, -1.2684380046, -0.0041960863, -3.3077115913, 2.6097574011, -0.7034186147, 0.2309699292, -0.3413193965, 1.7076147010) * l;
}
float lum(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

bool there(vec3 c) { return all(greaterThanEqual(c, vec3(-0.001))) && all(lessThanEqual(c, vec3(1.001))); }
// Into what the screen can show: less color, the same tone and hue. Linear light
vec3 shown(vec3 lab) {
    lab.x  = clamp(lab.x, 0.0, 1.0);
    vec3 c = fromLab(lab);
    if (there(c)) return clamp(c, 0.0, 1.0);
    float low = 0.0, high = 1.0;
    for (int i = 0; i < 7; i++) {
        float mid = 0.5 * (low + high);
        if (there(fromLab(vec3(lab.x, lab.yz * mid)))) low = mid; else high = mid;
    }
    return clamp(fromLab(vec3(lab.x, lab.yz * low)), 0.0, 1.0);
}
// At least this contrast against a ground of luminance `on`, brighter than it (`up`) or darker
vec3 stand(vec3 lab, float on, float ratio, bool up) {
    float to = up ? min(ratio * (on + 0.05) - 0.05, 1.0) : max((on + 0.05) / ratio - 0.05, 0.0);
    vec3  c  = shown(lab);
    for (int i = 0; i < 4; i++) {
        float y = lum(c);
        if (up ? y >= to : y <= to) return c;
        lab.x *= pow((to * (up ? 1.012 : 0.985) + 1e-5) / max(y, 1e-5), 1.0 / 3.0);
        c = shown(lab);
    }
    float y = lum(c);
    return up && y < to ? mix(c, vec3(1.0), (to - y) / max(1.0 - y, 1e-4)) : c;
}
vec2 capped(vec2 ab, float cap) {
    float c = length(ab);
    return c > 1e-5 ? ab * (cap * tanh(c / cap) / c) : ab;
}

vec3 wall(vec2 at, float level) {
    at = abs(at); at = frame - 1.0 - abs(frame - 1.0 - at);     // (a mirror at the borders of the screen)
    return decode(textureLod(wallTex, at / frame, level).rgb);
}
// Without the squares of a small mip level
vec3 smoothWall(vec2 at, float level) {
    float r = 0.35 * exp2(level);
    return 0.25 * (wall(at + vec2(r, 0.4 * r), level) + wall(at + vec2(-0.4 * r, r), level) + wall(at - vec2(r, 0.4 * r), level) + wall(at - vec2(-0.4 * r, r), level));
}

#ifdef RANGE

// Two texels. How dark and how bright the wallpaper is (OKLab L, without the outermost), and its
// hue, for ink where it has none: the one most of it has, not the mean, red and green would make olive. a and b per L
const int W = 32, H = 18;
vec3 spot(int i) {
    float level = log2(max(frame.x / float(W), 1.0));
    return toLab(wall((vec2(float(i % W), float(i / W)) + 0.5) / vec2(float(W), float(H)) * frame, level));
}

void main() {
    if (gl_FragCoord.x > 1.0) {
        vec3 bins[12];
        for (int i = 0; i < 12; i++) bins[i] = vec3(0.0);
        for (int i = 0; i < W * H; i++) {
            vec3  c  = spot(i);
            vec2  ab = c.yz / max(c.x, 0.1);
            ab.y     = min(ab.y, 0.3 * abs(ab.x));
            float much = length(ab), w = much * (0.1 + c.x);
            bins[int((atan(ab.y, ab.x) / 6.2832 + 1.0) * 12.0) % 12] += w * vec3(ab, 1.0);
        }
        vec3 best = vec3(0.0);
        for (int i = 0; i < 12; i++) {
            vec3 all = bins[(i + 11) % 12] + bins[i] + bins[(i + 1) % 12];
            if (all.z > best.z) best = all;
        }
        vec2  to = best.xy / max(best.z, 1e-6);
        float c  = max(length(to), 1e-4);
        fragColor = vec4(best.z < 1.0 ? vec2(-0.03, -0.12) : to * clamp(c, 0.20, 0.34) / c, 0.0, 1.0);
        return;
    }
    // The tones that 4 % and 96 % of it stay under
    vec2 low = vec2(0.0), high = vec2(1.0);
    float tones[W * H];
    for (int i = 0; i < W * H; i++) tones[i] = spot(i).x;
    for (int turn = 0; turn < 9; turn++) {
        vec2 mid = 0.5 * (low + high), under = vec2(0.0);
        for (int i = 0; i < W * H; i++) under += vec2(lessThan(vec2(tones[i]), mid));
        bvec2 more = lessThan(under / float(W * H), vec2(0.04, 0.96));
        low = mix(low, mid, vec2(more)); high = mix(mid, high, vec2(more));
    }
    fragColor = vec4(low, 0.0, 1.0);
}

#else

uniform sampler2D rangeTex;

#ifdef SMALL

// An eighth of the screen, one of three. 0: the wall, 1: a calmer one (`thinness`), both in linear light.
// 2: the light for the type, its tone 0 to 1, its hue as a and b per L, and the tone of all around
uniform int which;

// ---- the wall, the numbers to turn ----
const float SOFT = 1.0 / 96.0, CALM = 1.0 / 24.0;              // how far out of focus: sigma, of the width of the screen
const vec2  TONE_DARK = vec2(0.13, 0.225), TONE_LIGHT = vec2(0.83, 0.955); // from its dark to its bright parts, gamma

// A true gauss: the squares of a mip level and a blur that is a box are both seen in an area this large
vec3 soft(vec2 at, float sigma) {
    vec3  sum = vec3(0.0);
    float weight = 0.0, apart = 0.75 * sigma, level = log2(max(0.6 * apart, 1.0));
    for (int i = 0; i < 49; i++) {
        vec2  to = vec2(float(i % 7 - 3), float(i / 7 - 3));
        float w  = exp(-0.28 * dot(to, to));
        sum += w * wall(at + to * apart, level); weight += w;
    }
    return sum / weight;
}

// Back into the cube along its own gray, so that no color clips to another hue
vec3 fit(vec3 c, float y) {
    vec3  d = c - y;
    float over = max(max(d.r, max(d.g, d.b)) / max(1.0 - y, 1e-3), -min(d.r, min(d.g, d.b)) / max(y, 1e-3));
    return y + d / max(over, 1.0);
}

// The picture at another tone: every color keeps its hue, and is as strong as it was for its tone
vec3 walled(vec2 at, float sigma, vec2 range, float span) {
    vec3  seen = mix(soft(at, sigma), wall(0.5 * frame, 20.0), 0.08);
    float x    = clamp((toLab(seen).x - range.x) / span, 0.0, 1.0);
    vec2  to   = light > 0.5 ? TONE_LIGHT : TONE_DARK;
    float tone = mix(to.x, to.y, x);
    const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);
    vec3  c    = toGamma(seen), all = toGamma(wall(0.5 * frame, 20.0));
    float y    = dot(c, LUMA), ya = max(dot(all, LUMA), 0.02);
    vec3  own  = c - y, lean = all - ya;
    // Dimmed, a white cloud would turn to mud: on a picture that has a color, what has none of its own takes that
    float much = (max(own.r, max(own.g, own.b)) - min(own.r, min(own.g, own.b))) / max(y, 0.05);
    float has  = (max(lean.r, max(lean.g, lean.b)) - min(lean.r, min(lean.g, lean.b))) / ya;
    own = mix(own, lean * y / ya, 0.75 * smoothstep(0.50, 0.10, much) * smoothstep(0.35, 0.80, has));
    // A dark red is heavy long before a dark blue is
    own *= 1.0 - 0.34 * smoothstep(0.35, 0.80, (c.r - max(c.g, c.b)) / max(c.r, 0.05));
    return toLinear(fit(tone + own * (light > 0.5 ? 0.42 : min(1.15 * tone / max(y, 0.06), 1.45)), tone));
}

void main() {
    vec2  at    = v_texcoord * frame;
    vec2  range = texelFetch(rangeTex, ivec2(0), 0).xy;
    float span  = max(range.y - range.x, 0.15);
    if (which == 2) {
        float wide = toLab(smoothWall(at, 7.5)).x, near = toLab(smoothWall(at, 3.6)).x;
        // (the eye sees light and dark much finer than hue)
        vec3  far  = toLab(mix(smoothWall(at, 6.0), smoothWall(at, 7.3), 0.5));
        float x    = 0.5 + 0.8 * ((wide - range.x) / span - 0.5) + 1.8 * (near - wide) / span;
        x = x < 0.15 ? 0.15 * exp((x - 0.15) / 0.15) : x > 0.85 ? 1.0 - 0.15 * exp((0.85 - x) / 0.15) : x;
        // (what is nearly black has a hue by chance)
        vec2  hue  = far.yz / max(far.x, 0.05) * smoothstep(0.03, 0.16, far.x);
        fragColor  = vec4(x, hue, wide);
        return;
    }
    fragColor = vec4(walled(at, (which == 0 ? SOFT : CALM) * frame.x, range, span), 1.0);
}

#else

uniform sampler2D tex;         // the material
uniform sampler2D thinTex, calmTex, lookTex;
uniform vec2  sizePx, origin;  // the window, framebuffer px
uniform vec2  texPx, stretch;  // its buffer, and how many px of it go into one of the framebuffer
uniform float scale;
uniform float radius, power;   // its corner
uniform float fade;            // how much of it is there
uniform bool  plain;           // no wallpaper to be had: the colors as they are
uniform float quiet;           // 1: it does not have the focus
uniform float strength;        // how much of the picture the type carries
uniform float thinness;        // how much of it the wall lets through
uniform vec3  text;            // the default color, as the terminal has it: what a gray is measured by

layout(location = 1) out vec4 fragCopy;   // for screen sharing: always gamma encoded

float hash(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

// The light of a ground in linear, `pane` is the wall there: a color, reverse video, the selection, a gray, the cursor, what was searched for
vec3 lit(int ground, vec3 tint, float x, vec2 own, vec3 pane) {
    float c  = max(length(tint.yz), 1e-4);
    vec2  h  = tint.yz / c;
    bool  up = light < 0.5;
    if (ground == 2) return shown(up ? vec3(mix(0.76, 0.985, x), capped(own * 1.2, 0.10)) : vec3(mix(0.26, 0.46, x), capped(own * 0.8, 0.09)));
    if (ground == 4) {
        // A gray has nothing to say but that it is there: the same wall, one step of light further
        vec3 l = toLab(pane);
        return shown(up ? vec3(l.x + 0.085, l.yz * 1.25) : vec3(l.x - 0.065, l.yz * 1.3));
    }
    if (ground == 5) return shown(vec3(up ? mix(0.76, 0.95, x) : mix(0.32, 0.50, x), h * min(c, 0.12)));
    if (ground == 7) return shown(up ? vec3(mix(0.76, 0.88, x), h * clamp(c, 0.11, 0.15)) : vec3(mix(0.72, 0.84, x), h * clamp(c, 0.12, 0.16)));
    if (ground == 3) return shown(up ? vec3(mix(0.36, 0.52, x), h * clamp(c * 0.8, 0.045, 0.095)) : vec3(mix(0.76, 0.88, x), h * clamp(c * 0.6, 0.045, 0.085)));
    return shown(up ? vec3(mix(0.33, 0.47, x), h * clamp(c * 0.85, 0.05, 0.115)) : vec3(mix(0.80, 0.90, x), h * clamp(c * 0.6, 0.045, 0.09)));
}

// Plain type, in Lab: `l` is what the picture is there, `over`: brighter than its ground
vec3 type(vec3 l, bool over, float much) {
    // (what has a color keeps it in the light: only a cloud is white)
    if (!over) {
        // (what has no color would be gray ink on a pale page)
        vec2 all = texelFetch(rangeTex, ivec2(1, 0), 0).xy;
        l.yz = mix(all * 0.55, l.yz, smoothstep(0.02, 0.10, length(l.yz)));
    }
    float most = (over ? 0.13 : 0.12) * much, is = length(l.yz);
    float top  = mix(0.99, 0.91, min(much, 1.0) * smoothstep(0.03, 0.18, is));
    // (rosy type beside a red that means something: there it is paler)
    most *= 1.0 - 0.40 * smoothstep(0.75, 0.97, dot(l.yz / max(is, 1e-4), vec2(0.94, 0.34)));
    return vec3(over ? mix(mix(0.84, 0.77, min(much, 1.2)), top, l.x) : mix(0.24, mix(0.41, 0.48, min(much, 1.2)), l.x), capped(l.yz * (over ? 1.3 : 1.15) * much, max(most, 1e-4)));
}

void main() {
    vec2  px    = v_texcoord * sizePx, at = px + origin;
    vec2  size  = max(radius, 0.001) + vec2(0.0), q = abs(px - 0.5 * sizePx) - 0.5 * sizePx + size;
    float out1  = radius > 0.0 && min(q.x, q.y) > 0.0 ? pow(pow(q.x, power) + pow(q.y, power), 1.0 / power) - radius : max(q.x, q.y) - size.x;
    float inside = clamp(0.5 - out1, 0.0, 1.0);
    if (inside <= 0.0) { fragColor = fragCopy = vec4(0.0); return; }

    vec2  uv   = at / frame;
    bool  up   = light < 0.5;       // type is brighter than the wall
    vec3  pane = plain ? toLinear(up ? vec3(0.09, 0.10, 0.11) : vec3(0.93)) : mix(texture(calmTex, uv).rgb, texture(thinTex, uv).rgb, thinness);
    // (white type stands 9 : 1 on it, a red one still 4.5 : 1)
    if (plain) {} else if (up) pane *= min(1.0, 0.037 / max(lum(pane), 1e-4)) * (1.0 - 0.22 * quiet);
    else    pane  = mix(pane, vec3(lum(pane)), 0.35 * quiet);
    vec3  col  = pane;

    ivec2 p  = ivec2(px * stretch);
    if (p.x < int(texPx.x) && p.y < int(texPx.y)) {
        uvec4 both  = uvec4(texelFetch(tex, p, 0) * 65535.0 + 0.5);
        vec4  kind  = vec4(both >> 8) / 255.0;
        vec3  under = vec3(both.rgb & 255u) / 255.0;
        int   made  = int(both.a & 255u), what = made & 3, ground = made >> 5;
        float t     = kind.a;
        if (plain) {
            if (ground != 0 && ground != 6) col = toLinear(under);
            col = toLinear(mix(toGamma(col), kind.rgb, t));
        } else if (made != 0 || t > 0.0) {
            vec4  look = texture(lookTex, uv);
            float much = clamp(strength, 0.0, 2.0), x = clamp(0.62 + (look.x - 0.62) * min(0.4 + 0.6 * much, 1.25), 0.0, 1.0);
            vec3  sharp = vec3(x, look.yz);
            bool  area = ground != 6 && (made & 16) != 0;
            if (area || ground == 2) {
                // Large enough for the picture itself
                vec2  range = texelFetch(rangeTex, ivec2(0), 0).xy;
                vec3  seen  = toLab(wall(at, 2.4));
                float s     = 0.5 + 0.8 * ((look.w - range.x) / max(range.y - range.x, 0.15) - 0.5) + 2.2 * (seen.x - look.w) / max(range.y - range.x, 0.15);
                sharp = vec3(clamp(s, 0.02, 0.98), seen.yz / max(seen.x, 0.05) * smoothstep(0.03, 0.16, seen.x));
            }
            vec3 mine = toLab(toLinear(kind.rgb));
            if (ground == 6) {
                // The rounded end of a ground, over the bare pane
                int over = made & 7;
                col = toLinear(mix(toGamma(pane), toGamma(lit(over == 0 ? 7 : over, mine, x, look.yz, pane)), t));
                t   = 0.0;
            } else if (ground != 0) col = lit(ground, toLab(toLinear(under)), ground == 2 ? sharp.x : x, ground == 2 ? sharp.yz : look.yz, pane);

            if (t > 0.0) {
                float on     = lum(col);
                bool  dim    = (made & 4) != 0, bold = (made & 8) != 0, over = on < 0.18;   // brighter than its ground
                vec3  c;
                if (what == 2) c = toLinear(kind.rgb);
                else if (ground == 2 || ground == 5 || ground == 7) {
                    // The wall, cut out of the opening
                    c = up || ground == 7 ? shown(vec3(0.17, capped(look.yz * 0.17, 0.03))) : vec3(0.98);
                    c = stand(toLab(c), on, 7.3, !up && ground != 7);
                } else if (what != 1) {
                    // How far a gray is from the ground to the default color
                    float full = up ? lum(toLinear(kind.rgb)) / max(lum(toLinear(text)), 0.05) : (1.0 - mine.x) / max(1.0 - toLab(toLinear(text)).x, 0.05);
                    float far  = min(full, dim ? 0.62 : 1.0);
                    vec3  l    = area ? sharp : vec3(x, look.yz);
                    vec3  lab;
                    if (area) {
                        lab = over ? vec3(mix(0.60, 0.97, l.x), capped(l.yz * 1.1, 0.14)) : vec3(mix(0.40, 0.74, l.x), capped(l.yz * 1.3, 0.15));
                        if (what == 3) lab = over ? vec3(mix(0.36, 0.50, l.x), lab.yz * 0.55) : vec3(mix(0.76, 0.85, l.x), lab.yz * 0.45);
                        else if (full < 0.5) lab.x = mix(over ? 0.34 : 0.86, lab.x, 2.0 * full);
                    } else {
                        lab = type(l, over, much);
                        if (bold) lab.x += over ? 0.02 : -0.04;
                        lab.x  = mix(over ? 0.60 : 0.55, lab.x, smoothstep(0.0, 0.95, far));
                    }
                    c = stand(lab, on, what == 3 ? 1.6 : area ? mix(1.3, over ? 3.2 : 2.1, smoothstep(0.0, 0.5, full)) : mix(4.75, over ? 7.6 : 8.7, smoothstep(0.55, 0.9, far)), over);
                } else {
                    // The hue is the palette's, light and dark are the picture's
                    vec3  l  = area ? sharp : vec3(x, look.yz);
                    float c0 = max(length(mine.yz), 1e-4), swing = min(much, 1.0) * (over ? (area ? 0.36 : 0.13) : (area ? 0.30 : 0.13));
                    vec3  lab;
                    lab.x  = (over ? clamp(mine.x, 0.69, 0.77) : area ? clamp(mine.x + 0.16, 0.62, 0.72) : clamp(mine.x, 0.45, 0.53)) + (l.x - 0.5) * swing;
                    vec2 h = normalize(mine.yz / c0 + mix(0.05, 0.03, light) * l.yz / (length(l.yz) + 0.08));
                    lab.yz = h * clamp(c0 * 1.3, 0.145 * smoothstep(0.02, 0.07, c0), 0.21) * mix(1.1, area ? (over ? 0.75 : 0.95) : 1.0, smoothstep(0.55, 1.0, l.x));
                    if (!area) {
                        // (a color the picture has as well steps back from the type beside it)
                        float beside = 1.0 - smoothstep(0.075, 0.135, length(lab - type(l, over, much)));
                        lab = vec3(lab.x + (over ? -0.08 : 0.0) * beside, lab.yz * (1.0 + 0.30 * beside));
                    }
                    if (dim) lab.x += over ? -0.08 : 0.06, lab.yz *= 0.85;
                    c = stand(lab, on, area ? (over ? 3.2 : 2.1) : dim ? 4.75 : mix(4.95, 5.4, light), over);
                }
                // (light type on dark looks thinner than it is)
                t = pow(t, what == 2 ? 1.0 / 1.2 : (over ? 1.0 / 1.2 : 1.0 / 1.32) * (what == 1 && !area ? 0.84 : 1.0));
                col = toLinear(mix(toGamma(col), toGamma(c), t * (1.0 - 0.07 * quiet * float(!area))));
            }
        }
    }

    // One hairline along the edge, bright where the light comes from
    vec3  done  = toGamma(col);
    float edge  = clamp(1.0 + (out1 + 0.5) / max(1.1 * scale, 1.0), 0.0, 1.0);
    if (edge > 0.0 && any(lessThan(sizePx, frame - 1.0))) {     // (none in fullscreen)
        vec2  away = (px - 0.5 * sizePx) / (0.5 * sizePx), way = abs(away.x) > abs(away.y) ? vec2(sign(away.x), 0.0) : vec2(0.0, sign(away.y));
        float high = 0.5 + 0.5 * dot(q.x > 0.0 && q.y > 0.0 ? normalize(q) * sign(away) : way, vec2(-0.25, -0.95));
        done = mix(done, vec3(1.0), edge * mix(mix(0.09, 0.50, high * high), mix(0.25, 0.85, high), light) * (1.0 - 0.25 * quiet));
    }
    done = clamp(done + (hash(gl_FragCoord.xy) - 0.5) / 255.0, 0.0, 1.0);
    float whole = inside * fade;
    fragCopy  = vec4(done * whole, whole);
    fragColor = vec4(encode(done) * whole, whole);
}

#endif
#endif
