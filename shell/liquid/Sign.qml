// =============================================================================
// Glass look: a sign, with a name under it if it has one. Off it is thin and
// clear, on it is full glass, in `tone` if that is given.
// =============================================================================
import QtQuick
import "../theme"

Item {
    id: sign

    property string glyph: ""
    property string label: ""
    property real size: 64
    property bool on: true
    property color tone: Theme.text
    property bool live: true            // false: only shows
    property real labelSize: Math.max(22, 0.24 * size)
    property alias over: touch.over
    property alias turn: mark.rotation
    signal clicked()

    implicitWidth: Math.max(mark.implicitWidth, name.visible ? name.implicitWidth : 0)
    implicitHeight: mark.implicitHeight + (name.visible ? name.implicitHeight + 0.10 * size : 0)
    Item {
        id: body
        anchors.fill: parent
        Morph {
            id: mark
            anchors.horizontalCenter: parent.horizontalCenter
            text: sign.glyph
            color: sign.on || touch.over ? sign.tone : Qt.rgba(sign.tone.r, sign.tone.g, sign.tone.b, Theme.iceA)
            Behavior on color { ColorAnimation { duration: 260; easing.type: Easing.OutCubic } }
            font { family: Theme.font; pixelSize: sign.size; weight: Font.Bold }
        }
        Word {
            id: name
            visible: text !== ""
            anchors { horizontalCenter: parent.horizontalCenter; bottom: parent.bottom }
            text: sign.label
            size: sign.labelSize
            dim: !sign.on && !touch.over
        }
    }
    Touch { id: touch; of: body; enabled: sign.live; onClicked: sign.clicked() }
}
