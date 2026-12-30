// The round icon at the head of a quick settings card. It alone carries the
// on state in the accent, the card around it stays quiet. With `clickable`
// it is a button of its own (Bluetooth: power on and off).
import QtQuick
import "../../theme"
import ".."

Plate {
    id: disc

    property string icon: ""
    property bool on: false
    property bool clickable: false
    property bool sunk: false          // the card around it is filled itself
    readonly property bool lit: clickable && area.containsMouse
    signal clicked()

    implicitWidth: Theme.liquid ? 54 : 46
    implicitHeight: 46
    radius: Theme.pill
    // (milk: a third chip on a lit one would be one too many to tell apart)
    color: sunk || Theme.milk && !on ? Qt.rgba(0, 0, 0, 0) : on ? Theme.fill : Theme.veil(Theme.text, 0.10)
    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
    scale: area.pressed ? 0.88 : 1
    Behavior on scale { Spring { kind: "press" } }
    HoverGlow { active: disc.clickable; onAccent: disc.on; reach: 60 }

    Text {
        anchors.centerIn: parent
        text: disc.icon
        color: disc.on || disc.sunk ? Theme.accentFg : Theme.idle
        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        font { family: Theme.font; pixelSize: Theme.liquid ? 46 : 22 }
    }
    MouseArea {
        id: area
        anchors.fill: parent
        anchors.margins: -5
        enabled: disc.clickable
        hoverEnabled: true
        onClicked: disc.clicked()
    }
}
