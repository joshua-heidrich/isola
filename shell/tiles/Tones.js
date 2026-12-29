.pragma library
// One hue, a fixed ladder of lightness. In OKLCH, so a green, a yellow and a
// pink tile weigh the same to the eye - in HSL yellow would glow and blue sink.
function lin(c) { return c <= 0.04045 ? c / 12.92 : Math.pow((c + 0.055) / 1.055, 2.4); }
function gam(c) { c = Math.max(0, Math.min(1, c)); return c <= 0.0031308 ? 12.92 * c : 1.055 * Math.pow(c, 1 / 2.4) - 0.055; }
function lch(c) {
    const r = lin(c.r), g = lin(c.g), b = lin(c.b);
    const l = Math.cbrt(0.4122214708 * r + 0.5363325363 * g + 0.0514459929 * b);
    const m = Math.cbrt(0.2119034982 * r + 0.6806995451 * g + 0.1073969566 * b);
    const s = Math.cbrt(0.0883024619 * r + 0.2817188376 * g + 0.6299787005 * b);
    const A = 1.9779984951 * l - 2.4285922050 * m + 0.4505937099 * s, B = 0.0259040371 * l + 0.7827717662 * m - 0.8086757660 * s;
    return { L: 0.2104542553 * l + 0.7936177850 * m - 0.0040720468 * s, C: Math.hypot(A, B), h: Math.atan2(B, A) };
}
function raw(L, C, h) {
    const A = C * Math.cos(h), B = C * Math.sin(h);
    const l = Math.pow(L + 0.3963377774 * A + 0.2158037573 * B, 3), m = Math.pow(L - 0.1055613458 * A - 0.0638541728 * B, 3), s = Math.pow(L - 0.0894841775 * A - 1.2914855480 * B, 3);
    return [4.0767416621 * l - 3.3077115913 * m + 0.2309699292 * s, -1.2684380046 * l + 2.6097574011 * m - 0.3413193965 * s, -0.0041960863 * l - 0.7034186147 * m + 1.7076147010 * s];
}
function rgb(L, C, h, a) {
    // Out of gamut: less chroma, never another hue
    let v = raw(L, C, h);
    for (let i = 0; i < 12 && v.some(x => x < -0.001 || x > 1.001); i++) { C *= 0.88; v = raw(L, C, h); }
    return Qt.rgba(gam(v[0]), gam(v[1]), gam(v[2]), a === undefined ? 1 : a);
}
// name: [L, C] for the dark and the light scheme. `sat` scales the chroma:
// tools are quiet, states speak up.
const ladder = {
    top:    [[0.375, 0.070], [0.975, 0.020]],   // the tile, lit from above
    bottom: [[0.235, 0.052], [0.900, 0.045]],
    deep:   [[0.175, 0.040], [0.820, 0.060]],   // recesses
    lo:     [[0.440, 0.085], [0.860, 0.065]],   // the object: shadow, body, light
    mid:    [[0.560, 0.105], [0.765, 0.095]],
    hi:     [[0.700, 0.125], [0.660, 0.125]],
    glow:   [[0.860, 0.120], [0.560, 0.145]],   // what shines or moves
    sub:    [[0.840, 0.045], [0.430, 0.070]],
    ink:    [[0.985, 0.010], [0.230, 0.050]] };
function make(color, light, sat) {
    const c = lch(color);
    // Yellow turns to olive in the dark. Painters go to amber there, and with
    // a yellow that is nearly green, to green
    const d = c.h - 1.86, bend = Math.exp(-d * d / 0.16) * Math.tanh(d * 5) * 0.62;
    const k = (sat === undefined ? 1 : sat) * Math.min(1, c.C / 0.07), o = { h: c.h, k: k, light: light };
    for (const n in ladder) { const v = ladder[n][light ? 1 : 0]; o[n] = rgb(v[0], v[1] * k * (1 + 0.35 * Math.abs(bend)), c.h + bend * Math.max(0, 0.86 - v[0]) / 0.6); }
    return o;
}
function alpha(c, a) { return Qt.rgba(c.r, c.g, c.b, a); }
