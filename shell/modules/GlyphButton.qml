// =============================================================================
// Glyph button: a Nerd Font glyph (or a word) on a quiet disc, hover light, press scale and an `active` accent state. Used for transport
// controls, calendar arrows and the capture quality toggle.
// =============================================================================
import QtQuick
import QtQuick.Layouts
import "../theme"

Text {
    id: glyph

    property bool active: false
    property int hitMargin: 8
    signal clicked()

    // The disc is wider than the glyph: a layout leaves room for it
    Layout.leftMargin: (disc.width - implicitWidth) / 2
    Layout.rightMargin: (disc.width - implicitWidth) / 2

    color: active ? (Theme.milk ? Theme.accentFg : Theme.accent)
        : (area.containsMouse ? Theme.text : Theme.textDim)
    Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
    font { family: Theme.font; pixelSize: 22 }
    scale: area.pressed ? 0.85 : 1
    Behavior on scale { NumberAnimation { duration: Theme.animFast; easing.type: Easing.OutCubic } }

    // The button's surface: a disc, or a capsule around a word
    Plate {
        id: disc
        glassSelected: glyph.active || selectionFade.running
        z: -1
        anchors.centerIn: parent
        height: glyph.implicitHeight + 10
        width: Math.max(height, glyph.implicitWidth + 24)
        radius: height / 2
        color: Theme.milk && glyph.active ? Theme.fill : Theme.veil(Theme.textDim, 0.10)
        Behavior on color { ColorAnimation { id: selectionFade; duration: Theme.animBase; easing.type: Easing.OutCubic } }
        HoverGlow { watch: glyph; margin: glyph.hitMargin; reach: 70 }
    }
    MouseArea {
        id: area
        anchors.centerIn: parent
        width: Math.max(disc.width, glyph.width + 2 * glyph.hitMargin)
        height: Math.max(disc.height, glyph.height + 2 * glyph.hitMargin)
        hoverEnabled: true
        onClicked: glyph.clicked()
    }
}
