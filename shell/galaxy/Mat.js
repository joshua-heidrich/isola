.pragma library
// The materials: hull plates, light, and the worlds.
const hull = { hi: "#a9c0d6", lit: "#6f8aa5", mid: "#43586d", lo: "#263442", deep: "#0f161e" };
const beam = { hi: "#e4f6ff", lit: "#8fd2ff", mid: "#3f95d8", lo: "#1b4d7c" };
// Lit side, body, dark side, bands, air
const worlds = [
    { a: "#ffc48a", b: "#c2552a", c: "#43140c", d: "#7d2a16", air: "#ff8a4a" },     // lava
    { a: "#ffe9b4", b: "#d29a55", c: "#523115", d: "#a8713a", air: "#ffcf8a" },     // desert
    { a: "#d6f0a0", b: "#5e9a48", c: "#143220", d: "#2f6e8e", air: "#a5f0b0" },     // jungle
    { a: "#c6ecff", b: "#3d86c8", c: "#0e2748", d: "#5aa05a", air: "#8fd2ff" },     // temperate
    { a: "#b8fff0", b: "#2c9aa6", c: "#0a2e3c", d: "#1f6f92", air: "#86f4e6" },     // water
    { a: "#ffffff", b: "#a9c8e2", c: "#2c4360", d: "#7fa4c8", air: "#d8f0ff" },     // ice
    { a: "#ffe2c0", b: "#d08c62", c: "#4a2620", d: "#f2c9a0", air: "#ffc8a0" },     // gas
    { a: "#e6d0ff", b: "#8a63c8", c: "#291848", d: "#b48ae6", air: "#c8a2ff" },     // storm
    { a: "#ffd0d8", b: "#c04a68", c: "#3c1022", d: "#8a2c48", air: "#ff8aa6" } ];
function alpha(c, a) { c = Qt.color(c); return Qt.rgba(c.r, c.g, c.b, a); }
function mix(a, b, k) { a = Qt.color(a); b = Qt.color(b); return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, a.a + (b.a - a.a) * k); }
// A band around a ball of radius r between two latitudes, bent and waved
function band(r, y0, y1, bend, wave, at) {
    const N = 14, x0 = Math.sqrt(Math.max(0, r * r - y0 * y0)), x1 = Math.sqrt(Math.max(0, r * r - y1 * y1)); let p = "";
    const pt = (y, x, u, s) => { const yy = y + bend * (1 - u * u) + wave * Math.sin(u * 7 + at + s) * (1 - u * u); const m = Math.sqrt(Math.max(0, r * r - yy * yy)); return Math.max(-m, Math.min(m, x * u)).toFixed(2) + " " + yy.toFixed(2); };
    for (let i = 0; i <= N; i++) p += (i ? "L" : "M") + pt(y0, x0, 2 * i / N - 1, 0);
    for (let i = N; i >= 0; i--) p += "L" + pt(y1, x1, 2 * i / N - 1, 1.7);
    return p + "Z";
}
function star(i, w, h) { const x = (Math.sin(i * 127.1) * 43758.5453) % 1, y = (Math.sin(i * 311.7) * 24634.6345) % 1, z = (Math.sin(i * 74.7) * 9631.77) % 1; return { x: Math.abs(x) * w, y: Math.abs(y) * h, s: 0.7 + 1.3 * Math.abs(z) * Math.abs(z), o: 0.25 + 0.65 * Math.abs(z) }; }
