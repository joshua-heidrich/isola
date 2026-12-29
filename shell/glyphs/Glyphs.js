.pragma library
// The drawings, on a field of 60 x 60 around the middle. Solid shapes in two
// weights: `a` is the body, `b` what stands back. `g` is the part that fills up
// when the glyph is a gauge, from the foot or, with `side`, from the left.
function f(v) { return Math.round(v * 100) / 100; }
function rr(x, y, w, h, r) { return "M" + f(x + r) + " " + y + "h" + f(w - 2 * r) + "a" + r + " " + r + " 0 0 1 " + r + " " + r + "v" + f(h - 2 * r) + "a" + r + " " + r + " 0 0 1 " + -r + " " + r + "h" + f(2 * r - w) + "a" + r + " " + r + " 0 0 1 " + -r + " " + -r + "v" + f(2 * r - h) + "a" + r + " " + r + " 0 0 1 " + r + " " + -r + "z"; }
function disc(x, y, r) { return "M" + f(x - r) + " " + y + "a" + r + " " + r + " 0 1 1 " + 2 * r + " 0a" + r + " " + r + " 0 1 1 " + -2 * r + " 0z"; }
// A line with round ends
function bar(x0, y0, x1, y1, w) {
    const l = Math.hypot(x1 - x0, y1 - y0), r = w / 2, nx = -(y1 - y0) / l * r, ny = (x1 - x0) / l * r;
    return "M" + f(x0 - nx) + " " + f(y0 - ny) + "L" + f(x1 - nx) + " " + f(y1 - ny) + "A" + r + " " + r + " 0 0 1 " + f(x1 + nx) + " " + f(y1 + ny) + "L" + f(x0 + nx) + " " + f(y0 + ny) + "A" + r + " " + r + " 0 0 1 " + f(x0 - nx) + " " + f(y0 - ny) + "Z";
}
// The same, bent around a point; degrees, 0 is to the right, clockwise
function arc(cx, cy, r, w, a0, a1) {
    const p = (q, a) => f(cx + q * Math.cos(a * Math.PI / 180)) + " " + f(cy + q * Math.sin(a * Math.PI / 180)), o = r + w / 2, i = r - w / 2, big = a1 - a0 > 180 ? 1 : 0;
    return "M" + p(o, a0) + "A" + o + " " + o + " 0 " + big + " 1 " + p(o, a1) + "A" + w / 2 + " " + w / 2 + " 0 0 1 " + p(i, a1) + "A" + i + " " + i + " 0 " + big + " 0 " + p(i, a0) + "A" + w / 2 + " " + w / 2 + " 0 0 1 " + p(o, a0) + "Z";
}
// A polygon with round corners
function poly(pts, r) {
    let d = "";
    for (let i = 0; i < pts.length; i++) {
        const p = pts[i], q = pts[(i + pts.length - 1) % pts.length], n = pts[(i + 1) % pts.length];
        const c = r * (p[2] ?? 1), u = Math.hypot(q[0] - p[0], q[1] - p[1]), v = Math.hypot(n[0] - p[0], n[1] - p[1]), k = Math.min(c / u, 0.5), m = Math.min(c / v, 0.5);
        d += (i ? "L" : "M") + f(p[0] + (q[0] - p[0]) * k) + " " + f(p[1] + (q[1] - p[1]) * k) + "Q" + p[0] + " " + p[1] + " " + f(p[0] + (n[0] - p[0]) * m) + " " + f(p[1] + (n[1] - p[1]) * m);
    }
    return d + "Z";
}
function cog(n, r0, r1, hole) {
    const pts = [], s = 2 * Math.PI / n;
    for (let i = 0; i < n; i++) for (const [a, r] of [[-0.29, r0], [-0.19, r1], [0.19, r1], [0.29, r0]]) pts.push([f(r * Math.cos((i + a) * s)), f(r * Math.sin((i + a) * s))]);
    return poly(pts, 2.4) + disc(0, 0, hole);
}
function many(n, make) { let d = ""; for (let i = 0; i < n; i++) d += make(i); return d; }
function turned(n, x, y, r0, r1, w) { return many(n, i => { const a = 2 * Math.PI * i / n; return bar(f(x + r0 * Math.cos(a)), f(y + r0 * Math.sin(a)), f(x + r1 * Math.cos(a)), f(y + r1 * Math.sin(a)), w); }); }

const shield = "M-2.6 -28.6Q0 -29.6 2.6 -28.6L21.6 -21.6Q25 -20.3 25 -16.6V-3C25 12.6 15.6 23.4 2.2 28.8Q0 29.7 -2.2 28.8C-15.6 23.4 -25 12.6 -25 -3V-16.6Q-25 -20.3 -21.6 -21.6Z";
const cloud = "M-16.5 19A12.5 12.5 0 0 1 -19.3 -5.7A16.5 16.5 0 0 1 11.4 -11.8A15.6 15.6 0 0 1 14 19Z";
const mug = "M-24 -9H16V11A14 14 0 0 1 2 25H-10A14 14 0 0 1 -24 11Z";
const all = {
    isola: { b: disc(6, -11, 14.5), a: "M-29 11C-18 10.4 -15 -8 -5.5 -8C1 -8 3 0.5 9 2C17 4 19 10.6 29 11Q30 11 29.4 12Q29 13 28 13H-28Q-29 13 -29.4 12Q-30 11 -29 11Z" + bar(-18, 19.5, 18, 19.5, 5) + bar(-9, 27, 9, 27, 4.6) },
    chip: { b: many(3, i => { const p = -11 + 11 * i; return bar(p, -28, p, -20, 4.6) + bar(p, 20, p, 28, 4.6) + bar(-28, p, -20, p, 4.6) + bar(20, p, 28, p, 4.6); }), c: rr(-21, -21, 42, 42, 9), g: rr(-21, -21, 42, 42, 9) },
    stick: { c: "M-25 -17H25A5 5 0 0 1 30 -12V-5A4 4 0 0 0 30 3V10A3 3 0 0 1 27 13H4A3 3 0 0 0 -2 13H-27A3 3 0 0 1 -30 10V3A4 4 0 0 0 -30 -5V-12A5 5 0 0 1 -25 -17Z",
        g: many(4, i => rr(-24.5 + 12.8 * i, -11.5, 10.6, 15, 2.6)), side: [-24.5, 24.5], b: many(8, i => i === 4 ? "" : bar(-24 + 6.85 * i, 17.5, -24 + 6.85 * i, 22, 4)) },
    blades: { a: many(5, i => { const t = i * 2 * Math.PI / 5, p = (x, y) => f(x * Math.cos(t) - y * Math.sin(t)) + " " + f(x * Math.sin(t) + y * Math.cos(t)); return "M" + p(-3.4, -6) + "C" + p(-6, -14) + " " + p(-2, -23) + " " + p(6.5, -23.4) + "C" + p(12.5, -23.4) + " " + p(14.5, -17) + " " + p(11.5, -12.5) + "C" + p(9, -9) + " " + p(6, -7) + " " + p(5.2, -3.6) + "Z"; }) + disc(0, 0, 5) },
    housing: { b: disc(0, 0, 29) },
    sheet: { b: "M-25 -5H25V17A9 9 0 0 1 16 26H-16A9 9 0 0 1 -25 17Z", a: "M-16 -22H16A9 9 0 0 1 25 -13V-8H-25V-13A9 9 0 0 1 -16 -22Z" + bar(-12, -28, -12, -22, 4.6) + bar(12, -28, 12, -22, 4.6) },
    dial: { b: disc(0, 0, 29) }, marks: { a: many(12, i => { const a = i * Math.PI / 6, r = i % 3 ? 25 : 23.4; return bar(f(r * Math.sin(a)), f(-r * Math.cos(a)), f(25.8 * Math.sin(a)), f(-25.8 * Math.cos(a)), 2.2); }) },
    cloud: { a: cloud }, sun: { a: disc(0, 0, 14.5), b: turned(8, 0, 0, 21.5, 26.5, 5) }, moon: { a: "M8 -26.5C-8.5 -28.5 -25 -16 -25 1.5C-25 17 -12.5 27.5 2 27.5C13 27.5 22 21 25.5 12C7 17.5 -8 5 -4.5 -11.5C-3 -18.5 1.5 -23.5 8 -26.5Z" },
    mist: { a: bar(-24, -8, 16, -8, 6) + bar(-14, 14, 25, 14, 6), b: bar(-12, -19, 12, -19, 6) + bar(-26, 3, 26, 3, 6) },
    drop: { a: bar(1.6, -4, -1.6, 4, 3.4) }, flake: { a: disc(0, 0, 2.5) }, bolt: { a: poly([[3, -13], [-8, 3], [-1, 3], [-4, 14], [8, -3], [1, -3]], 2) },
    bell: { a: "M0 -28.5C3 -28.5 4.8 -26.6 5 -24C13.6 -21.8 18.6 -14.4 18.6 -5C18.6 6.5 20.6 10 24.4 14.2C26.4 16.6 25 19.6 22 19.6H-22C-25 19.6 -26.4 16.6 -24.4 14.2C-20.6 10 -18.6 6.5 -18.6 -5C-18.6 -14.4 -13.6 -21.8 -5 -24C-4.8 -26.6 -3 -28.5 0 -28.5Z" }, clapper: { b: "M-8 23H8A8 7.4 0 0 1 -8 23Z" },
    shield: { c: shield, g: shield }, arrow: { a: poly([[-5.4, -29], [5.4, -29], [5.4, -8], [15.6, -8], [0, 8.6], [-15.6, -8], [-5.4, -8]], 3.6) },
    tray: { b: "M-28.5 4.5a4.3 4.3 0 0 1 8.6 0V12a7 7 0 0 0 7 7H12.9a7 7 0 0 0 7 -7V4.5a4.3 4.3 0 0 1 8.6 0V13A14.5 14.5 0 0 1 14 27.5H-14A14.5 14.5 0 0 1 -28.5 13Z" },
    seal: { b: many(1, () => { const p = []; for (let i = 0; i < 20; i++) { const a = i * Math.PI / 10, r = i % 2 ? 24.6 : 30; p.push([f(r * Math.sin(a)), f(-r * Math.cos(a))]); } return poly(p, 6); }) }, check: { a: bar(-11, 1.5, -3.2, 9.5, 6) + bar(-3.2, 9.5, 12, -8.5, 6), wind: true },
    alert: { c: poly([[0, -30], [31, 25], [-31, 25]], 11), a: bar(0, -9, 0, 5, 6.4) + disc(0, 15, 3.8) }, turn: { a: arc(0, 1, 21, 7, -50, 245) + poly([[8, -30], [23, -14.6], [2, -9.6]], 3), wind: true },
    pause: { a: rr(-17, -22, 12, 44, 4.5) + rr(5, -22, 12, 44, 4.5) }, play: { a: poly([[-15, -25], [25, 0], [-15, 25]], 7) },
    board: { b: rr(-30, -19, 60, 40, 9), a: many(5, i => rr(-24 + 10 * i, -13, 7.6, 7.4, 2.2)) + many(5, i => rr(-24 + 10 * i, -3, 7.6, 7.4, 2.2)) + rr(-24, 7, 7.6, 7.4, 2.2) + rr(-14, 7, 27.6, 7.4, 2.2) + rr(16, 7, 7.6, 7.4, 2.2) },
    lock: { a: rr(-21, -4, 42, 32, 9) + disc(0, 9.4, 4.2) + "" }, shackle: { b: "M-14.5 -4V-14.5A14.5 14.5 0 0 1 14.5 -14.5V-4H7.5V-14.5A7.5 7.5 0 0 0 -7.5 -14.5V-4Z" },
    mug: { c: mug, g: mug, b: "M18 -7H20A9.5 9.5 0 0 1 20 13H17.4C17.8 11.6 18 10 18 8.4H19.5A5 5 0 0 0 19.5 -2.4H18Z" }, steam: { a: "M-2 -29.4C2.6 -25.8 -2.8 -21.6 1.4 -16.6A2 2 0 0 1 -1.6 -14C-7.4 -20.6 -1.4 -24.4 -4.6 -26.8A2 2 0 0 1 -2 -29.4Z" },
    finder: { b: many(4, i => { const s = [[1, 1], [-1, 1], [-1, -1], [1, -1]][i], x = 27 * s[0], y = 24 * s[1]; return "M" + (x - 14 * s[0]) + " " + (y + 3 * s[1]) + "H" + (x - 7 * s[0]) + "A10 10 0 0 " + (s[0] * s[1] > 0 ? 0 : 1) + " " + (x + 3 * s[0]) + " " + (y - 7 * s[1]) + "V" + (y - 14 * s[1]) + "H" + (x - 3.4 * s[0]) + "V" + (y - 7 * s[1]) + "A3.6 3.6 0 0 " + (s[0] * s[1] > 0 ? 1 : 0) + " " + (x - 7 * s[0]) + " " + (y - 3.4 * s[1]) + "H" + (x - 14 * s[0]) + "Z"; }) }, lens: { a: disc(0, 0, 13) },
    wave0: { a: disc(0, 20, 5.6) }, wave1: { a: arc(0, 20, 16, 7, 225, 315) }, wave2: { a: arc(0, 20, 28.5, 7, 225, 315) }, wave3: { a: arc(0, 20, 41, 7, 225, 315) },
    net: { a: rr(-10.5, -27, 21, 17, 5) + rr(-28, 10, 19, 17, 5) + rr(9, 10, 19, 17, 5), b: "M-2.2 -10H2.2V-2.2H19A4.5 4.5 0 0 1 21 2V10H16.6V2.2H-16.6V10H-21V2A4.5 4.5 0 0 1 -19 -2.2H-2.2Z" },
    slash: { a: bar(-22, 24, 22, -24, 5) },
    blue: { a: bar(0, -26, 0, 26, 5.6) + bar(0, -26, 12.6, -13, 5.6) + bar(12.6, -13, -12.6, 13, 5.6) + bar(0, 26, 12.6, 13, 5.6) + bar(12.6, 13, -12.6, -13, 5.6), wind: true },
    gear: { a: cog(8, 20, 27, 9) }, geared: { b: cog(7, 9.4, 13.6, 4.4) },
    note: { a: "M-9 -19.4Q-9 -22.6 -6 -23.3L16.4 -28.2Q21 -29 21 -24.6V11.6A8.6 7.8 0 1 1 14.4 4.2V-11.6L-2.4 -8V18.6A8.6 7.8 0 1 1 -9 11.2Z" },
    horn: { a: "M-27 -9H-16L-3.4 -20.4Q0 -23.2 0 -18.6V18.6Q0 23.2 -3.4 20.4L-16 9H-27Q-29.6 9 -29.6 6.4V-6.4Q-29.6 -9 -27 -9Z" },
    prev: { a: poly([[14, -13], [-3, 0], [14, 13]], 3.4) + poly([[-1, -13], [-18, 0], [-1, 13]], 3.4) }, next: { a: poly([[-14, -13], [3, 0], [-14, 13]], 3.4) + poly([[1, -13], [18, 0], [1, 13]], 3.4) }
};
