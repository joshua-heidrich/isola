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

uniform float white, black;  // linear framebuffers (HDR): the values of SDR white and black. white 0: gamma encoded
uniform bool  pieces;        // see linearWhite (Kit.hpp)
uniform float light;         // the scheme
uniform vec2  frame;         // the framebuffer, px

in vec2 v_texcoord;
layout(location = 0) out vec4 fragColor;
layout(location = 1) out vec4 fragCopy;   // for screen sharing: always gamma encoded

const vec3 LUMA = vec3(0.2126, 0.7152, 0.0722);

// (dark tones are most of a pane: by the very curve Hyprland uses, or they turn to another hue)
vec3 decode(vec3 c) {
    if (white <= 0.0) return c;
    c = max(c - black, 0.0) / (white - black);
    return pieces ? mix(1.055 * pow(c, vec3(1.0 / 2.4)) - 0.055, c * 12.92, lessThan(c, vec3(0.0031308))) : pow(c, vec3(1.0 / 2.2));
}
vec3 encode(vec3 c) {
    if (white <= 0.0) return c;
    c = max(c, 0.0);
    return (pieces ? mix(pow((c + 0.055) / 1.055, vec3(2.4)), c / 12.92, lessThan(c, vec3(0.04045))) : pow(c, vec3(2.2))) * (white - black) + black;
}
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
    vec2  reach = vec2(0.10, 0.15);
    for (int i = 0; i < 49; i++) {
        vec2  to = vec2(float(i % 7 - 3), float(i / 7 - 3));
        float w  = exp(-0.16 * dot(to, to));
        wide += w * behind(at + to * reach * frame); sum += w;
    }
    wide /= sum;
    float ym = dot(mean, LUMA);
    wide = mix(wide, mean, mix(0.12, 0.35, light));
    float y   = dot(wide, LUMA), glow = (y - ym) / (abs(y - ym) + 0.15);   // -1 .. 1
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
    float tone = light > 0.5 ? 0.875 + 0.030 * ym + 0.065 * glow : (0.150 + 0.050 * ym) * (1.0 + glow * (glow > 0.0 ? 0.80 : 0.24));
    vec3  pane = fit(tone + own * tone * mix(0.92, 0.29, light));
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

const float SOLID = 0.955;     // the alpha from which on something is an area, or could be

vec4 cell(ivec2 p) {
    return p.x < 0 || p.y < 0 || p.x >= int(texPx.x) || p.y >= int(texPx.y) ? ground : texelFetch(tex, p, 0);
}

// Of the grounds of cells, those which are glass: 0 the selection, further ones the palette
const int FIGURE = 16, REVERSE = 17, GRAY = 18, TRACK = 19;
int known(vec4 c) {
    if (c.a < 0.985) return -1;
    if (peak(abs(c.rgb - code)) < 0.006) return FIGURE;
    for (int i = 0; i < dyeCount; i++)
        if (peak(abs(c.rgb - dyes[i])) < 0.003) return i;
    return peak(c.rgb) - min(c.r, min(c.g, c.b)) < 0.003 ? GRAY : -1;
}
// Reverse video has the default color for its ground, and so has a figure of blocks. But the one
// has something written on it, or is longer than any figure
bool written(ivec2 p) {
    for (int way = -1; way < 2; way += 2)
        for (int i = 1; ; i++) {
            if (i == 80) return true;
            vec4 c = cell(p + ivec2(way * i * 3, 0));
            if (c.a < SOLID) break;
            if (dot(abs(c.rgb - code), LUMA) > 0.35) return true;
        }
    return false;
}
bool same3(vec4 a, vec3 b) { return peak(abs(a.rgb - b)) < 0.003; }
bool same(vec4 a, vec4 b) { return peak(abs(a.rgb - b.rgb)) + abs(a.a - b.a) < 0.003; }

// Places around, two rings and the middle
ivec2 spot(int i) {
    float turn = 0.7854 * float(i) + (i < 9 ? 0.0 : 0.3927);
    return i == 0 ? ivec2(0) : ivec2(round((i < 9 ? 4.0 : 7.4) * vec2(cos(turn), sin(turn))));
}

// How far from here to the end of an area, px, up to `most`. (Steps that no gap between two lines fits into)
float ends(ivec2 p, ivec2 way, int most) {
    int to = 0;
    while (to < most && cell(p + way * (to + 3)).a > SOLID) to += 3;
    if (to < most) for (int i = 0; i < 2 && cell(p + way * (to + 1)).a > SOLID; i++) to++;
    return float(to) + 0.5;
}

// What the solid pixel d at p belongs to: whether it is part of an area at all, on which of the
// known grounds it stands (-1: none), the color of that one, and how far it reaches up and down
int find(ivec2 p, vec4 d, out bool area, out vec4 from, out float up, out float down) {
    // An area, or a stroke? A stroke has the ground of the window close by. And at the rim of
    // an area one quarter around it is all solid
    area = false;
    vec3 e, w, n, o;
    if (d.a > SOLID) {
        int  r = int(3.2 * scale + 0.5), s = int(2.3 * scale + 0.5);
        vec4 e4 = cell(p + ivec2(r, 0)), w4 = cell(p - ivec2(r, 0)), n4 = cell(p - ivec2(0, r)), o4 = cell(p + ivec2(0, r));
        e = e4.rgb; w = w4.rgb; n = n4.rgb; o = o4.rgb;
        bvec4 solid = greaterThan(vec4(e4.a, w4.a, n4.a, o4.a), vec4(SOLID));
        if ((solid.x || solid.y) && (solid.z || solid.w)) {
            area = solid.x && solid.z && cell(p + ivec2(s, -s)).a > SOLID || solid.y && solid.z && cell(p + ivec2(-s, -s)).a > SOLID ||
                solid.x && solid.w && cell(p + ivec2(s, s)).a > SOLID || solid.y && solid.w && cell(p + ivec2(-s, s)).a > SOLID;
            // (a bullet is solid as well, but no larger than a letter: it is type)
            int l = int(9.6 * scale + 0.5);
            area = area && (solid.w && min(cell(p + ivec2(0, l)).a, cell(p + ivec2(0, l / 2)).a) > SOLID || solid.z && min(cell(p - ivec2(0, l)).a, cell(p - ivec2(0, l / 2)).a) > SOLID ||
                solid.x && min(cell(p + ivec2(l, 0)).a, cell(p + ivec2(l / 2, 0)).a) > SOLID || solid.y && min(cell(p - ivec2(l, 0)).a, cell(p - ivec2(l / 2, 0)).a) > SOLID);
        }
    }
    // Which of the grounds that are known it stands on: the one most of the pixels around have.
    // (the color of a letter may be one of them as well, but a letter is thin)
    int which = -1;
    from = d;
    if (area) {
        // One quarter around in this very color: this is the ground. Else a vote decides, what
        // is left standing after it is counted
        int  s = int(2.3 * scale + 0.5);
        bool se = same3(d, e), sw = same3(d, w), sn = same3(d, n), so = same3(d, o);
        // (in the open: nothing but this color all around)
        bool open = se && sw && sn && so && same(d, cell(p + ivec2(2, 0))) && same(d, cell(p - ivec2(2, 0)));
        bool sure = open || se && sn && same(d, cell(p + ivec2(s, -s))) || sw && sn && same(d, cell(p + ivec2(-s, -s))) ||
            se && so && same(d, cell(p + ivec2(s, s))) || sw && so && same(d, cell(p + ivec2(-s, s)));
        // (between two lines there is no quarter: a strip will do, if it is thicker than a stroke)
        // (solid all the way: the legs of an m are as far apart as the points)
        if (!sure && se && sw && same(d, cell(p + ivec2(1, 0))) && same(d, cell(p - ivec2(1, 0))) && same(d, cell(p + ivec2(2, 0))) && same(d, cell(p - ivec2(2, 0)))) {
            int thick = 1;
            for (int i = 1; i < 4 && same(d, cell(p + ivec2(0, i))); i++) thick++;
            for (int i = 1; i < 4 && same(d, cell(p - ivec2(0, i))); i++) thick++;
            sure = thick > 4;
        }
        // (the heart of a bold letter is solid too, but a ground is as tall or as wide as a letter)
        int body = int(9.0 * scale);
        if (sure) which = known(d);
        if (!open && which > 0 && ends(p, ivec2(0, -1), body) + ends(p, ivec2(0, 1), body) < float(body) && ends(p, ivec2(-1, 0), body) + ends(p, ivec2(1, 0), body) < float(body)) { sure = false; which = -1; }
        if (!sure) {
            vec4 lost = vec4(-1.0);
            // (what wins but is hardly around is the next line: once more without it)
            for (int round = 0; round < 2 && which < 0; round++) {
                int lead = 0, many = 0, its = -2;
                from = d;
                for (int i = 0; i < 17; i++) {
                    vec4 c = i == 0 ? d : cell(p + spot(i));
                    bool as = its > -2 && same(c, from);
                    int  id = as ? its : known(c);
                    if (id < 0 || round > 0 && same(c, lost)) continue;
                    // (the soft edge of a gray letter is gray as well, but no two pixels of it are the same)
                    if (id == GRAY && (peak(abs(c.rgb - vec3(light))) < 0.02 || !same(c, cell(p + spot(i) + ivec2(0, 1))) || !same(c, cell(p + spot(i) + ivec2(1, 0))))) continue;
                    // (the selection, whose letters can be of any color. The default color is
                    // that of letters nearly always, and counts where there is no other)
                    int vote = id == 0 ? 7 : id == GRAY ? 2 : id == FIGURE ? 1 : 3;
                    lead += as ? vote : -vote;
                    if (lead < 0) { from = c; its = id; lead = -lead; }
                }
                if (its == -2) break;
                for (int i = 0; i < 17; i++) many += same(cell(p + spot(i)), from) ? 1 : 0;
                if (many > 3) which = its;
                lost = from;
            }
        }
    }
    up = down = 0.0;
    if (which >= 0) {
        int most = which < FIGURE ? int(12.0 * scale) : int(26.0 * scale);
        up = ends(p, ivec2(0, -1), most);
        // (of a color it is enough to know: as tall as a line, and is a corner near)
        down = ends(p, ivec2(0, 1), which < FIGURE && up > float(most) ? int(5.0 * scale) : most);
    }
    // (one line has its letters in its middle. In more of them one of three rows meets some)
    if (which == FIGURE && (up + down < 26.0 * scale ? written(ivec2(p.x, p.y + int(0.5 * (down - up)))) :
        written(p) || written(p + ivec2(0, int(6.4 * scale))) || written(p - ivec2(0, int(6.4 * scale))))) which = REVERSE;
    return which;
}

#ifdef MAP

// All this asks for dozens of pixels around, and the answer is the same for a whole cell: so it is
// looked for once in four by four. Red: 0 no area, 1 one that stays as it is, else the ground + 2,
// and the color of that
void main() {
    ivec2 p = ivec2(gl_FragCoord.xy) * 4 + 2;
    vec4  d = cell(p), from;
    bool  area;
    float up, down;
    fragColor = vec4(0.0);
    if (d.a <= SOLID) return;
    int which = find(p, d, area, from, up, down);
    if (!area) return;
    // (as tall as a line. Lower, it is a bar of squares, and those are type. And a gray that is
    // taller can be part of a picture)
    bool all = which == FIGURE || which >= 0 && up + down > 12.0 * scale && (which != GRAY || up + down < 26.0 * scale);
    // (but the tip of a larger figure is low as well: a little further in, the same color stands taller)
    if (!all && which >= 0 && which < FIGURE && same(d, from))
        for (int i = 0; i < 4 && !all; i++) {
            ivec2 way = ivec2((i & 1) == 0 ? 1 : -1, 0), q = p + way * int((i < 2 ? 6.0 : 11.0) * scale);
            all = same(d, cell(q)) && same(d, cell((p + q) / 2)) && ends(q, ivec2(0, -1), int(12.0 * scale)) + ends(q, ivec2(0, 1), int(12.0 * scale)) > 12.0 * scale;
        }
    // The empty part of a meter: next to no color, the same over three cells (a run of colors
    // changes with every one), lower than a line and no mere stroke. A muted palette has a green
    // that is hardly one: what the program calls a color stays a color
    int id = known(d);
    if (!all && peak(d.rgb) - min(d.r, min(d.g, d.b)) < 0.17 && (id < 0 || id >= 16 || (id & 7) == 0 || (id & 7) == 7)) {
        ivec2 wide = ivec2(int(10.4 * scale), 0);
        bool  l = same(d, cell(p - wide)), r = same(d, cell(p + wide));
        bool  flat3 = l && r || r && same(d, cell(p + 2 * wide)) || l && same(d, cell(p - 2 * wide));
        if (flat3) {
            float tall = ends(p, ivec2(0, -1), int(12.0 * scale)) + ends(p, ivec2(0, 1), int(12.0 * scale));
            if (tall > 4.0 * scale && tall < 12.5 * scale) { all = true; which = TRACK; from = d; }
        }
    }
    fragColor = vec4(all ? float(which + 2) / 255.0 : 1.0 / 255.0, from.rgb);
}

#else

uniform sampler2D mapTex;
// What the map says of the solid pixel d at p: the ground it stands on, -2 if it is no area at
// all. `edge`: not the same all around. (The search itself must not stand in this pass, not even
// in a branch that is never taken: the room it needs makes every pixel several times as dear)
int ask(ivec2 p, vec4 d, out vec4 from, out bool edge) {
    ivec2 at = p / 4, last = (ivec2(texPx) + 3) / 4 - 1, low = max(at - 1, ivec2(0)), high = min(at + 1, last);
    vec4  own = texelFetch(mapTex, min(at, last), 0), a = texelFetch(mapTex, low, 0), b = texelFetch(mapTex, ivec2(high.x, low.y), 0),
          c = texelFetch(mapTex, ivec2(low.x, high.y), 0), e = texelFetch(mapTex, high, 0);
    from = own;
    vec4 around = vec4(a.r, b.r, c.r, e.r);
    edge = any(greaterThan(abs(around - own.r), vec4(0.002)));
    if (edge) {
        // What most of the five say. The one whose color it has counts for more: a letter in one of
        // these colors is thin, the end of a ground is not
        // (and where one has it, it is no letter beside all of them)
        bool  near = own.r > 0.002 && same3(d, own.gba) || a.r > 0.002 && same3(d, a.gba) || b.r > 0.002 && same3(d, b.gba) ||
            c.r > 0.002 && same3(d, c.gba) || e.r > 0.002 && same3(d, e.gba);
        float best = 0.0;
        for (int i = 0; i < 5; i++) {
            vec4  one   = i == 0 ? own : i == 1 ? a : i == 2 ? b : i == 3 ? c : e;
            float count = dot(vec4(lessThan(abs(around - one.r), vec4(0.002))), vec4(1.0)) + (abs(own.r - one.r) < 0.002 ? 1.0 : 0.0);
            count = one.r > 0.002 ? count + (same3(d, one.gba) ? 2.7 : 0.5) : near ? 0.0 : count;
            if (count > best) { best = count; from = one; }
        }
    }
    int which = int(from.r * 255.0 + 0.5) - 2;
    from = vec4(from.gba, 1.0);
    return which;
}

// The empty part of a meter is there to be filled: a third of what dim type has
const float TRACKS = 0.24;
// Is this the soft edge above or below one?
bool rim(ivec2 p, vec3 c) {
    for (int way = -1; way < 2; way += 2) {
        ivec2 q = p + ivec2(0, way);
        vec4  d = cell(q), from;
        bool  edge;
        if (d.a > SOLID && peak(abs(d.rgb - c)) < 0.12 && ask(q, d, from, edge) == TRACK) return true;
    }
    return false;
}

void main() {
    vec2 px = v_texcoord * sizePx, at = px + origin;
    vec2 size = max(radius, 0.001) + vec2(0.0), q = abs(px - 0.5 * sizePx) - 0.5 * sizePx + size;
    float out1 = radius > 0.0 && min(q.x, q.y) > 0.0 ? pow(pow(q.x, power) + pow(q.y, power), 1.0 / power) - radius : max(q.x, q.y) - size.x;
    float inside = clamp(0.5 - out1, 0.0, 1.0);
    if (inside <= 0.0) { fragColor = fragCopy = vec4(0.0); return; }

    vec2 uv   = at / frame;
    vec4 calm = texture(paneTex, uv);
    // (without the focus: a little less light behind it in the dark. On a light pane that would cost
    // the ink contrast, so there the color steps back instead and the tone stays)
    vec3 pane = mix(calm.rgb * (1.0 - 0.16 * quiet), mix(calm.rgb, vec3(dot(calm.rgb, vec3(0.2126, 0.7152, 0.0722)) + 0.004), 0.55 * quiet), light), col = pane;
    bool even = abs(stretch.x - 1.0) + abs(stretch.y - 1.0) < 0.002;
    ivec2 p   = ivec2(px * stretch);
    vec4 d    = even ? cell(p) : any(greaterThan(px * stretch, texPx)) ? ground : texture(tex, px * stretch / texPx);

    if (d.a > ground.a + 0.007 || peak(abs(d.rgb - ground.rgb)) > 0.007) {
        float t = clamp((d.a - ground.a) / (1.0 - ground.a), 0.0, 1.0);
        vec3  c = t > 0.02 ? clamp((d.rgb - ground.rgb * (1.0 - t)) / t, 0.0, 1.0) : d.rgb;
        float on = calm.a, y = dot(c, LUMA), chroma = peak(c) - min(c.r, min(c.g, c.b));
        float way = (px.x + 0.45 * px.y) / (min(sizePx.x, 1250.0 * scale));
        vec3  ink = mix(one, two, 0.5 - 0.5 * cos(3.14159 * way));
        // Which of the grounds that are known it stands on
        bool  area = false;
        int   which = -1;
        vec4  from = d;
        float up = 100.0, down = 100.0;
        if (d.a > SOLID) {
            bool edge;
            which = ask(p, d, from, edge);
            area  = which > -2;
            if (edge && which >= 0 && which != FIGURE) {
                int near = int(5.0 * scale) + 1;
                up = ends(p, ivec2(0, -1), near); down = ends(p, ivec2(0, 1), near);
            }
        }
        if (area && which < 0) col = c;
        else if (which == TRACK) col = mix(pane, ink, TRACKS);
        else if (area && which != FIGURE) {
            vec3 to = which == REVERSE ? ink : which == GRAY ? vec3(1.0 - light) : dyesTo[which], front = d.rgb;
            // (the bare ground has nothing in front of it)
            if (!same(d, from)) for (int i = 0; i < 9; i++) {
                vec4 next = cell(p + ivec2(i % 3 - 1, i / 3 - 1));
                if (next.a > SOLID && distance(next.rgb, from.rgb) > distance(front, from.rgb)) front = next.rgb;
            }
            vec3  off   = front - from.rgb;
            float share = clamp(dot(d.rgb - from.rgb, off) / max(dot(off, off), 1e-4), 0.0, 1.0) * smoothstep(0.02, 0.06, length(off));
            // The dye at full strength in it, the milk shows through
            float rich  = peak(to) - min(to.r, min(to.g, to.b));
            to /= max(peak(to), 0.05) * mix(1.09, 1.0, light);
            float much  = which == GRAY ? mix(0.15, 0.10, light) : which == REVERSE ? mix(0.55, 0.42, light) : mix(0.42, mix(0.60, 0.40, smoothstep(0.25, 0.6, rich)), light);
            if (which == GRAY) to = vec3(1.0 - light);
            else if (which == REVERSE && light > 0.5) to = ink;
            vec3 glass  = mix(pane, to, much);
            // (orange over blue is no brown: the hue is the dye's own)
            float yg = dot(glass, LUMA), yt = dot(to, LUMA);
            if (which < FIGURE) glass = fit(mix(glass, yg * (1.0 + mix(0.85, 0.42, light) * (to - yt) / max(yt, mix(0.2, 0.75, light))), 0.7));
            glass *= pow(min(1.0, mix(which == REVERSE ? 0.145 : 0.105, 1.0, light) / max(lum(glass), 1e-4)), 1.0 / 2.2);
            float under = lum(glass), full = peak(front) - min(front.r, min(front.g, front.b));
            vec3  type  = stand(mix(light > 0.5 ? ink * 0.8 : mix(ink, vec3(1.0), 0.3), front, smoothstep(0.08, 0.20, full)), under, mix(4.8, 5.1, light));
            col = mix(glass, type, share);
            // Its outer corners are round
            float round = 5.0 * scale;
            float h = min(up, down), x = h < round ? min(ends(p, ivec2(1, 0), int(round)), ends(p, ivec2(-1, 0), int(round))) : round;
            if (max(x, h) < round) col = mix(col, pane, clamp(length(round - vec2(x, h)) - round + 0.5, 0.0, 1.0));
        } else if (area) {
            // Large enough for the picture, all its tones moved to where they can be read
            vec3  seen = min(decode(textureLod(wallTex, uv, 3.2).rgb), 1.0), far = min(decode(textureLod(wallTex, uv, 6.5).rgb), 1.0);
            float ys   = dot(seen, LUMA), yf = dot(far, LUMA), tone = clamp(0.5 + 1.5 * (ys - yf) + 0.6 * (ys - 0.45), 0.0, 1.0);
            vec3  hue  = (seen - ys) / max(ys, 0.12);
            hue *= min(1.0, 0.9 / max(peak(hue) + peak(-hue), 1e-3));
            // (a gray cloud takes on what the light around it has)
            float bare = smoothstep(0.35, 0.05, peak(hue) + peak(-hue));
            float to   = light > 0.5 ? mix(0.10, 0.44, tone) : mix(0.62, 0.97, tone);
            col = stand(fit(to + hue * mix(0.42, 0.30, light) + mix(0.35, 0.80, bare) * (ink - dot(ink, LUMA))), on, 4.5);
            // (or reverse video after all: what is written on it)
            if (!(peak(abs(d.rgb - code)) < 0.006) && chroma < 0.06)
                col = mix(pane * mix(0.45, 1.0, light), col, clamp(light > 0.5 ? (1.0 - y) / (1.0 - dot(code, LUMA)) : y / dot(code, LUMA), 0.0, 1.0));
        } else if (chroma < 0.17 && peak(abs(c - code)) > 0.08 && same(d, cell(p + ivec2(1, 0))) && rim(p, c)) {
            col = mix(pane, ink, TRACKS * t);
        } else {
            float much   = light > 0.5 ? 1.0 - y : y;      // how far it steps out of the ground
            vec3  gray   = mix(pane, ink, much * (1.42 - 0.42 * much));
            // Dyed: its own color with a hint of the light that is there
            float air    = dot(ink, LUMA);
            vec3  stain  = fit(c * (light > 0.5 ? 1.0 + 1.6 * (air - 0.13) : 1.0 + 0.9 * (air - 0.93)) + (ink - air) * 0.14);
            vec3  type   = mix(gray, stain, smoothstep(0.05, 0.16, chroma));
            // What was meant to be read can be read. What was meant to be faint may stay so
            float bright = dot(c * c, LUMA), was = light > 0.5 ? 1.05 / (bright + 0.05) : (bright + 0.05) / 0.052;
            type = stand(type, on, mix(1.0, 5.4, smoothstep(1.6, 3.0, was)));
            col  = mix(pane, type, t);
        }
    }

    // One hairline along the edge, bright where the light comes from
    float edge  = clamp(1.0 + (out1 + 0.5) / max(1.1 * scale, 1.0), 0.0, 1.0);
    if (edge > 0.0 && any(lessThan(sizePx, frame - 1.0))) {     // (none in fullscreen)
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
#endif
