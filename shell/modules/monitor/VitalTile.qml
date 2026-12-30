// One vital in the Activity sheet's left rail: eyebrow, live number,
// detail line and its flowing two-minute sparkline below. No card of its own - the
// selected tile sits on the tab of the detail panel (TabPanel), the others
// stand on the sheet and only take a faint wash on hover.
import QtQuick
import QtQuick.Layouts
import "../../theme"
import ".."
import "../quicksettings"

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
    property Passage way: null          // milk: the piece of clear glass that all of them share
    property real alarm: 0              // how bad it is, as in Theme.level()
    // Clear of the panel's edge, as far as the tiles are from each other
    property real gutter: 12
    property real radius: Theme.corner(26)
    signal clicked()

    Layout.fillWidth: true
    Layout.fillHeight: true

    // Milk: a chip like the ones that lead to the pages of the settings
    // (what is written on it is in full strength from when the glass has come)
    readonly property bool inked: Theme.milk && (way ? glass.height > 0.5 * height : on)
    readonly property color ink: inked ? Theme.accentFg : Theme.text
    readonly property color inkDim: inked ? Theme.accentFg : Theme.textDim
    Plate {
        visible: Theme.milk
        anchors { fill: parent; rightMargin: tile.gutter }
        scale: press.pressed ? 0.97 : 1
        Behavior on scale { Spring { kind: "press" } }
        radius: tile.radius
        color: tile.on && !tile.way ? Theme.fill : Theme.card
        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
        Passing { id: glass; way: tile.way; origin: tile.y }
        HoverGlow { active: press.containsMouse; watch: press; onAccent: tile.on }
    }
    // Light for the tiles that are not on the tab
    HoverField {
        visible: !Theme.milk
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
            Eyebrow { text: tile.label; accent: tile.on && !Theme.milk; color: Theme.milk ? tile.inkDim : accent ? Theme.accent : Theme.textDim; font.pixelSize: 12; font.letterSpacing: 2.5 }
            RollingText {
                Layout.topMargin: 4
                visible: Theme.milk
                text: visible ? tile.value : ""
                still: !Theme.glide
                color: Theme.reading(tile.alarm, tile.ink)      // (on clear glass the material inks it)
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
            DimText { text: tile.detail; color: tile.inkDim; Layout.fillWidth: true }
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
            bare: Theme.milk && tile.on
            stroke: Theme.milk && tile.on ? Theme.accentFg : tile.on ? Theme.accent : Theme.textDim
            opacity: tile.on ? 1 : 0.55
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
