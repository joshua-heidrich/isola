// =============================================================================
// The state of a pill that is a button too: an icon with an optional number.
// While the pill is hovered the icon turns into that of the action; under the
// pointer both sit in an accent field (milk: one where the glass clears) as tall as the pill: straight where the pill goes on, and its cap where
// the pill starts (`first`, `leftPad` reaches the edge). It lies around the
// content, so nothing moves. On milk the field opens from the pointer to both
// sides, and closes to where the pointer left it.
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
        property real from: 0            // where the pointer came in or left
        property real wide: btn.hot ? 1 : 0
        Behavior on wide { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        readonly property real begin: Theme.milk ? from * (1 - wide) : 0
        anchors.verticalCenter: parent.verticalCenter
        x: area.x + begin
        width: area.width * (Theme.milk ? wide : 1)
        height: btn.pillHeight
        topLeftRadius: btn.first ? Math.max(0, height / 2 - begin) : 0
        bottomLeftRadius: topLeftRadius
        Behavior on topLeftRadius { enabled: !Theme.milk; NumberAnimation { duration: Theme.animSheet; easing.type: Easing.OutCubic } }
        color: Theme.milk ? Theme.cleared : Theme.fill
        EdgeSpill { side: -1; visible: !btn.first }
        EdgeSpill { side: 1 }
        opacity: btn.hot || Theme.milk ? 1 : 0
        visible: opacity > 0 && width > 1
        Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
    }
    component Label: Text {
        color: btn.ink
        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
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
            id: glyphs
            implicitWidth: glyph.implicitWidth
            implicitHeight: glyph.implicitHeight
            // (what is hardly there yet cannot be told from the color of the glass: milk.frag)
            property real swap: btn.offered ? 1 : 0
            Behavior on swap { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }
            function part(k) { return k < 0.07 ? 0 : k; }
            Label { id: glyph; text: btn.icon; opacity: glyphs.part(1 - glyphs.swap) }
            Label { anchors.centerIn: parent; text: btn.actionIcon; opacity: glyphs.part(glyphs.swap) }
        }
        Label { text: btn.label; visible: text !== "" }
    }
    MouseArea {
        id: area
        anchors.verticalCenter: parent.verticalCenter
        x: -btn.leftPad
        width: btn.width + btn.leftPad + btn.rightPad
        height: btn.pillHeight
        hoverEnabled: true
        // (half open it stays where it opened from, or it would jump)
        onContainsMouseChanged: if (capsule.wide < 0.02 || capsule.wide > 0.98) capsule.from = Math.max(0, Math.min(width, mouseX))
        enabled: btn.actionIcon !== ""      // else the pill below takes the click
        // A disabled MouseArea still sets its cursor
        cursorShape: enabled ? Qt.PointingHandCursor : Qt.ArrowCursor
        onClicked: btn.clicked()
    }
}
