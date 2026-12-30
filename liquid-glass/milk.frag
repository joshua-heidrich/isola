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
// The shell paints a code (Theme.qml, "Milk"), which survives blending, so that an
// antialiased edge is read as exactly the mixture it is. All in it lies over nothing
//   pane    black, alpha 0.30
//   chip    black on a pane, together 0.50
//   dyed    the dye (brightest channel 1) at 0.20, together alpha 0.70
//   type    alpha 0.90, white or its dye (brightest channel 1); less for quiet type.
//           A figure, large enough to look through, has a little less blue than white
//   picture alpha 1: stays as it is painted
// For type of coverage t over a ground (k, A): max(rgb) = t + (1-t) k, alpha = t + (1-t) A.
// Hence (1 - max) / (1 - alpha) = (1-k) / (1-A), whatever t is: the ground is known, and
// with it t.
//
// FILM: the small passes before it, which find out where the panes end and where the
// middle of a figure is.

uniform sampler2D drawnTex;  // what the shell painted, framebuffer coordinates, gamma encoded (HDR: see FILM, mode 7)
uniform float sheet;         // 1: it covers the screen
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

// DYED: what 1 - (1-A) / (1-k) gives for a dyed chip
const float PANE = 0.30, CHIP = 0.50, DYED = 0.625, DYE = 0.20, TYPE = 0.90;
const vec3  LUMA = vec3(0.2126, 0.7152, 0.0722);

vec3 decode(vec3 c) { return white > 0.0 ? pow(max(c, 0.0) / white, vec3(1.0 / 2.2)) : c; }
vec3 encode(vec3 c) { return white > 0.0 ? pow(max(c, 0.0), vec3(2.2)) * white : c; }

float peak(vec3 c) { return max(c.r, max(c.g, c.b)); }

// Premultiplied and in gamma, as the shell blended it
vec4 painted(vec2 uv) {
    return min(textureLod(drawnTex, uv, 0.0) / faded, 1.0);
}

// The mark itself, with what its edge could touch
bool marked(vec2 at, float scale) { return way.w > 0.5 && max(at.x, at.y) < 9.0 * scale; }

float lum(vec3 c) { return dot(pow(max(c, 0.0), vec3(2.2)), LUMA); }

// Back into the cube along its own gray, so a color never clips to another hue
vec3 fit(vec3 c) {
    float y = clamp(dot(c, LUMA), 0.0, 1.0);
    vec3  d = c - y;
    float over = max(peak(d) / max(1.0 - y, 1e-3), peak(-d) / max(y, 1e-3));
    return y + d / max(over, 1.0);
}

// White has to stand out on a pane, whatever is behind
vec3 calm(vec3 c, float light) { return light < 0.5 ? c * pow(min(1.0, 0.152 / max(lum(c), 1e-4)), 1.0 / 2.2) : c; }

struct Code { float pane, chip, dyed, type, picture; };

Code read(vec4 d) {
    float m = peak(d.rgb), a = d.a;
    Code c;
    c.picture = smoothstep(0.9945, 0.9985, a);
    float ground = clamp(1.0 - (1.0 - a) / max(1.0 - m, 0.004), 0.0, 1.0);
    // (eight bits: 0.30 may come as 0.298)
    c.pane = clamp(ground / (PANE - 0.004), 0.0, 1.0);
    c.chip = clamp((ground - PANE - 0.004) / (CHIP - PANE - 0.008), 0.0, 1.0);
    c.dyed = clamp((ground - CHIP) / (DYED - CHIP), 0.0, 1.0);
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
uniform float black;         // linear framebuffers: the value of SDR black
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
        vec3 c = max(d.rgb / max(d.a, 1e-4) - black, 0.0) * white / max(white - black, 1e-4);
        fragColor = vec4(decode(c) * d.a, d.a);
    } else if (mode == 0) {     // 1/4: type, pane, chip
        vec2 uv = v_texcoord * uvScale + uvOffset;
        vec4 d = 0.25 * (painted(uv + texel * vec2(-1.0, -1.0)) + painted(uv + texel * vec2(1.0, -1.0))
                       + painted(uv + texel * vec2(-1.0, 1.0)) + painted(uv + texel * vec2(1.0, 1.0)));
        Code c = read(d);
        // (and what of the type is a figure or a headline)
        float m    = peak(d.rgb), low = min(d.g, d.b);
        low = min(low, d.r);
        float hold = m > 0.02 ? smoothstep(0.985, 0.965, low / m) * step(0.88, low / m) : 0.0;
        hold = max(hold, step(0.945, c.type) * step(c.type, 0.965) * step(low, 0.85 * m));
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
    } else {                    // the way to the middle of the figure around, px
        float near = 0.0;
        for (int i = 0; i < 9; i++) near += texture(tex, v_texcoord + vec2(float(i % 3 - 1), float(i / 3 - 1)) * 1.6 * texel).a;
        if (near < 0.004) { fragColor = vec4(0.0); return; }
        // a word is long and flat: along it far, across it only as far as it goes
        vec2 way = vec2(0.0), sum = vec2(1e-4);
        for (int x = -12; x <= 12; x++)
            for (int y = -4; y <= 4; y++) {
                float w = texture(tex, v_texcoord + vec2(float(x) * 2.4, float(y) * 1.4) * reach * texel).a;
                way.x += w * float(x) * 2.4; sum.x += w;
            }
        for (int y = -8; y <= 8; y++)
            for (int x = -1; x <= 1; x++) {
                float w = texture(tex, v_texcoord + vec2(float(x), float(y)) * reach * texel).a * exp(-0.012 * float(y * y));
                way.y += w * float(y); sum.y += w;
            }
        fragColor = vec4(way / sum * reach * 16.0, 0.0, 1.0);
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
        float tone = light > 0.5 ? mix(base, 0.955, 0.66 * chip) : glow + (0.070 + 0.10 * glow) * chip;
        fragColor  = vec4(calm(fit(tone + own * base * mix(0.95, mix(0.40, 0.22, chip), light)), light), y);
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

// Two chips on each other are a little denser than one with a dye: 0.643 to 0.625, and so are three
// to a dyed one on two: 0.745 to 0.733. Below full strength that shows through type as well
bool second(float m, float ground) { return (ground > 0.634 && ground < 0.665 || ground > 0.739 && ground < 0.765) && m < 0.75; }

// ... and so is a dyed one on a card that is only a little denser than its pane. There the dye decides:
// the same strength everywhere, and a color
bool coat(vec4 o) {
    float m = peak(o.rgb);
    return o.a < 0.9965 && abs(m - DYE) < 0.014 && m - min(o.r, min(o.g, o.b)) > 0.028 && 1.0 - (1.0 - o.a) / (1.0 - m) > DYED - 0.012;
}

// What runs on past the lower edge of a sheet fades into the page
float leaving(float y) { return sheet * smoothstep(sizePx.y - 150.0 * scale, sizePx.y - 14.0 * scale, y); }

// A sheet comes in this order: the desk goes out of focus and takes the tone of the milk, and only
// on finished milk what is on it. `c`: a pixel of it as it will be; returns how much of it is there
float arrive(inout vec3 c) {
    if (sheet < 0.5 || way.w < 0.5) return faded;
    c = mix(texture(paneTex, v_texcoord).rgb, c, way.y);
    if (way.x < 1.0) {
        vec2 uv = (v_texcoord * sizePx + origin) / frame;
        c = mix(min(decode(textureLod(wallTex, uv, 5.5 * sqrt(way.x)).rgb), 1.0), c, way.x);
    }
    return faded * smoothstep(0.0, 0.45, way.x);
}

void show(vec3 c) { float there = arrive(c); fragCopy = vec4(c * there, there); fragColor = vec4(encode(c) * there, there); }

// Pictures have a progress of their own. In the bar it is that of the open island; the
// cover in the pill, whose place is the green of the mark, has nothing to do with it
float pictured(vec2 at) {
    bool pill = at.y < 66.0 * scale && abs(at.x - way.y * frame.x) < 26.0 * scale;
    return way.w > 0.5 && (sheet > 0.5 || !pill) ? way.z : 1.0;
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
    plain = thick < 0.004 && (abs(d.a - PANE) < off || abs(d.a - CHIP) < off || even && d.a > PANE && d.a < CHIP);
    if (sheet > 0.5 && plain && film.g > 0.985) {
        bool pane = film.b < chips && abs(d.a - PANE) < off, chip = film.b > 0.994 - chips && abs(d.a - CHIP) < off && texture(farTex, v_texcoord).b > 0.999 - chips;
        if (pane || chip) {
            vec3 c = texture(paneTex, v_texcoord).rgb;
            if (chip) c = mix(texture(chipTex, v_texcoord).rgb, c, leaving(px.y));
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
    if (!bare(px, painted((px + origin) / frame), texture(filmTex, v_texcoord))) discard;
}

#else

void main() {
    vec2 px = v_texcoord * sizePx, at = px + origin, uv = at / frame;
    vec4 d  = painted(uv);
    vec4 film = texture(filmTex, v_texcoord);
    if (bare(px, d, film)) return;
    float thick = peak(d.rgb);
    float fallen = plain ? 0.0 : texture(farTex, v_texcoord - vec2(0.0, 9.0 * scale / sizePx.y)).g;

    Code  c = read(d);
    vec4  source = texelFetch(lightTex, ivec2(0, 0), 0);
    vec3  mean   = texelFetch(lightTex, ivec2(1, 0), 0).rgb;

    // Of two things only the surroundings tell. Quiet type is as thin all over as strong
    // type is at an edge: `most` is the most there is around. And what lies under a letter
    // can only be read beside it
    float most = c.type;
    vec3  dye  = d.rgb;
    vec4  below = d;
    Code  under = c;
    vec4  next = vec4(1.0);    // the ground next to a picture, where there is least of the picture
    float lowest = c.type;
    bool  framed = false;
    bool  sure   = c.dyed > 0.97 && c.type < 0.20;    // knows its ground itself, also at the edge of the chip
    bool  filled  = c.dyed > 0.97;
    vec4  stained = vec4(0.0);                        // what the dyed chip beside it looks like
    bool  coated = false;                             // surely a dyed chip
    float clean  = thick;                             // of any color, on ground as dense
    float faint  = 1.0;                               // the least color there is on such a one
    float ends   = 0.0;                               // whether a pane or a chip ends close by
    float around = 1.0;                               // the least chip there is beside it
    float least  = c.type;                            // of the type on a dyed chip
    if (!plain && c.picture < 1.0) {
        // (all read at once, and nothing below branches: this is the most frequent work there is)
        vec2 step = 1.9 * scale / frame, wide = step * 0.9239, slim = step * 0.3827;
        vec4 ring[8] = vec4[8](painted(uv + wide.xy * vec2(1.0, 0.0) + slim * vec2(0.0, 1.0)), painted(uv + slim * vec2(1.0, 0.0) + wide * vec2(0.0, 1.0)),
                               painted(uv - slim * vec2(1.0, 0.0) + wide * vec2(0.0, 1.0)), painted(uv - wide * vec2(1.0, 0.0) + slim * vec2(0.0, 1.0)),
                               painted(uv - wide * vec2(1.0, 0.0) - slim * vec2(0.0, 1.0)), painted(uv - slim * vec2(1.0, 0.0) - wide * vec2(0.0, 1.0)),
                               painted(uv + slim * vec2(1.0, 0.0) - wide * vec2(0.0, 1.0)), painted(uv + wide * vec2(1.0, 0.0) - slim * vec2(0.0, 1.0)));
        int coats = coat(d) ? 1 : 0;
        for (int i = 0; i < 8; i++) coats += coat(ring[i]) ? 1 : 0;
        coated = coats > 1;
        for (int i = 0; i < 8; i++) {
            vec4  o    = ring[i];
            bool  legible = o.a <= 0.9965;    // (otherwise a picture)
            // read(), but only what is asked for here
            float m    = peak(o.rgb), ground = 1.0 - (1.0 - o.a) / max(1.0 - m, 0.004);
            float chip = clamp((ground - PANE - 0.004) / (CHIP - PANE - 0.008), 0.0, 1.0), dyed = clamp((ground - CHIP) / (DYED - CHIP), 0.0, 1.0);
            float type = clamp((m - DYE * dyed) / (TYPE * (1.0 - DYE * dyed)), 0.0, 1.0);
            next   = o.a < next.a ? o : next;
            framed = framed || !legible;
            dye    = legible && type > most ? o.rgb : dye;
            most   = legible ? max(most, type) : most;
            around = legible ? min(around, chip) : around;
            ends   = legible ? max(ends, 1.0 - min(ground / (PANE - 0.004), max(chip, type))) : ends;
            bool twice = !coated && second(m, ground);
            least  = legible && dyed > 0.9 && !twice ? min(least, type) : least;
            faint  = legible && dyed > 0.9 ? (twice ? 0.0 : min(faint, m)) : faint;
            clean  = legible && dyed > 0.9 ? min(clean, m) : clean;
            stained = legible && dyed > 0.9 && type < 0.2 && m > 0.15 && !twice ? o : stained;
            bool lower = legible && !sure && type < lowest - 0.02;
            below  = lower ? o : below;
            lowest = lower ? type : lowest;
        }
        if (lowest < c.type) under = read(below);
        // (a cover has a soft edge: its outermost, faintest pixels are further away from it)
        if (!framed && most < 0.5 && c.type > 0.003)
            for (int i = 0; i < 8; i++) {
                vec4 o = painted((at + vec2(cos(float(i) * 0.7854), sin(float(i) * 0.7854)) * 3.8 * scale) / frame);
                if (o.a > 0.997) { framed = true; break; }
            }
        float seen = 1.0 - smoothstep(0.55, 0.9, under.type);
        c.chip = mix(film.b, under.chip, seen);
        c.dyed = under.dyed;
        if (stained.a > 0.0 && !filled && most < 0.35 && thick > 0.006 && thick < peak(stained.rgb) - 0.01) {   // the edge of a dyed chip
            c.dyed = clamp(thick / peak(stained.rgb), 0.0, 1.0);
            c.chip = max(around, c.dyed); c.type = 0.0;
            below = stained; under = read(stained);
        }
        // the edge of a picture looks like type of its color
        if (framed) {
            Code by = read(next);
            c.picture = clamp((d.a - next.a) / max(1.0 - next.a, 1e-3), 0.0, 1.0);
            c.type = 0.0; c.chip = by.chip; c.dyed = by.dyed; c.pane = max(c.pane, by.pane);
        }
    }
    // The light of the pointer on a dyed chip, a breath of color all over it: no type, the glass is lit
    float lit = 0.0;
    if (max(c.dyed, under.dyed) > 0.9 && least < 0.20) {
        lit    = smoothstep(0.02, 0.12, least);
        c.type = most < 0.20 ? 0.0 : clamp((c.type - least) / (1.0 - least), 0.0, 1.0);
        if (c.type < 0.03) c.type = 0.0;
    }
    // A chip on a chip has no dye, and read as if it had one, type on it would be too thin. Beside a letter
    // that shows on one side at best, and inside a bold one only further away
    float gray = 0.0;
    if (max(c.dyed, under.dyed) > 0.9 && stained.a == 0.0 && thick > 0.004) {
        bool twice = !coated && (faint < 0.10 || second(thick, 1.0 - (1.0 - d.a) / max(1.0 - thick, 0.004)));
        if (!coated && clean > 0.10 && (twice || c.type > 0.3)) {
            int coats = 0;
            for (int i = 0; i < 8; i++) {
                vec4  o = painted((at + vec2(cos(float(i) * 0.7854), sin(float(i) * 0.7854)) * ((i & 1) == 0 ? 4.6 : 8.0) * scale) / frame);
                float m = peak(o.rgb), ground = 1.0 - (1.0 - o.a) / max(1.0 - m, 0.004);
                if (ground < DYED - 0.012 || o.a > 0.9965) continue;
                coats += coat(o) ? 1 : 0;
                twice = twice || second(m, ground);
                faint = min(faint, m);
            }
            if (coats > 1) { twice = false; faint = 1.0; }
        }
        if (twice) faint = 0.0;
        if (faint < 0.10) {
            gray   = 1.0;
            c.type = clamp(thick / TYPE, 0.0, 1.0);
            c.dyed = max(c.dyed, under.dyed);
            most   = max(c.type, most > 0.003 ? most * (1.0 - DYE) + DYE / TYPE : 0.0);
        }
    }
    dye /= max(peak(dye), 1e-3);
    float pale = min(dye.r, min(dye.g, dye.b));
    float large = step(0.922, dye.b) * step(dye.b, 0.975) * step(abs(dye.r - dye.g), 0.012) * step(0.02, c.type);
    // a headline is too small for a picture: it gets the light of one
    float line  = step(0.922, dye.g) * step(dye.g, 0.975) * step(abs(dye.r - dye.b), 0.012) * step(0.02, c.type);
    // (and one that leans toward a color: nearly white, and what is missing says which)
    float lean  = (1.0 - large) * (1.0 - line) * step(0.888, pale) * step(pale, 0.912) * step(0.02, c.type);
    vec3  toward = (dye - pale) / max(1.0 - pale, 1e-3);
    line = max(line, lean);
    // a large sign in its color: the picture of a figure, seen through that color
    float loud  = step(0.935, most) * step(most, 0.975) * step(pale, 0.85) * step(0.02, c.type);
    // type on a dyed chip: in the dark that is a light glass, and the ink on it dark
    // (a tenth of the dye shines through it)
    float inked = step(0.915, min(dye.g, dye.b)) * step(max(dye.g, dye.b), 0.975) * step(abs(dye.g - dye.b), 0.026) * step(0.985, dye.r) * step(0.02, c.type);
    if (inked > 0.0) { lean = 0.0; line = 0.0; }
    if (large + line + inked > 0.0) dye = vec3(1.0);
    inked *= 1.0 - light;

    // ---- the shadow ----
    float shade = pow(fallen, 1.4) * mix(0.62, 0.30, light) * (1.0 - c.pane);
    vec3  col   = vec3(0.0);
    float alpha = shade;

    float solid = max(c.pane, c.picture);
    if (solid > 0.0 || c.type > 0.0) {
        // ---- milk ----
        vec4  tone = texture(paneTex, v_texcoord);
        vec3  milk = tone.rgb;
        if (c.chip > 0.0) milk = mix(milk, texture(chipTex, v_texcoord).rgb, c.chip);
        // Chips have a body: the light comes in at the upper edge and fades on the way down
        float above = 0.0;
        if (max(c.chip, c.dyed) > 0.0 && (sheet > 0.5 || c.dyed > 0.0)) {
            for (int i = 1; i < 8; i++) {
                vec4 o = texture(filmTex, v_texcoord - vec2(0.0, float(i) * 3.8 * scale / sizePx.y));
                above += 0.143 * (1.0 - min(o.b + 1.2 * o.r, 1.0) / clamp(film.b + 1.2 * film.r, 0.2, 1.0));    // (type is no edge)
            }
            above = clamp(above, 0.0, 1.0) * max(c.chip, c.dyed);
            milk += above * mix(0.050, 0.030, light) * sheet;
        }
        if (c.dyed > 0.0) {
            // The color of the type that says the same, and the milk still shows through
            vec3 on = max(below.rgb - under.type * TYPE, 0.0) + 1e-4;
            // (a second chip on a chip, or the light of the pointer: no color, only one step further)
            float bland = max(smoothstep(0.13, 0.07, peak(on)), gray);
            on = light > 0.5 ? pure(on) : on / peak(on);
            // (in the dark a light glass with dark ink on it: as dark as white ink needs it, amber is brown)
            // The light of the milk runs through it: bright where it enters, deeper in the middle
            float deep = texture(farTex, v_texcoord).b;
            float to = mix(0.745, 0.72, light) + 0.085 * above + 0.050 * (1.0 - deep) + 0.10 * (tone.a - 0.35) + 0.055 * lit;
            vec3 stain = to + (on - dot(on, LUMA)) * mix(0.88 - 0.16 * above, 0.60, light);
            vec3 step2 = light > 0.5 ? milk - (1.0 - milk) * 0.55 - 0.030 : milk * 1.10 + 0.045;
            vec3 made = mix(milk, bland > 0.5 ? step2 : fit(stain + (milk - lum(milk)) * 0.25 + (tone.a - 0.4) * 0.10), 0.86 * c.dyed);
            if (light > 0.5 && bland < 0.5) {
                // Never as bright as the glass around it: under a blue sky a blue dye would vanish. So
                // the glass says how bright it is, and the dye only which color
                float most = (lum(tone.rgb) + 0.05) / (1.55 - 0.13 * above - 0.05 * (1.0 - deep)) - 0.05;
                vec3  full = fit(0.70 + (on - dot(on, LUMA)) * 0.48 + (milk - dot(milk, LUMA)) * 0.35);
                made = mix(milk, fit(full * pow(most / max(lum(full), 1e-3), 1.0 / 2.2)), c.dyed);
            }
            milk = mix(calm(made, light), made, (1.0 - bland) * c.dyed);
            // (a dot or a ring is too thin to say what it is, and here only one ink is used)
            if (light < 0.5 && c.type > 0.02 && (most < 0.86 || pale > 0.85 && under.type < 0.3) && bland < 0.5 && under.dyed > 0.9) { inked = 1.0; dye = vec3(1.0); large = loud = line = 0.0; }
        }

        // ---- the edge ----
        // One hairline, bright where it faces the brightest place of the wallpaper
        bool rimmed = film.g < 0.985 || film.b > 0.015 && film.b < 0.985 && !(plain && even);
        if (rimmed && !framed && c.type < 0.9 && (plain || ends > 0.01)) {
            float low = 1.0, lowChip = 1.0, chip = max(c.chip, c.dyed);
            vec2  slope = vec2(0.0), slopeChip = vec2(0.0);
            for (int i = 0; i < 8; i++) {
                vec2  way = vec2(cos(float(i) * 0.7854), sin(float(i) * 0.7854));
                Code  o   = read(painted((at + way * 1.15 * scale) / frame));
                float oc  = max(max(o.chip, o.dyed), o.type);
                low = min(low, o.pane); lowChip = min(lowChip, oc);
                slope -= way * o.pane; slopeChip -= way * oc;
            }
            vec2  sun = source.xy * frame - at;
            sun /= max(length(sun), 200.0 * scale);
            if (sheet > 0.5) sun = vec2(-0.25, -0.95);
            float lit  = 0.5 + 0.5 * dot(slope / max(length(slope), 1e-3), sun) * mix(0.45, 1.0, source.z);
            float lit2 = 0.5 + 0.5 * dot(slopeChip / max(length(slopeChip), 1e-3), sun) * mix(0.45, 1.0, source.z);
            float line = c.pane * (1.0 - low) * mix(0.10, 0.62, lit * lit) + chip * c.pane * (1.0 - lowChip) * low * mix(0.05, mix(0.30, 0.55, c.dyed), lit2 * lit2);
            vec3  ray  = mix(vec3(1.0), pure(mean + 0.02), 0.22 * (1.0 - light));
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

            if (line > 0.0) {
                // One slow run along the line, from the one color of the picture in the figures to
                // the other, and a little from top to bottom. Never an edge inside a letter
                vec2  off  = -texture(middleTex, v_texcoord).rg / scale;
                float run  = smoothstep(-0.50, 0.50, off.x / (abs(off.x) + 170.0)), fall = clamp(off.y / 24.0, -1.0, 1.0);
                vec3  one  = texelFetch(lightTex, ivec2(3, 0), 0).rgb, two = texelFetch(lightTex, ivec2(4, 0), 0).rgb;
                // (a little further apart than they are, the way is short)
                vec3  apart = 0.22 * (two - one);
                ink = mix(headline(max(one - apart, 0.0), fall), headline(max(two + apart, 0.0), fall), run);
                // (toward its color: less of its own, or red on teal would be gray)
                float yl = dot(ink, LUMA);
                ink = mix(ink, fit(yl + (ink - yl) * mix(0.60, 0.25, light) + (toward - dot(toward, LUMA)) * mix(0.42, 0.52, light)), lean);
            } else if (large + loud > 0.0) {
                // A window: the picture itself, never what lies in front of it. Straight behind
                // it is mostly an empty sky. So a figure looks at the best part of the wallpaper,
                // and shows it much smaller than it is, the more so toward its ends: then
                // clouds and a horizon find room in two digits
                vec4  best = texelFetch(lightTex, ivec2(2, 0), 0);
                vec2  off  = -texture(middleTex, v_texcoord).rg, room = vec2(0.40, 0.30) * frame;
                float k    = 6.0 * frame.y / 2160.0 * 1.25 / scale;
                vec2  fall = exp(-abs(off) * k / room);
                vec2  to   = best.xy * frame + sign(off) * room * (1.0 - fall) + (at - 0.5 * frame) * 0.10;
                to = abs(to); to = frame - 1.0 - abs(frame - 1.0 - to);
                // (a bold sign in one color: the soft light of it, an edge in there would look broken)
                float lod  = max(log2(k * max(fall.x, fall.y)) + 0.9, 0.0) + 4.4 * loud;
                vec3  seen = min(decode(textureLod(wallTex, to / frame, lod).rgb), 1.0);
                float ys   = dot(seen, LUMA);
                float ya2  = dot(min(decode(textureLod(wallTex, to / frame, lod + 3.5).rgb), 1.0), LUMA);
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
                float tone  = tone1;
                vec3  stain = light > 0.5 ? fit(mix(0.30, 0.60, tone) + (pure(dye) - dot(pure(dye), LUMA)) * 0.72 + hue * 0.30)
                                          : fit(mix(0.40, 0.84, tone) + (dye - dot(dye, LUMA)) * 0.95 + hue * 0.30);
                ink = loud > 0.0 ? stain : mix(small, view, large);
                // the milk has a thickness: at the side of the light its edge throws a little shade
                vec2  sun = source.xy * frame - at;
                sun /= max(length(sun), 200.0 * scale);
                float wall = texture(filmTex, v_texcoord + sun * 2.4 * scale / sizePx).r;
                ink *= 1.0 - 0.08 * (1.0 - wall) * (1.0 - light);
            }
            // (dark on dyed glass)
            ink = mix(ink, fit(vec3(0.09) + (milk - dot(milk, LUMA)) * 0.16), inked);
            // (quiet type steps back only as far as it can still be read)
            float full = smoothstep(0.45, 0.95, most);
            float dim  = mix(0.45, 1.0, full);
            ink = mix(mix(ground, ink, dim), ink, full);
            if (inked < 0.5) ink = stand(ink, on, mix(mix(4.7, 3.9, dyed * light), mix(3.2, 2.9, loud), max(max(large, line), loud)) * mix(clamp(most * 2.2, 0.3, 1.0), 1.0, smoothstep(0.42, 0.60, most)));
            ground = mix(ground, ink, clamp(c.type / max(most, 0.02), 0.0, 1.0) * smoothstep(0.0, 0.30, most));
        }
        ground += (hash(gl_FragCoord.xy) - 0.5) / 255.0;
        // (a pane is painted black: at the edge of a picture all the color there is comes from the picture)
        if (c.picture > 0.0) ground = mix(ground, framed ? ground * (1.0 - c.picture) + min(d.rgb, vec3(c.picture)) : mix(ground, clamp(d.rgb / c.picture, 0.0, 1.0), c.picture), pictured(at + origin));
        if (sheet > 0.5) ground = mix(ground, tone.rgb, leaving(px.y));
        float whole = max(solid, c.type);
        col   = clamp(ground, 0.0, 1.0) * whole + col * (1.0 - whole);
        alpha = whole + shade * (1.0 - whole);
    }
    float there = arrive(col);
    alpha = clamp(alpha, 0.0, 1.0) * there;
    vec3 shown = col * there;
    fragCopy  = vec4(shown, alpha);
    fragColor = vec4(alpha > 0.001 ? encode(shown / alpha) * alpha : vec3(0.0), white > 0.0 && solid <= 0.0 ? 1.0 - pow(1.0 - alpha, 2.2) : alpha);
}

#endif
#endif
