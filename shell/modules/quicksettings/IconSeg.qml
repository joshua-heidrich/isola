// Icon button of a row (power actions): a bare icon at rest, its capsule
// fades in lit under the pointer; the `on` state fills it.
import QtQuick
import "../../theme"
import ".."

Item {
    id: iseg

    property string icon: ""
    property bool on: false
    property color fillColor: Theme.fill
    property color idleColor: Theme.text
    property color litColor: idleColor     // under the pointer
    property color onColor: Theme.accentFg
    property string armedText: ""
    property int fontPx: Theme.islandFontSize + 4
    signal clicked()

    height: parent.height

    Rectangle {
        anchors.centerIn: parent
        width: iseg.width - 10
        height: iseg.height
        radius: Theme.pill
        color: iseg.on ? iseg.fillColor
            : Theme.veil(Theme.textDim, glow.lit ? 0.14 : 0)
        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        HoverGlow { id: glow; watch: iseg; onAccent: iseg.on; reach: 90 }
    }
    Row {
        anchors.centerIn: parent
        spacing: 8
        Text {
            text: iseg.icon
            color: iseg.on ? iseg.onColor : glow.lit ? iseg.litColor : iseg.idleColor
            font { family: Theme.font; pixelSize: iseg.fontPx }
            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        }
        Text {
            visible: iseg.armedText !== "" && iseg.on
            anchors.verticalCenter: parent.verticalCenter
            text: iseg.armedText
            color: iseg.onColor
            font { family: Theme.font; pixelSize: Theme.islandFontSize - 1; bold: true }
        }
    }
    MouseArea {
        anchors.fill: parent
        hoverEnabled: true
        onClicked: iseg.clicked()
    }
}
