// A sign drawn with one fine line, for where it is large: the glyphs of the icon font are made for the size of a
// letter, and as large as a hand they are coarse. Drawn in full color and thinned out as a whole, so that lines which
// cross are no denser there: milk.frag reads the alpha.
import QtQuick
import "../../theme"

Image {
    property string name: ""            // globe | wifi | bluetooth
    property color color: Theme.text
    property real size: 56
    property real line: 4.6             // of 64

    readonly property var lines: ({
        globe: "M7 32a25 25 0 1 0 50 0a25 25 0 1 0-50 0M32 7C18 20 18 44 32 57C46 44 46 20 32 7ZM7 32H57",
        wifi: "M6 25c15-14 37-14 52 0M15 35c10-9.500 24-9.500 34 0M24 45c5-4.500 11-4.500 16 0M32 54v0.010",
        bluetooth: "M17 18L46 44L32 57V7L46 20L17 46"
    })
    width: size; height: size
    // (twice as fine as it is shown: a sheet has a scale of its own)
    sourceSize: Qt.size(2 * size, 2 * size)
    mipmap: true
    opacity: color.a
    source: lines[name] === undefined ? "" : "data:image/svg+xml;utf8," + encodeURIComponent(
        `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><path d="${lines[name]}" fill="none" stroke="${Qt.rgba(color.r, color.g, color.b, 1)}" stroke-width="${line}" stroke-linecap="round" stroke-linejoin="round"/></svg>`)
}
