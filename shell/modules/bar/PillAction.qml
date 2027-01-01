// =============================================================================
// The state of a pill that is a button too: an icon with an optional number.
// While the pill is hovered the icon turns into that of the action; under the
// pointer both sit in an accent field as tall as the pill: straight where the pill goes on, and its cap where
// the pill starts (`first`, `leftPad` reaches the edge). It lies around the
// content, so nothing moves. On milk that field is the light of the pill itself,
// dyed in the color of the state, and icon and number are holes in it (Hotspot.tone).
// Over the fill of work under way (`filled`) it is the plain light: a dye on a dye cannot be told apart.
// =============================================================================
import QtQuick
import "../../theme"
import ".."

Item {
    id: btn

    property string icon: ""
    property string label: ""
    property string actionIcon: ""      // "" = no action right now, just the state
    property color fg: Theme.text
    property bool hinted: false         // the pill around it is hovered
    property real pillHeight: 44
    property bool filled: false         // the progress lies behind it
    property bool first: false          // nothing before it in the pill
    property real leftPad: 17
    property real rightPad: 17
    readonly property bool over: area.containsMouse
    readonly property bool hot: actionIcon !== "" && over
    readonly property bool offered: actionIcon !== "" && (hinted || over)
    readonly property color ink: hot && !Theme.milk ? Theme.accentFg : fg
    signal clicked()

    // Room for a capsule instead of a circle around a lone icon
    readonly property real side: label === "" && actionIcon !== "" ? 7 : 0
    implicitWidth: row.implicitWidth + 2 * side
    implicitHeight: row.implicitHeight

    Rectangle {
        id: capsule
        anchors.verticalCenter: parent.verticalCenter
        x: -btn.leftPad
        width: btn.width + btn.leftPad + btn.rightPad
        height: btn.pillHeight
        topLeftRadius: btn.first ? height / 2 : 0
        bottomLeftRadius: topLeftRadius
        Behavior on topLeftRadius { NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }
        color: Theme.fill
        EdgeSpill { side: -1; visible: !btn.first }
        EdgeSpill { side: 1 }
        opacity: btn.hot && !Theme.milk ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
    }
    component Label: Text {
        color: btn.ink
        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        Behavior on opacity { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
        font { family: Theme.font; pixelSize: Theme.fontSize + 1; bold: true }
    }
    Row {
        id: row
        x: btn.side
        spacing: 11
        scale: area.pressed ? 0.88 : 1
        Behavior on scale { Spring { kind: "press" } }
        // Both icons crossfade in place
        Item {
            implicitWidth: glyph.implicitWidth
            implicitHeight: glyph.implicitHeight
            Label { id: glyph; text: btn.icon; opacity: btn.offered ? 0 : 1 }
            Label { anchors.centerIn: parent; text: btn.actionIcon; opacity: btn.offered ? 1 : 0 }
        }
        Label { text: btn.label; visible: text !== "" }
    }
    Hotspot {
        id: area
        anchors { fill: capsule; leftMargin: 0; rightMargin: 0 }
        lights: Theme.milk
        tone: btn.filled ? "transparent" : btn.fg
        enabled: btn.actionIcon !== ""      // else the pill below takes the click
        onClicked: btn.clicked()
    }
}
