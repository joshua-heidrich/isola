// A figure as on a poster: fat, white, with a dark edge.
import QtQuick
import "Mat.js" as M
Item {
    id: f
    property string text
    property color color: "#ffffff"
    property color edge: "#3a0716"
    property real size: 21
    width: 0; height: 0
    visible: !(parent?.tile?.bare ?? false)
    Repeater { model: 8; Text { required property int index; readonly property real a: index * Math.PI / 4; x: -width / 2 + 1.5 * Math.cos(a); y: -height / 2 + 1.5 * Math.sin(a) + 0.5; text: f.text; color: f.edge; font: front.font } }
    Text { id: front; x: -width / 2; y: -height / 2; text: f.text; color: f.color; font { family: "Lilita One"; pixelSize: f.size } }
}
