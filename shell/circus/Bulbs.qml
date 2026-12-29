// Light bulbs along the edge of something, every other one lit. `run` 0..1
// passes the light on by one lamp.
import QtQuick
import "../tiles"
import "Mat.js" as M
Item {
    id: b
    property real r: 12                  // corner
    property real inset: 2.3
    property real size: 2.6
    property real gap: 8
    property real run: 0
    property color lit: "#fff6c8"
    property color dim: "#a86a1c"
    readonly property real long: M.around(width, height, r, inset)
    readonly property int n: Math.max(2, 2 * Math.round(long / gap / 2))
    readonly property string path: M.rim(width, height, r, inset)
    Vec { d: b.path; line: b.dim; w: b.size; dash: [0.01, b.long / b.n / b.size - 0.01] }
    Vec { d: b.path; line: M.alpha(b.lit, 0.35); w: b.size * 1.9; dash: [0.01, 2 * b.long / b.n / w - 0.01]; dashAt: 2 * b.run * b.long / b.n / w }
    Vec { d: b.path; line: b.lit; w: b.size; dash: [0.01, 2 * b.long / b.n / b.size - 0.01]; dashAt: 2 * b.run * b.long / b.n / b.size }
}
