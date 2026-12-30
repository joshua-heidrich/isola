// Small switch of the quick settings grid: glyph over a word. The whole
// tile fills with the accent while on; the glyph gives a little kick on
// every switch.
import QtQuick
import QtQuick.Effects
import QtQuick.Layouts
import "../../theme"
import ".."

Plate {
    id: tile

    property string icon: ""
    property string label: ""
    property string logo: ""            // an SVG instead of the glyph
    property bool on: false
    property color tone: Theme.fill     // what it is made of while on
    signal clicked()

    Layout.fillWidth: true
    Layout.preferredWidth: 1
    implicitHeight: Theme.liquid ? 88 : Theme.milk ? 84 : 74
    radius: Theme.cardRadius
    color: on && !Theme.milk ? tone : Theme.card
    Opening { id: opening; on: tile.on; color: tile.tone; from: 0.40 * tile.height }
    // (milk: written in full as long as there is clear glass below it, and only then paler again)
    readonly property bool inked: Theme.milk ? on || opening.way > 0.2 : on
    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
    scale: area.pressed ? 0.94 : 1
    Behavior on scale { Spring { kind: "press" } }
    readonly property bool glyphic: Theme.skin.glyphic ?? false
    emblem: glyphic ? icon : ""; emblemAt: "center"; near: area.containsMouse
    HoverGlow { onAccent: tile.on; reach: 110 }

    onOnChanged: if (visible) kick.restart()
    onIconChanged: if (visible) kick.restart()

    Column {
        anchors.horizontalCenter: parent.horizontalCenter
        y: tile.glyphic ? parent.height - height - 9 : (parent.height - height) / 2
        spacing: Theme.liquid ? 0 : 3
        Text {
            id: glyph
            anchors.horizontalCenter: parent.horizontalCenter
            visible: !tile.glyphic
            text: tile.logo !== "" ? " " : tile.icon
            Image { id: mark; visible: false; source: tile.logo; sourceSize: Qt.size(56, 56); width: 28; height: 28 }
            MultiEffect {
                visible: tile.logo !== ""
                anchors.centerIn: parent
                width: 28; height: 28
                source: mark
                colorization: 1
                colorizationColor: Qt.rgba(glyph.color.r, glyph.color.g, glyph.color.b, 1)
                opacity: glyph.color.a
            }
            color: tile.inked ? Theme.accentFg : Theme.idle
            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            font { family: Theme.font; pixelSize: Theme.liquid ? 46 : Theme.milk ? 28 : 24 }
            SequentialAnimation {
                id: kick
                NumberAnimation { target: glyph; property: "scale"; to: 0.78; duration: 60; easing.type: Easing.OutCubic }
                Spring { target: glyph; property: "scale"; to: 1; kind: "pop" }
            }
        }
        Text {
            anchors.horizontalCenter: parent.horizontalCenter
            text: tile.label
            color: tile.inked ? Theme.accentFg : tile.glyphic ? Theme.text : Theme.textDim
            Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
            font { family: Theme.eyebrowFont; pixelSize: Theme.fontEyebrow; bold: tile.on || tile.glyphic }
        }
    }
    MouseArea { id: area; anchors.fill: parent; hoverEnabled: true; onClicked: tile.clicked() }
}
