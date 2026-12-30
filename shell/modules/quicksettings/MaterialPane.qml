// A pane of a material on a WallThumb: glass (milk, or clear for the designs) and blur show what
// is behind, solid has a frame, flat has none.
import QtQuick
import Quickshell.Widgets
import "../../theme"

Item {
    id: pane

    property string material: "glass"
    property bool milky: true
    property string wall: ""
    property real radius: 11
    property bool frameless: false      // a pill has no frame, whatever it is made of
    readonly property bool sheer: material === "glass" || material === "blur"
    readonly property bool clear: material === "glass" && !milky
    readonly property color ink: Theme.lightBase ? "#000000" : "#ffffff"
    default property alias over: top.data

    ClippingRectangle {
        anchors.fill: parent
        visible: pane.sheer
        radius: pane.radius
        color: "transparent"
        Image {
            x: -pane.x; y: -pane.y
            width: pane.parent ? pane.parent.width : 0
            height: pane.parent ? pane.parent.height : 0
            source: pane.sheer && pane.wall !== "" ? "file://" + pane.wall : ""
            sourceSize.width: pane.clear ? 640 : 12
            fillMode: Image.PreserveAspectCrop
            asynchronous: true
        }
        Rectangle { anchors.fill: parent; color: Qt.alpha(Theme.base, pane.material === "blur" ? 0.62 : pane.clear ? 0.16 : Theme.lightBase ? 0.62 : 0.24) }
        Rectangle { anchors.fill: parent; visible: pane.milky && pane.material === "glass"; color: Qt.rgba(1, 1, 1, 0.08) }
    }
    Rectangle {
        anchors.fill: parent
        radius: pane.radius
        color: pane.sheer ? "transparent" : Theme.highContrast ? Theme.base : Theme.themeBg
        border {
            width: pane.material === "solid" ? (pane.frameless ? 0 : 3) : pane.sheer ? 1 : 0
            color: pane.material === "solid" ? Theme.solidAccent : Qt.rgba(1, 1, 1, pane.material === "glass" ? 0.34 : 0.14)
        }
    }
    Item { id: top; anchors.fill: parent }
}
