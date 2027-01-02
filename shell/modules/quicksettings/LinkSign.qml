// The signs of the connections. One weight for all three: strokes as heavy as the gaps between them are
// wide, round ends, no outline. Solid like the signs on the tiles below, but drawn for this size, where the
// glyphs of the icon font are coarse. Drawn in full color and thinned out as a whole, so that lines which
// cross are no denser there: milk.frag reads the alpha.
import QtQuick
import "../../theme"

Image {
    property string name: ""            // globe | wifi | bluetooth
    property color color: Theme.text
    property real size: 44

    // The parts that are drawn, and what is cut out of them
    readonly property var drawn: ({
        globe: `<circle cx="32" cy="32" r="27" fill="white"/>`,
        wifi: `<path d="M7.500 25.500C21.500 12 42.500 12 56.500 25.500M17.500 37C26 29 38 29 46.500 37" stroke="white" stroke-width="7.600"/><circle cx="32" cy="49.500" r="5.800" fill="white"/>`,
        bluetooth: `<path d="M15 18.800L48.500 45.200L32 57V7L48.500 18.800L15 45.200" stroke="white" stroke-width="7.200"/>`
    })
    readonly property var cut: ({
        globe: `<path d="M32 3C15 19 15 45 32 61M32 3C49 19 49 45 32 61M3 32H61" stroke="black" stroke-width="4.400"/>`
    })
    width: size; height: size
    // (twice as fine as it is shown: a sheet has a scale of its own)
    sourceSize: Qt.size(2 * size, 2 * size)
    mipmap: true
    opacity: color.a
    source: drawn[name] === undefined ? "" : "data:image/svg+xml;utf8," + encodeURIComponent(
        `<svg xmlns="http://www.w3.org/2000/svg" viewBox="0 0 64 64"><mask id="sign" maskUnits="userSpaceOnUse" x="0" y="0" width="64" height="64"><g fill="none" stroke-linecap="round" stroke-linejoin="round">${drawn[name]}${cut[name] ?? ""}</g></mask><rect width="64" height="64" fill="${Qt.rgba(color.r, color.g, color.b, 1)}" mask="url(#sign)"/></svg>`)
}
