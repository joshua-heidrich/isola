// =============================================================================
// The Isola logo for small sizes, in one color: sun, island and two of the
// three pills of its reflection, heavier than in assets/logo-mono.svg. The
// first one is no wider than the island: at this size a wider one turns the
// whole into a bell on a tray. On a 24 x 24 grid. `raised` lets the sun rise a little (hover).
// =============================================================================
import QtQuick
import QtQuick.Shapes
import "../theme"

Item {
    id: mark

    property real size: 24
    property color color: Theme.accent
    property bool raised: false
    readonly property real u: size / 24

    implicitWidth: size
    implicitHeight: size

    Rectangle {   // sun
        width: 6 * mark.u; height: width; radius: width / 2
        x: 9 * mark.u
        y: (mark.raised ? -1 : 0.2) * mark.u
        color: mark.color
        Behavior on y { Spring { kind: "press" } }
    }
    Shape {       // island
        anchors.fill: parent
        preferredRendererType: Shape.CurveRenderer
        ShapePath {
            fillColor: mark.color
            strokeWidth: -1
            scale: Qt.size(mark.u, mark.u)
            PathSvg { path: "M4.6 15.6a7.4 6.4 0 0 1 14.8 0a1 1 0 0 1-1 1H5.6a1 1 0 0 1-1-1z" }
        }
    }
    Repeater {    // reflection
        model: [{ y: 18.6, w: 14.8, o: 0.7 }, { y: 21.9, w: 8, o: 0.4 }]
        Rectangle {
            required property var modelData
            width: modelData.w * mark.u; height: 2 * mark.u; radius: height / 2
            x: (mark.size - width) / 2
            y: modelData.y * mark.u
            color: mark.color
            opacity: modelData.o
        }
    }
}
