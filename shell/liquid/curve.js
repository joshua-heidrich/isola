// A thread through points {x, y}, left to right, as an SVG path. It never turns
// back, however unevenly the points lie.
.pragma library

function through(p) {
    if (p.length < 2) return "";
    const slope = p.map((x, i) => {
        const a = p[Math.max(0, i - 1)], b = p[Math.min(p.length - 1, i + 1)];
        const left = i > 0 ? (x.y - a.y) / Math.max(1, x.x - a.x) : 0, right = i < p.length - 1 ? (b.y - x.y) / Math.max(1, b.x - x.x) : 0;
        // level at a peak, else towards the neighbours, but never so steep that it overshoots
        if (left * right <= 0) return 0;
        const m = (b.y - a.y) / Math.max(1, b.x - a.x), most = 3 * Math.min(Math.abs(left), Math.abs(right));
        return Math.max(-most, Math.min(most, m));
    });
    let t = "M " + p[0].x + " " + p[0].y;
    for (let i = 0; i < p.length - 1; i++) {
        const b = p[i], c = p[i + 1], third = (c.x - b.x) / 3;
        t += " C " + (b.x + third) + " " + (b.y + slope[i] * third) + " " + (c.x - third) + " " + (c.y - slope[i + 1] * third) + " " + c.x + " " + c.y;
    }
    return t;
}
