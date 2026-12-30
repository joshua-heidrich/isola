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
    // (its color, too, only turns when one can see it)
    property color dye: tone
    onToneChanged: if (Math.abs(tone.r - dye.r) + Math.abs(tone.g - dye.g) + Math.abs(tone.b - dye.b) > 0.12) dye = tone
    Component.onCompleted: dye = tone
    property alias font: label.font
    readonly property alias label: label
    // (signs reach a little beyond their place in a line)
    readonly property real room: Math.round(0.16 * label.font.pixelSize)
    implicitWidth: label.implicitWidth - 2 * room
    implicitHeight: label.implicitHeight

    // It moves when there is something to tell, and rests in between: a load that
    // trembles by a percent would keep the whole desk drawing
    property real told: value
    property real level: told
    Behavior on level { NumberAnimation { duration: 600; easing.type: Easing.OutBack; easing.overshoot: 0.9 } }
    onValueChanged: {
        const by = Math.abs(value - told);
        if (by < 0.08 && value > 0 && value < 1) return;
        told = value;
        if (by > 0.14) stir.restart();
    }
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
        property color full: vessel.dye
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
