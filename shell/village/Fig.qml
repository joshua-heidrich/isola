// A figure cut in roman capitals, centred on its place.
import QtQuick
import "Mat.js" as M
Item {
    id: f
    property string text
    property color color: M.page.hi
    property real size: 21
    property color shade: "#b0000000"
    width: 0; height: 0
    visible: !(parent?.tile?.bare ?? false)
    Text { x: -width / 2 + 0.6; y: -height / 2 + 1.4; text: f.text; color: f.shade; font: top.font }
    Text { id: top; x: -width / 2; y: -height / 2; text: f.text; color: f.color; font { family: "Isola Keep"; pixelSize: f.size; weight: Font.Bold } }
}
