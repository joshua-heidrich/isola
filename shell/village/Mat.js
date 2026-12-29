.pragma library
// The materials: every drawing here is made of these.
const gold = { hi: "#ffedb8", lit: "#ecc463", mid: "#bb8431", lo: "#7a4e18", deep: "#3a220a" };
const wood = { hi: "#b07c46", lit: "#8a5a2e", mid: "#673f1f", lo: "#452913", deep: "#22130a" };
const stone = { hi: "#e2dccb", lit: "#bcb4a1", mid: "#8f8878", lo: "#625c51", deep: "#35312b" };
const page = { hi: "#fbf0d2", lit: "#efdcae", mid: "#d6b97f", lo: "#a8834a", ink: "#3a2411" };
const roman = ["", "I", "II", "III", "IV", "V", "VI", "VII", "VIII", "IX", "X"];
function alpha(c, a) { c = Qt.color(c); return Qt.rgba(c.r, c.g, c.b, a); }
function mix(a, b, k) { a = Qt.color(a); b = Qt.color(b); return Qt.rgba(a.r + (b.r - a.r) * k, a.g + (b.g - a.g) * k, a.b + (b.b - a.b) * k, a.a + (b.a - a.a) * k); }
// A tower: battlements on top, straight down
function tower(x0, x1, top, foot, n, h) {
    const s = (x1 - x0) / (2 * n - 1), c = h === undefined ? 3 : h;
    let p = "M" + x0 + " " + foot + "V" + top;
    for (let i = 0; i < 2 * n - 1; i++) p += "H" + (x0 + s * (i + 1)).toFixed(2) + (i < 2 * n - 2 ? "V" + (i % 2 ? top : top + c) : "");
    return p + "V" + foot + "Z";
}
