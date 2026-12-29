// =============================================================================
// Glass look: a value as the filling of its own digits (fill.frag). They stand
// there in ice and are full of colored glass up to the value. The surface is
// still; a change makes it slosh for a moment.
// =============================================================================
import QtQuick
import "../theme"

Item {
    id: vessel

    property string text: ""
    property real value: 0              // 0..1
    property color tone: Theme.accent
    property alias font: label.font
    readonly property alias label: label
    // (signs reach a little beyond their place in a line)
    readonly property real room: Math.round(0.16 * label.font.pixelSize)
    implicitWidth: label.implicitWidth - 2 * room
    implicitHeight: label.implicitHeight

    property real level: value
    Behavior on level { NumberAnimation { duration: 900; easing.type: Easing.OutBack; easing.overshoot: 0.9 } }
    onValueChanged: if (Math.abs(value - level) > 0.015) stir.restart()
    property real slosh: 0
    property real phase: 0
    ParallelAnimation {
        id: stir
        NumberAnimation { target: vessel; property: "phase"; from: 0; to: 16; duration: 1700 }
        SequentialAnimation {
            NumberAnimation { target: vessel; property: "slosh"; to: Math.min(8, 0.03 * label.font.pixelSize); duration: 180; easing.type: Easing.OutCubic }
            NumberAnimation { target: vessel; property: "slosh"; to: 0; duration: 1500; easing.type: Easing.OutCubic }
        }
    }

    FontMetrics { id: metrics; font: label.font }
    Text {
        id: label
        x: -vessel.room
        leftPadding: vessel.room; rightPadding: vessel.room
        text: vessel.text
        visible: false
        color: "white"
        layer { enabled: true; smooth: true; textureSize: Qt.size(3 * width, 3 * height) }
        renderTypeQuality: font.pixelSize >= 60 ? Text.VeryHighRenderTypeQuality : Text.DefaultRenderTypeQuality
        font { family: Theme.font; bold: true }
    }
    ShaderEffect {
        anchors.fill: label
        readonly property var source: label
        property color full: vessel.tone
        Behavior on full { ColorAnimation { duration: 400; easing.type: Easing.OutCubic } }
        readonly property color rest: Qt.rgba(Theme.text.r, Theme.text.g, Theme.text.b, 0.40)
        readonly property size size: Qt.size(width, height)
        readonly property real level: vessel.level
        readonly property real slosh: vessel.slosh
        readonly property real phase: vessel.phase
        // where the digits stand in their line
        readonly property real ground: metrics.ascent / Math.max(1, metrics.height)
        readonly property real crest: ground - 0.73 * label.font.pixelSize / Math.max(1, metrics.height)
        fragmentShader: Qt.resolvedUrl("fill.frag.qsb")
    }
}
