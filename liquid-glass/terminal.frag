#version 300 es
precision highp float;

// A terminal in milk glass: the window is one pane, its type a window to the wallpaper.
//
// Nothing in the terminal helps, so everything is read off what it draws. Its ground is one
// color at one opacity (`ground`, from a corner of the window: the padding is always bare).
// Over it a glyph of coverage t gives alpha = t + (1-t) A, hence t, and with t its color:
//   the default color   clear glass: the light of the wallpaper at that place, so it runs
//                       slowly over the whole window and a line stays one line
//   a color             dyed glass. Its hue and its lightness stay, only a hint of the
//                       wallpaper is in it: red has to say what red says
//   grays               the clear glass again, as much weaker as they are darker
//   opaque areas        a cell with a ground of its own, a selection, the cursor, a picture:
//                       stay as they are. In front of an opaque ground there is no telling
//                       what is type and what is not. Only areas in the default color itself
//                       (figures of block characters) are large enough to show the picture
//
// The ground of a page that is read for hours: a good deal darker (in light: brighter) than
// that of an island, and the same all over the screen, whatever window lies on it.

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

// Once for a wallpaper, at an eighth of the screen: 0 the pane, 1 the light in its type
uniform sampler2D wallDeep;
uniform sampler2D lightTex;
uniform vec4 wallMap;        // framebuffer px -> its UV: offset, scale
uniform int  ink;

vec3 behind(vec2 p) {
    p = abs(p); p = frame - 1.0 - abs(frame - 1.0 - p);    // (mirrored: a border would weigh too much)
    return min(decode(texture(wallDeep, p * wallMap.zw + wallMap.xy).rgb), 1.0);
}

void main() {
    vec2  at   = v_texcoord * frame;
    vec3  mean = texelFetch(lightTex, ivec2(1, 0), 0).rgb, wide = vec3(0.0), sky = vec3(0.0);
    float sum  = 0.0;
    vec2  reach = ink == 1 ? vec2(0.035, 0.05) : vec2(0.10, 0.13);
    for (int i = 0; i < 49; i++) {
        vec2  to = vec2(float(i % 7 - 3), float(i / 7 - 3));
        float w  = exp(-0.16 * dot(to, to));
        wide += w * behind(at + to * reach * frame); sum += w;
    }
    wide /= sum;
    float ym = dot(mean, LUMA);
    if (ink == 1) {
        // Its hue as strong as it can be read. A gray cloud takes the color of the whole picture
        float y   = dot(wide, LUMA);
        vec3  hue = (wide - y) / max(y, 0.10), all = (mean - ym) / max(ym, 0.10);
        hue = mix(hue, all, 0.55 * smoothstep(0.30, 0.06, peak(hue) + peak(-hue)));
        float much = peak(hue) + peak(-hue);
        hue *= min(1.0, 1.0 / max(much, 1e-3)) * smoothstep(0.0, 0.08, much);
        // (what is bright there is a little brighter here as well)
        float bright = smoothstep(0.10, 0.80, y);
        fragColor = vec4(light > 0.5 ? fit(mix(0.115, 0.150, bright) + hue * 0.17) : fit(mix(0.875, 0.945, bright) + hue * 0.30), 1.0);
        return;
    }
    wide = mix(wide, mean, mix(0.12, 0.35, light));
    float y   = dot(wide, LUMA), lit = clamp(ym + mix(1.0, 0.5, light) * (y - ym), 0.0, 1.0);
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
    float tone = light > 0.5 ? 0.865 + 0.065 * lit : 0.120 + 0.200 * pow(lit, 0.90);
    vec3  pane = fit(tone + own * tone * mix(0.92, 0.40, light));
    // (white type stands 9 : 1 on it, and a red one still 4.5 : 1)
    if (light < 0.5) pane *= pow(min(1.0, 0.041 / max(lum(pane), 1e-4)), 1.0 / 2.2);
    fragColor = vec4(pane, 1.0);
}

#else

uniform sampler2D tex;       // the window, as the terminal painted it
uniform sampler2D paneTex, inkTex;
uniform sampler2D wallTex;   // the wallpaper in focus, with its mipmaps
uniform vec2  sizePx, origin; // the window, framebuffer px
uniform vec2  texPx;         // its picture ...
uniform vec2  stretch;       // ... and how many of its px go into one of the framebuffer. 1: the usual case
uniform float scale;
uniform float radius, power; // its corner
uniform float fade;          // how much of it is there
uniform float quiet;         // 1: it does not have the focus
uniform vec3  code;          // the default color of its type (scripts/lib.sh, terminal_ink)

flat in vec4 ground;         // the terminal's own: premultiplied (Terminal.cpp)

float hash(vec2 p) {
    vec3 q = fract(vec3(p.xyx) * 0.1031);
    q += dot(q, q.yzx + 33.33);
    return fract((q.x + q.y) * q.z);
}

// At least this contrast against a ground of luminance `on`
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

vec4 cell(ivec2 p) {
    return p.x < 0 || p.y < 0 || p.x >= int(texPx.x) || p.y >= int(texPx.y) ? ground : texelFetch(tex, p, 0);
}

bool coded(vec4 c) { return c.a > 0.985 && peak(abs(c.rgb - code)) < 0.006; }

void main() {
    vec2 px = v_texcoord * sizePx, at = px + origin;
    vec2 size = max(radius, 0.001) + vec2(0.0), q = abs(px - 0.5 * sizePx) - 0.5 * sizePx + size;
    float out1 = radius > 0.0 && min(q.x, q.y) > 0.0 ? pow(pow(q.x, power) + pow(q.y, power), 1.0 / power) - radius : max(q.x, q.y) - size.x;
    float inside = clamp(0.5 - out1, 0.0, 1.0);
    if (inside <= 0.0) { fragColor = fragCopy = vec4(0.0); return; }

    vec2 uv   = at / frame;
    vec3 pane = texture(paneTex, uv).rgb, col = pane;
    bool even = abs(stretch.x - 1.0) + abs(stretch.y - 1.0) < 0.002;
    ivec2 p   = ivec2(px * stretch);
    vec4 d    = even ? cell(p) : any(greaterThan(px * stretch, texPx)) ? ground : texture(tex, px * stretch / texPx);

    if (d.a > ground.a + 0.007 || peak(abs(d.rgb - ground.rgb)) > 0.007) {
        float t = clamp((d.a - ground.a) / (1.0 - ground.a), 0.0, 1.0);
        vec3  c = t > 0.02 ? clamp((d.rgb - ground.rgb * (1.0 - t)) / t, 0.0, 1.0) : d.rgb;
        // An area, or a stroke? A stroke has the ground of the window close by. And at the rim of
        // an area one quarter around it is all solid
        int  r = int(3.2 * scale + 0.5), s = int(2.3 * scale + 0.5);
        vec4 e = cell(p + ivec2(r, 0)), w = cell(p - ivec2(r, 0)), n = cell(p - ivec2(0, r)), o = cell(p + ivec2(0, r));
        vec4 ne = cell(p + ivec2(s, -s)), nw = cell(p - ivec2(s)), se = cell(p + ivec2(s)), sw = cell(p + ivec2(-s, s));
        bool area = false;
        if (d.a > 0.985) {
            area = min(min(min(e.a, w.a), min(n.a, o.a)), min(min(ne.a, nw.a), min(se.a, sw.a))) > 0.985;
            area = area || min(min(e.a, n.a), ne.a) > 0.985 || min(min(w.a, n.a), nw.a) > 0.985 ||
                min(min(e.a, o.a), se.a) > 0.985 || min(min(w.a, o.a), sw.a) > 0.985;
            // (a bullet is solid as well, but no larger than a letter: it is type)
            int l = int(9.6 * scale + 0.5);
            area = area && max(max(cell(p + ivec2(0, l)).a, cell(p - ivec2(0, l)).a), max(cell(p + ivec2(l, 0)).a, cell(p - ivec2(l, 0)).a)) > 0.985;
        }
        float on = lum(pane), y = dot(c, LUMA), chroma = peak(c) - min(c.r, min(c.g, c.b));
        vec3  ink = texture(inkTex, uv).rgb;
        // Reverse video: the page's own ground written on the default color
        float held = 0.0;
        if (area) {
            float full = dot(code, LUMA);
            held = coded(d) ? 1.0 : chroma < 0.06 && (coded(e) || coded(w) || coded(n) || coded(o) || coded(ne) || coded(nw) || coded(se) || coded(sw)) ?
                clamp(light > 0.5 ? (1.0 - y) / (1.0 - full) : y / full, 0.0, 1.0) : -1.0;
        }
        if (held < 0.0) col = c;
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
            vec3  gray   = mix(pane, ink, pow(clamp(much * 1.04, 0.0, 1.0), 0.85));
            // Dyed: its own color with a hint of the light that is there
            float air    = dot(ink, LUMA);
            vec3  stain  = fit(c * (light > 0.5 ? 1.0 + 1.6 * (air - 0.13) : 1.0 + 0.9 * (air - 0.93)) + (ink - air) * 0.14);
            vec3  type   = mix(gray, stain, smoothstep(0.05, 0.16, chroma));
            // What was meant to be read can be read. What was meant to be faint may stay so
            float was    = light > 0.5 ? 1.05 / (lum(c) + 0.05) : (lum(c) + 0.05) / 0.052;
            type = stand(type, on, mix(1.0, light > 0.5 ? 5.4 : 5.1, smoothstep(1.6, 3.0, was)));
            type = mix(type, pane, 0.13 * quiet);
            col  = mix(pane, type, t);
        }
    }

    // One hairline along the edge, bright where the light comes from
    float edge  = clamp(1.0 + (out1 + 0.5) / max(1.1 * scale, 1.0), 0.0, 1.0);
    if (edge > 0.0) {
        vec2  away = (px - 0.5 * sizePx) / (0.5 * sizePx), way = abs(away.x) > abs(away.y) ? vec2(sign(away.x), 0.0) : vec2(0.0, sign(away.y));
        float lit  = 0.5 + 0.5 * dot(q.x > 0.0 && q.y > 0.0 ? normalize(q) * sign(away) : way, vec2(-0.25, -0.95));
        col = mix(col, vec3(1.0), edge * mix(mix(0.07, 0.30, lit * lit), mix(0.20, 0.75, lit), light) * (1.0 - 0.45 * quiet));
    }
    col = clamp(col + (hash(gl_FragCoord.xy) - 0.5) / 255.0, 0.0, 1.0);
    float whole = inside * fade;
    fragCopy  = vec4(col * whole, whole);
    fragColor = vec4(encode(col) * whole, whole);
}

#endif
