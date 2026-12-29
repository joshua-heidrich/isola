.pragma library
// Paint, brass and velvet, and the shapes a circus is made of.
const red = "#dd2c46", cream = "#fff2d6", gold = "#ffc93c", teal = "#12a79b", blue = "#2f7fe0", navy = "#1b1547", purple = "#7a3fd6", pink = "#ff6fae", green = "#46b04a", orange = "#ff8a2b";
const brass = { hi: "#fff0b0", lit: "#ffcf4f", mid: "#d6962a", lo: "#8a5212", deep: "#4a2806" };
const velvet = { hi: "#ff5a6e", lit: "#d3253f", mid: "#a01230", lo: "#5e0820", deep: "#300312" };
const paints = [red, gold, teal, blue, pink, purple, green, orange];
function alpha(c, a) { c = Qt.color(c); return Qt.rgba(c.r, c.g, c.b, a); }
function mix(a, b, k) { a = Qt.color(a); b = Qt.color(b); return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, a.a + (b.a - a.a) * k); }
// n rays of light out of the origin
function rays(n, r) {
    let p = ""; const s = Math.PI / n;
    for (let i = 0; i < n; i++) { const a = 2 * i * s; p += "M0 0L" + (Math.cos(a) * r).toFixed(1) + " " + (Math.sin(a) * r).toFixed(1) + "L" + (Math.cos(a + s) * r).toFixed(1) + " " + (Math.sin(a + s) * r).toFixed(1) + "Z"; }
    return p;
}
function star(r, k, n) {
    let p = ""; n = n || 5; k = k || 0.45;
    for (let i = 0; i < 2 * n; i++) { const a = -Math.PI / 2 + i * Math.PI / n, q = i % 2 ? r * k : r; p += (i ? "L" : "M") + (Math.cos(a) * q).toFixed(2) + " " + (Math.sin(a) * q).toFixed(2); }
    return p + "Z";
}
// The line along a rounded rectangle, m from its edge
function rim(w, h, r, m) {
    const q = Math.max(0.1, r - m), a = "A" + q + " " + q + " 0 0 1 ";
    return "M" + (m + q) + " " + m + "H" + (w - m - q) + a + (w - m) + " " + (m + q) + "V" + (h - m - q) + a + (w - m - q) + " " + (h - m) + "H" + (m + q) + a + m + " " + (h - m - q) + "V" + (m + q) + a + (m + q) + " " + m + "Z";
}
function around(w, h, r, m) { const q = Math.max(0.1, r - m); return 2 * (w - 2 * m - 2 * q) + 2 * (h - 2 * m - 2 * q) + 2 * Math.PI * q; }
// A row of n scallops of width s and depth d, from the origin to the right
function scallops(n, s, d) { let p = "M0 0"; for (let i = 0; i < n; i++) p += "V0C" + (i * s) + " " + (d * 1.33) + " " + ((i + 1) * s) + " " + (d * 1.33) + " " + ((i + 1) * s) + " 0"; return p + "Z"; }
function rnd(i) { const s = Math.sin((i + 1) * 127.1) * 43758.5453; return s - Math.floor(s); }
