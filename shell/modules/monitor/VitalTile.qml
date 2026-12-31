// One vital in the Activity sheet's left rail: eyebrow, live number,
// detail line and its flowing two-minute sparkline below. No card of its own - the
// selected tile sits on the tab of the detail panel (TabPanel; milk: on a pane like
// that of the panel, Monitor.qml), the others stand on the sheet and only take a faint wash on hover.
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."

Item {
    id: tile

    property string label: ""
    property string value: ""
    property string detail: ""
    property var hist: []
    property var hist2: []
    property real fixedMax: 0
    property real minMax: 1
    property real maxCap: 0
    property int unitBase: 1
    property int capacity: 120
    property bool on: false
    property real alarm: 0              // how bad it is, as in Theme.level()
    // Clear of the panel's edge, as far as the tiles are from each other
    property real gutter: 12
    property real radius: Theme.slab(26)
    signal clicked()

    Layout.fillWidth: true
    Layout.fillHeight: true

    // Light for the tiles that are not on the tab
    HoverField {
        active: press.containsMouse && !tile.on
        anchors.rightMargin: tile.gutter
        radius: tile.radius
        reach: 260
    }

    Item {
        anchors.fill: parent
        anchors.rightMargin: tile.gutter
        scale: press.pressed ? 0.97 : 1
        Behavior on scale { Spring { kind: "press" } }

        ColumnLayout {
            id: words
            anchors { left: parent.left; right: parent.right; top: parent.top }
            anchors.leftMargin: 26
            anchors.rightMargin: 24
            anchors.topMargin: Math.max(6, Math.min(22, (tile.height - words.implicitHeight) / 2))
            spacing: 2
            Eyebrow { text: tile.label; accent: tile.on; color: accent ? Theme.accent : Theme.textDim; font.pixelSize: 12; font.letterSpacing: 2.5 }
            RollingText {
                Layout.topMargin: 4
                visible: Theme.milk
                text: visible ? tile.value : ""
                still: !Theme.glide
                color: tile.on || tile.alarm > 0.3 ? Theme.reading(tile.alarm, Theme.text) : Theme.textDim
                font { family: Theme.headFont; pixelSize: 42; weight: Font.ExtraBold }
            }
            BigText {
                Layout.topMargin: 4
                visible: !Theme.milk
                text: tile.value
                font.pixelSize: Theme.liquid ? 46 : 32
                color: tile.on ? (Theme.liquid ? Theme.accent : Theme.text) : Theme.liquid ? Theme.text : Theme.veil(Theme.text, 0.82)
                Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            }
            DimText { text: tile.detail; Layout.fillWidth: true }
        }

        Spark {
            anchors { left: parent.left; right: parent.right; bottom: parent.bottom }
            anchors.leftMargin: 26
            anchors.rightMargin: 24
            anchors.bottomMargin: 18
            height: tile.height - (Theme.liquid ? 146 : Theme.milk ? 140 : 130)
            visible: height >= 20       // a low screen: the numbers have the room
            values: tile.hist
            values2: tile.hist2
            fixedMax: tile.fixedMax
            minMax: tile.minMax
            maxCap: tile.maxCap
            unitBase: tile.unitBase
            capacity: tile.capacity
            stroke2: tile.on ? Theme.text : Theme.trace(Theme.text, 0.2)
            stroke: tile.on ? Theme.accent : Theme.textDim
            opacity: tile.on || Theme.milk ? 1 : 0.55
            Behavior on opacity { NumberAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        }
    }

    MouseArea {
        id: press
        anchors.fill: parent
        anchors.rightMargin: tile.gutter
        hoverEnabled: true
        onClicked: tile.clicked()
    }
}
