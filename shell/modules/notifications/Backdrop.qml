// The picture of an app as the ground of its card: large, cut by the left edge
// and gone towards the words. An app without one is stood for by its letter.
import QtQuick
import QtQuick.Effects
import Quickshell.Widgets
import "../../theme"
import ".."

ClippingRectangle {
    id: back
    property string source: ""
    property string letter: ""
    property bool near: false
    color: "transparent"
    Item {
        id: art
        readonly property real side: Math.min(118, back.height * 1.16)
        x: -0.14 * side; width: side; height: side
        y: Math.min((back.height - side) / 2, 10)
        rotation: -7 + (back.near ? 4 : 0)
        scale: back.near ? 1.06 : 1
        Behavior on rotation { Spring { kind: "pop" } }
        Behavior on scale { Spring { kind: "pop" } }
        opacity: back.source !== "" ? 0.85 : 0.5
        layer.enabled: true
        layer.effect: MultiEffect { maskEnabled: true; maskSource: fade; maskThresholdMin: 0.5; maskSpreadAtMin: 1 }
        ClippingRectangle {
            anchors.fill: parent; radius: 0.22 * width; color: "transparent"
            Image { anchors.fill: parent; source: back.source; sourceSize: Qt.size(240, 240); fillMode: Image.PreserveAspectCrop; asynchronous: true; smooth: true }
        }
        Text { visible: back.source === ""; anchors.centerIn: parent; anchors.horizontalCenterOffset: 8; text: back.letter; color: Theme.accent; font { family: Theme.font; pixelSize: parent.side * 0.95; bold: true } }
    }
    Item { id: fade; visible: false; layer.enabled: true; width: art.width; height: art.height
        Rectangle { anchors.fill: parent; gradient: Gradient { orientation: Gradient.Horizontal; GradientStop { position: 0.35; color: "white" } GradientStop { position: 0.95; color: "transparent" } } } }
}
