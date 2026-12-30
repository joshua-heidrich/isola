#version 300 es
precision highp float;

// A terminal in milk glass: the window is one pane, its type a window to the wallpaper.
//
// Nothing in the terminal helps, so everything is read off what it draws. Its ground is one
// color at one opacity (`ground`, from a corner of the window: the padding is always bare).
// Over it a glyph of coverage t gives alpha = t + (1-t) A, hence t, and with t its color:
//   the default color   clear glass: the two light colors the wallpaper is made of, in one
//                       slow run over the window, so a line stays one line
//   a color             dyed glass. Its hue and its lightness stay, only a hint of the
//                       wallpaper is in it: red has to say what red says
//   grays               the clear glass again, as much weaker as they are darker
//   opaque areas        stay as they are: a picture, the cursor, the page of a program that
//                       paints its own. In front of an opaque ground there is no telling what
//                       is type and what is not, unless the ground is known: the colors in
//                       `dyes` (the selection, the colors of the palette) become dyed glass.
//                       Areas in the default color itself (figures of block characters, reverse
//                       video) are large enough to show the picture

uniform float white;         // linear framebuffers (HDR): the value of SDR white. 0: gamma encoded
uniform float light;         // the scheme
uniform vec2  frame;         // the framebuffer, px

in vec2 v_texcoord;
layout(location = 0) out vec4 fragColor;
layout(location = 1) out vec4 fragCopy;   // for screen sharing: always gamma encoded

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

vec3  decode(vec3 c) { return white > 0.0 ? pow(max(c, 0.0) / white, vec3(1.0 / 2.2)) : c; }
vec3  encode(vec3 c) { return white > 0.0 ? pow(max(c, 0.0), vec3(2.2)) * white : c; }
float peak(vec3 c) { return max(c.r, max(c.g, c.b)); }
float lum(vec3 c) { return dot(pow(max(c, 0.0), vec3(2.2)), LUMA); }

// Back into the cube along its own gray, so a color never clips to another hue
vec3 fit(vec3 c) {
    float y = clamp(dot(c, LUMA), 0.0, 1.0);
    vec3  d = c - y;
    float over = max(peak(d) / max(1.0 - y, 1e-3), peak(-d) / max(y, 1e-3));
    return y + d / max(over, 1.0);
}

#ifdef TONE

// Once for a wallpaper, at an eighth of the screen: the pane, and in alpha its luminance.
// One broad glow where the picture has its light. A page that is read for hours: a good deal
// darker (in light: brighter) than an island, and one light all over the screen, whatever
// window lies in it
uniform sampler2D wallDeep;
uniform sampler2D lightTex;
uniform vec4 wallMap;        // framebuffer px -> its UV: offset, scale

vec3 behind(vec2 p) {
    p = abs(p); p = frame - 1.0 - abs(frame - 1.0 - p);    // (mirrored: a border would weigh too much)
    return min(decode(texture(wallDeep, p * wallMap.zw + wallMap.xy).rgb), 1.0);
}

void main() {
    vec2  at   = v_texcoord * frame;
    vec3  mean = texelFetch(lightTex, ivec2(1, 0), 0).rgb, wide = vec3(0.0), sky = vec3(0.0);
    float sum  = 0.0;
    vec2  reach = vec2(0.075, 0.10);
    for (int i = 0; i < 49; i++) {
        vec2  to = vec2(float(i % 7 - 3), float(i / 7 - 3));
        float w  = exp(-0.16 * dot(to, to));
        wide += w * behind(at + to * reach * frame); sum += w;
    }
    wide /= sum;
    float ym = dot(mean, LUMA);
    wide = mix(wide, mean, mix(0.12, 0.35, light));
    float y   = dot(wide, LUMA), glow = (y - ym) / (abs(y - ym) + 0.09);   // -1 .. 1
    vec3  own = (wide - y) / max(y, 0.10);
    own *= min(1.0, mix(1.0, 0.42, light) / max(peak(own) + peak(-own), 1e-3));
    if (light < 0.5) {
        // A dark yellow is olive or brown: the coolest light there is gives the hue, wherever
        // it shines, and the warm one only leans it
        float all = 0.0;
        for (int i = 0; i < 30; i++) {
            vec3  c = behind(vec2(0.08 + 0.168 * float(i % 6), 0.08 + 0.21 * float(i / 6)) * frame);
            float h = max(dot(c, LUMA), 0.06), w = 0.02 + max(c.b - 0.55 * c.r - 0.35 * c.g, 0.0) / h;
            sky += w * c / h; all += w;
        }
        sky /= all;
        float ys = dot(sky, LUMA);
        vec3  up = (sky - ys) / max(ys, 0.10);
        float much = peak(up) + peak(-up), full = smoothstep(0.02, 0.20, much);
        up *= min(1.0, 1.0 / max(much, 1e-3));
        own = 0.80 * up + 0.27 * own;
        // (two hues that face each other make a gray)
        much = peak(own) + peak(-own);
        own *= max(1.0, 0.75 * full / max(much, 1e-3));
        own.g = min(own.g, max(max(own.r, own.b) - 0.30 * abs(own.r - own.b), up.g));
        own -= dot(own, LUMA);
    }
    float tone = light > 0.5 ? 0.875 + 0.030 * ym + 0.065 * glow : 0.145 + 0.050 * ym + 0.085 * glow;
    vec3  pane = fit(tone + own * tone * mix(0.92, 0.40, light));
    // (white type stands 9 : 1 on it, and a red one still 4.5 : 1)
    if (light < 0.5) pane *= pow(min(1.0, 0.041 / max(lum(pane), 1e-4)), 1.0 / 2.2);
    fragColor = vec4(pane, lum(pane));
}

#else

uniform sampler2D tex;       // the window, as the terminal painted it
uniform sampler2D paneTex;
uniform sampler2D wallTex;   // the wallpaper in focus, with its mipmaps
uniform vec2  sizePx, origin; // the window, framebuffer px
uniform vec2  texPx;         // its picture ...
uniform vec2  stretch;       // ... and how many of its px go into one of the framebuffer. 1: the usual case
uniform float scale;
uniform float radius, power; // its corner
uniform float fade;          // how much of it is there
uniform float quiet;         // 1: it does not have the focus
uniform vec3  code;          // the default color of its type (scripts/lib.sh, terminal_ink)
uniform vec3  dyes[16], dyesTo[16];  // grounds of cells which are glass, and in which color
uniform int   dyeCount;

flat in vec4 ground;         // the terminal's own: premultiplied (Terminal.cpp)
flat in vec3 one, two;       // the two colors in its type

float hash(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

// At least this contrast against a ground of luminance `on`. (Squares for the curve of the
// screen: a letter costs no more than its ground. What they lack is in the limit)
vec3 stand(vec3 c, float on, float ratio) {
    vec3  l = c * c;
    float y = dot(l, LUMA);
    if (light > 0.5) {
        float most = pow(max((on + 0.05) / ratio - 0.05, 1e-4), 1.0 / 1.1);
        return y > most ? sqrt(l * (most / y)) : c;
    }
    float least = pow(clamp(ratio * (on + 0.05) - 0.05, 0.0, 1.0), 1.0 / 1.1);
    return y < least ? sqrt(mix(l, vec3(1.0), (least - y) / max(1.0 - y, 1e-4))) : c;
}

vec4 cell(ivec2 p) {
    return p.x < 0 || p.y < 0 || p.x >= int(texPx.x) || p.y >= int(texPx.y) ? ground : texelFetch(tex, p, 0);
}

bool coded(vec4 c) { return c.a > 0.985 && peak(abs(c.rgb - code)) < 0.006; }

const int CODE = 16;     // the default color: reverse video, or a figure of blocks
int known(vec4 c) {
    if (coded(c)) return CODE;
    if (c.a > 0.985)
        for (int i = 0; i < dyeCount; i++)
            if (peak(abs(c.rgb - dyes[i])) < 0.003) return i;
    return -1;
}

// How far from here to the end of an area, px, up to 16
float ends(ivec2 p, ivec2 way) {
    int to = 0;
    for (int by = 8; by > 0; by /= 2)
        if (cell(p + way * (to + by)).a > 0.985) to += by;
    return float(to) + 0.5;
}


void main() {
    vec2 px = v_texcoord * sizePx, at = px + origin;
    vec2 size = max(radius, 0.001) + vec2(0.0), q = abs(px - 0.5 * sizePx) - 0.5 * sizePx + size;
    float out1 = radius > 0.0 && min(q.x, q.y) > 0.0 ? pow(pow(q.x, power) + pow(q.y, power), 1.0 / power) - radius : max(q.x, q.y) - size.x;
    float inside = clamp(0.5 - out1, 0.0, 1.0);
    if (inside <= 0.0) { fragColor = fragCopy = vec4(0.0); return; }

    vec2 uv   = at / frame;
    vec4 calm = texture(paneTex, uv);
    // (without the focus: a little less light behind it. Its type stays as clear as it is)
    vec3 pane = calm.rgb * (1.0 - mix(0.16, 0.035, light) * quiet), col = pane;
    bool even = abs(stretch.x - 1.0) + abs(stretch.y - 1.0) < 0.002;
    ivec2 p   = ivec2(px * stretch);
    vec4 d    = even ? cell(p) : any(greaterThan(px * stretch, texPx)) ? ground : texture(tex, px * stretch / texPx);

    if (d.a > ground.a + 0.007 || peak(abs(d.rgb - ground.rgb)) > 0.007) {
        float t = clamp((d.a - ground.a) / (1.0 - ground.a), 0.0, 1.0);
        vec3  c = t > 0.02 ? clamp((d.rgb - ground.rgb * (1.0 - t)) / t, 0.0, 1.0) : d.rgb;
        // An area, or a stroke? A stroke has the ground of the window close by. And at the rim of
        // an area one quarter around it is all solid
        bool area = false;
        vec4 e, w, n, o, ne, nw, se, sw, near[8];
        if (d.a > 0.985) {
            int  r = int(3.2 * scale + 0.5), s = int(2.3 * scale + 0.5);
            e = cell(p + ivec2(r, 0)), w = cell(p - ivec2(r, 0)), n = cell(p - ivec2(0, r)), o = cell(p + ivec2(0, r));
            ne = cell(p + ivec2(s, -s)), nw = cell(p - ivec2(s)), se = cell(p + ivec2(s)), sw = cell(p + ivec2(-s, s));
            near = vec4[8](e, w, n, o, ne, nw, se, sw);
            area = min(min(min(e.a, w.a), min(n.a, o.a)), min(min(ne.a, nw.a), min(se.a, sw.a))) > 0.985;
            area = area || min(min(e.a, n.a), ne.a) > 0.985 || min(min(w.a, n.a), nw.a) > 0.985 ||
                min(min(e.a, o.a), se.a) > 0.985 || min(min(w.a, o.a), sw.a) > 0.985;
            // (a bullet is solid as well, but no larger than a letter: it is type)
            int l = int(9.6 * scale + 0.5);
            area = area && (min(cell(p + ivec2(0, l)).a, cell(p + ivec2(0, l / 2)).a) > 0.985 || min(cell(p - ivec2(0, l)).a, cell(p - ivec2(0, l / 2)).a) > 0.985 ||
                min(cell(p + ivec2(l, 0)).a, cell(p + ivec2(l / 2, 0)).a) > 0.985 || min(cell(p - ivec2(l, 0)).a, cell(p - ivec2(l / 2, 0)).a) > 0.985);
        }
        float on = calm.a, y = dot(c, LUMA), chroma = peak(c) - min(c.r, min(c.g, c.b));
        float way = (px.x + 0.45 * px.y) / (min(sizePx.x, 1250.0 * scale));
        vec3  ink = mix(one, two, 0.5 - 0.5 * cos(3.14159 * way));
        // Which of the grounds that are known it stands on: the one most of the pixels around have.
        // (the color of a letter may be one of them as well, but a letter is thin)
        int which = -1;
        if (area && dot(abs(e.rgb - w.rgb) + abs(n.rgb - o.rgb) + abs(d.rgb - e.rgb) + abs(ne.rgb - sw.rgb), vec3(1.0)) < 0.004) which = known(d);
        else if (area) {
            int ids[17], best = 3;     // (fewer are letters of the next line)
            ivec2 far[8] = ivec2[8](ivec2(7, 3), ivec2(-7, 3), ivec2(7, -3), ivec2(-7, -3), ivec2(3, 7), ivec2(-3, 7), ivec2(3, -7), ivec2(-3, -7));
            for (int i = 0; i < 8; i++) { ids[i] = known(near[i]); ids[8 + i] = known(cell(p + far[i])); }
            ids[16] = known(d);
            for (int i = 0; i < 17; i++) {
                int many = 0;
                for (int k = 0; k < 17; k++) many += ids[k] == ids[i] ? (ids[i] == 0 ? 2 : 1) : 0;    // (the selection comes first in the list, and is over all of it)
                if (ids[i] >= 0 && many > best) { best = many; which = ids[i]; }
            }
        }
        // Reverse video: the page's own ground written on the default color
        float held = which != CODE ? -1.0 : coded(d) || chroma > 0.06 ? 1.0 : clamp(light > 0.5 ? (1.0 - y) / (1.0 - dot(code, LUMA)) : y / dot(code, LUMA), 0.0, 1.0);
        if (area && held < 0.0) {
            col = c;
            // A cell with a known ground
            float up = 0.0, down = 0.0;
            if (which >= 0) { up = ends(p, ivec2(0, -1)); down = ends(p, ivec2(0, 1)); }
            // (as tall as a line. Lower, it is a bar of squares, and those are type)
            if (up + down > 12.0 * scale) {
                vec3 from = dyes[which], to = dyesTo[which], front = d.rgb;
                for (int i = 0; i < 9; i++) {
                    vec4 next = cell(p + ivec2(i % 3 - 1, i / 3 - 1));
                    if (next.a > 0.985 && distance(next.rgb, from) > distance(front, from)) front = next.rgb;
                }
                vec3  off   = front - from;
                float share = clamp(dot(d.rgb - from, off) / max(dot(off, off), 1e-4), 0.0, 1.0) * smoothstep(0.02, 0.06, length(off));
                // The dye at full strength in it, the milk shows through
                float rich  = peak(to) - min(to.r, min(to.g, to.b));
                to /= max(peak(to), 0.05) * mix(1.09, 1.0, light);
                vec3 glass  = mix(pane, to, mix(0.42, mix(0.70, 0.38, smoothstep(0.25, 0.6, rich)), light));
                // (orange over blue is no brown: the hue is the dye's own)
                float yg = dot(glass, LUMA), yt = dot(to, LUMA);
                glass  = fit(mix(glass, yg * (1.0 + 0.85 * (to - yt) / max(yt, 0.2)), 0.7));
                glass *= pow(min(1.0, mix(0.105, 1.0, light) / max(lum(glass), 1e-4)), 1.0 / 2.2);
                float under = lum(glass), full = peak(front) - min(front.r, min(front.g, front.b));
                vec3  type  = stand(mix(light > 0.5 ? ink * 0.8 : mix(ink, vec3(1.0), 0.3), front, smoothstep(0.08, 0.20, full)), under, 4.7);
                col = mix(glass, type, share);
                // Its outer corners are round
                float round = 5.0 * scale;
                float x = min(ends(p, ivec2(1, 0)), ends(p, ivec2(-1, 0))), h = min(up, down);
                if (max(x, h) < round) col = mix(col, pane, clamp(length(round - vec2(x, h)) - round + 0.5, 0.0, 1.0));
            }
        }
        else if (area) {
            // Large enough for the picture, all its tones moved to where they can be read
            vec3  seen = min(decode(textureLod(wallTex, uv, 3.2).rgb), 1.0), far = min(decode(textureLod(wallTex, uv, 6.5).rgb), 1.0);
            float ys   = dot(seen, LUMA), yf = dot(far, LUMA), tone = clamp(0.5 + 1.5 * (ys - yf) + 0.6 * (ys - 0.45), 0.0, 1.0);
            vec3  hue  = (seen - ys) / max(ys, 0.12);
            hue *= min(1.0, 0.9 / max(peak(hue) + peak(-hue), 1e-3));
            // (a gray cloud takes on what the light around it has)
            float bare = smoothstep(0.35, 0.05, peak(hue) + peak(-hue));
            float to   = light > 0.5 ? mix(0.10, 0.44, tone) : mix(0.62, 0.97, tone);
            col = stand(fit(to + hue * mix(0.42, 0.30, light) + mix(0.35, 0.80, bare) * (ink - dot(ink, LUMA))), on, 4.5);
            col = mix(pane * mix(0.45, 1.0, light), col, held);
        } else {
            float much   = light > 0.5 ? 1.0 - y : y;      // how far it steps out of the ground
            vec3  gray   = mix(pane, ink, much * (1.42 - 0.42 * much));
            // Dyed: its own color with a hint of the light that is there
            float air    = dot(ink, LUMA);
            vec3  stain  = fit(c * (light > 0.5 ? 1.0 + 1.6 * (air - 0.13) : 1.0 + 0.9 * (air - 0.93)) + (ink - air) * 0.14);
            vec3  type   = mix(gray, stain, smoothstep(0.05, 0.16, chroma));
            // What was meant to be read can be read. What was meant to be faint may stay so
            float bright = dot(c * c, LUMA), was = light > 0.5 ? 1.05 / (bright + 0.05) : (bright + 0.05) / 0.052;
            type = stand(type, on, mix(1.0, light > 0.5 ? 5.4 : 5.1, smoothstep(1.6, 3.0, was)));
            col  = mix(pane, type, t);
        }
    }

    // One hairline along the edge, bright where the light comes from
    float edge  = clamp(1.0 + (out1 + 0.5) / max(1.1 * scale, 1.0), 0.0, 1.0);
    if (edge > 0.0) {
        vec2  away = (px - 0.5 * sizePx) / (0.5 * sizePx), way = abs(away.x) > abs(away.y) ? vec2(sign(away.x), 0.0) : vec2(0.0, sign(away.y));
        float lit  = 0.5 + 0.5 * dot(q.x > 0.0 && q.y > 0.0 ? normalize(q) * sign(away) : way, vec2(-0.25, -0.95));
        col = mix(col, vec3(1.0), edge * mix(mix(0.09, 0.50, lit * lit), mix(0.25, 0.85, lit), light) * (1.0 - 0.25 * quiet));
    }
    col = clamp(col + (hash(gl_FragCoord.xy) - 0.5) / 255.0, 0.0, 1.0);
    float whole = inside * fade;
    fragCopy  = vec4(col * whole, whole);
    fragColor = vec4(encode(col) * whole, whole);
}

#endif
