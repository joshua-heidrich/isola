// A text that is as large as its ink: centred, it stands in the middle to the pixel, whatever
// room the font leaves around a sign or letterSpacing behind the last letter.
import QtQuick
import "../theme"

Item {
    id: ink

    property alias text: glyphs.text
    property alias color: glyphs.color
    property alias font: glyphs.font
    readonly property rect box: metrics.tightBoundingRect

    implicitWidth: box.width
    implicitHeight: box.height

    TextMetrics { id: metrics; font: glyphs.font; text: glyphs.text; renderType: glyphs.renderType }
    Text {
        id: glyphs
        x: -ink.box.x
        y: -ink.box.y - baselineOffset
        color: Theme.text
        font.family: Theme.font
        Behavior on color { ColorAnimation { duration: Theme.animBase; easing.type: Easing.OutCubic } }
    }
}
