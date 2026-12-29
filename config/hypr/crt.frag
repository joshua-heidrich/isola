#version 300 es
// CRT filter (Quick Settings > Appearance > Filter > CRT): the whole screen
// as a CRT, on top of whatever theme is picked - it keeps the theme's
// colors. Hyprland runs it as decoration:screen_shader over the finished
// frame; surfaces.lua switches it from the crt-filter state.
//
// Inspired by vdawg-git/space_dots ("Golden Era") and its CRT shader by
// Maxim Samoliuk (MIT), rebuilt for a 4K desktop that is used all day:
//   - no barrel distortion (the hardware cursor would drift off target)
//   - no `time` uniform: animated grain needs debug:damage_tracking = 0,
//     i.e. a full 4K redraw on every refresh even when nothing moves.
//     Static grain with damage_tracking = 1 (whole screen per change,
//     nothing while idle) looks the same on a still frame
//   - a thresholded phosphor glow, so text and highlights bloom while
//     flat dark areas stay calm, and bright pages do not drown in it
//   - neutral color: AMBER / GLOW_AMBER bring back the amber phosphor of
//     the original (0.3 / 0.75)
//   - white stays white: every darkening stage (scanlines, grille, grain,
//     vignette) steps back as a pixel nears white - a hot beam fills its
//     own gaps - so bright pages keep their full brightness while dark and
//     mid tones get the whole effect
// Screenshots never show this pass: screencopy blocks the screen shader.

precision highp float;

in vec2 v_texcoord;
uniform sampler2D tex;
uniform vec2 fullSize;   // output size in pixels
layout(location = 0) out vec4 fragColor;

// ---- Tunables (pixel values are output pixels, tuned at 3840x2160) ----
const float GLOW_NEAR      = 5.0;    // tight phosphor bloom around strokes
const float GLOW_FAR       = 26.0;   // wide halo
const float GLOW_THRESHOLD = 0.28;   // brightness where glowing starts
const float GLOW_STRENGTH  = 1.5;
const vec3  GLOW_TINT      = vec3(1.0, 0.58, 0.24);  // amber phosphor
const float GLOW_AMBER     = 0.0;    // how far the glow turns amber
const float AMBER          = 0.0;    // how far colors lean into amber
const float CONTRAST       = 1.5;    // S-curve steepness around mid gray (1 = off)
const float SCANLINES      = 0.16;   // darkening between beam lines
const float SCAN_PERIOD    = 3.0;    // px per beam line
const float MASK           = 0.035;  // aperture grille (RGB columns)
const float GRAIN          = 0.05;
const float VIGNETTE       = 0.42;
const float ABERRATION     = 1.4;    // px of beam misconvergence at the edges
const float CORNER_RADIUS  = 30.0;   // px, the rounded tube
const float BLACK_LEVEL    = 0.002;  // phosphor never quite off (0.008 read gray under HDR)
const float WHITE_KEEP_LO  = 0.62;   // luma where the effects start stepping back
const float WHITE_KEEP_HI  = 0.97;   // luma where they are gone (white untouched)

const float GOLDEN_ANGLE = 2.39996323;
const float TAU = 6.28318531;

// Stable per-pixel noise (no time uniform, see above)
float hash(vec2 p) {
    vec3 p3 = fract(vec3(p.xyx) * 0.1031);
    p3 += dot(p3, p3.yzx + 33.33);
    return fract((p3.x + p3.y) * p3.z);
}

float luma(vec3 c) { return dot(c, vec3(0.2126, 0.7152, 0.0722)); }

// The part of a color that is bright enough to glow
vec3 glowing(vec3 c) {
    float m = max(max(c.r, c.g), c.b);
    return c * smoothstep(GLOW_THRESHOLD, 1.0, m);
}

// Glow on a disc: a golden-angle spiral, turned per pixel so the few
// taps blur into grain instead of ghost copies of the text. rgb is the
// average glow, a the average brightness of the surroundings
vec4 glowDisc(vec2 uv, vec2 px, float radius, float turn) {
    vec4 sum = vec4(0.0);
    for (int i = 0; i < 12; i++) {
        float r = sqrt((float(i) + 0.5) / 12.0);
        float a = float(i) * GOLDEN_ANGLE + turn;
        vec3 c = texture(tex, uv + vec2(cos(a), sin(a)) * r * radius * px).rgb;
        sum += vec4(glowing(c), luma(c));
    }
    return sum / 12.0;
}

void main() {
    vec2 res = fullSize.x > 0.0 ? fullSize : vec2(3840.0, 2160.0);
    vec2 px = 1.0 / res;
    vec2 uv = v_texcoord;
    vec2 pos = uv * res;          // output pixel position
    vec2 fromCenter = uv - 0.5;

    // Beam misconvergence: red and blue land a little apart, more so
    // toward the edges of the tube
    vec2 ca = fromCenter * 2.0 * ABERRATION * px;
    vec3 col = vec3(texture(tex, uv + ca).r, texture(tex, uv).g, texture(tex, uv - ca).b);

    // Phosphor glow: near bloom keeps strokes soft and lit,
    // the far halo lifts the dark around bright things. It spills into
    // dark surroundings only: on a bright page the dark text would
    // otherwise fill up with light and fade
    float turn = hash(pos) * TAU;
    vec4 near = glowDisc(uv, px, GLOW_NEAR, turn);
    vec4 far = glowDisc(uv, px, GLOW_FAR, turn + 1.7);
    vec3 glow = near.rgb * 0.6 + far.rgb * 0.4;
    glow *= GLOW_STRENGTH * (1.0 - smoothstep(0.2, 0.7, far.a));
    glow = mix(glow, luma(glow) * GLOW_TINT * 1.7, GLOW_AMBER);
    // Screen blend: the glow cannot push anything past white
    col = 1.0 - (1.0 - clamp(col, 0.0, 1.0)) * (1.0 - clamp(glow, 0.0, 1.0));

    // Amber phosphor (off by default): colors carry some light in amber
    float l = luma(col);
    col = mix(col, l * vec3(1.20, 0.84, 0.48), AMBER);

    // Contrast: a symmetric S-curve around mid gray - darks sink, light
    // tones climb toward white, black and white themselves stay put
    vec3 c = clamp(col, 0.0, 1.0);
    vec3 ck = pow(c, vec3(CONTRAST));
    col = ck / (ck + pow(1.0 - c, vec3(CONTRAST)));

    // How much of the darkening below this pixel is spared: none up to
    // WHITE_KEEP_LO, all of it at white
    float spare = 1.0 - smoothstep(WHITE_KEEP_LO, WHITE_KEEP_HI, luma(clamp(col, 0.0, 1.0)));

    // Scanlines: dark gaps between beam lines, filled in where the beam is
    // bright (a hot line spreads)
    float beam = 0.5 + 0.5 * cos(TAU * pos.y / SCAN_PERIOD);
    col *= 1.0 - SCANLINES * (1.0 - beam) * (1.0 - 0.6 * clamp(luma(col), 0.0, 1.0)) * spare;

    // Aperture grille: faint red / green / blue phosphor columns
    float column = mod(floor(pos.x), 3.0);
    vec3 mask = vec3(column == 0.0 ? 1.0 : 0.0, column == 1.0 ? 1.0 : 0.0, column == 2.0 ? 1.0 : 0.0);
    col *= 1.0 + (2.0 * mask - 1.0) * MASK * spare;

    // Grain, strongest in the midtones
    float n = hash(pos + 71.3) - 0.5;
    col += GRAIN * n * (0.35 + 0.65 * (1.0 - abs(2.0 * clamp(l, 0.0, 1.0) - 1.0))) * spare;

    // Vignette of a curved tube
    float v = 16.0 * uv.x * uv.y * (1.0 - uv.x) * (1.0 - uv.y);
    col *= mix(1.0, pow(v, 0.16), VIGNETTE * spare);

    // Phosphor black and the rounded corners of the glass
    col = max(col, vec3(BLACK_LEVEL));
    vec2 q = abs(pos - res * 0.5) - (res * 0.5 - CORNER_RADIUS);
    float d = length(max(q, 0.0)) - CORNER_RADIUS;
    col *= 1.0 - smoothstep(-1.5, 0.5, d);

    fragColor = vec4(clamp(col, 0.0, 1.0), 1.0);
}
