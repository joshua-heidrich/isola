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
        anchors { left: parent.left; right: parent.right; verticalCenter: parent.verticalCenter }
        height: Theme.liquid ? 2 : parent.height
        radius: 4
        color: Theme.milk ? Theme.chip : Theme.trace(Theme.text, 0.10)
    }
    Plate {
        kind: "fill"
        width: Math.max(parent.height, parent.width * Math.max(0, Math.min(1, meter.frac)))
        height: parent.height
        radius: 4
        color: Theme.milk ? Theme.window(meter.fill) : meter.fill
        Behavior on width { enabled: Theme.glide; NumberAnimation { duration: 450; easing.type: Easing.OutCubic } }
        Behavior on color { enabled: Theme.glide; ColorAnimation { duration: 300; easing.type: Easing.OutCubic } }
    }
}
