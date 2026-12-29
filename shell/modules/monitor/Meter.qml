// Horizontal level meter: quiet track, animated accent fill (`frac` 0..1)
import QtQuick
import "../../theme"

Item {
    id: meter

    property real frac: 0
    property color fill: Theme.accent

    implicitHeight: 8

    Plate {
        kind: "sunk"
        anchors.fill: parent
        radius: 4
        color: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.10)
    }
    Plate {
        kind: "fill"
        width: Math.max(parent.height, parent.width * Math.max(0, Math.min(1, meter.frac)))
        height: parent.height
        radius: 4
        color: meter.fill
        Behavior on width { NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
        Behavior on color { ColorAnimation { duration: 300; easing.type: Easing.OutCubic } }
    }
}
