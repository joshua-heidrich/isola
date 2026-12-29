import QtQuick
import "Mat.js" as M
Item {
    id: f
    property string text
    property color color: "#f2f8ff"
    property real size: 19
    width: 0; height: 0
    visible: !(parent?.tile?.bare ?? false)
    Text { x: -width / 2; y: -height / 2; text: f.text; color: f.color; style: Text.Outline; styleColor: "#b003080e"; font { family: "DejaVu Sans Condensed"; pixelSize: f.size; weight: Font.Bold; letterSpacing: -0.3 } }
}
