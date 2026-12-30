// =============================================================================
// Glass look: a line to type in, as large as a headline and without a field
// around it. What the text would become (`ghost`) already stands behind it in
// thin glass. Keys it has no use for go to `keyed`.
// =============================================================================
import QtQuick
import "../theme"

FocusScope {
    id: ask

    property alias text: input.text
    property string hint: ""
    property string ghost: ""           // the whole of it, not only the rest
    property real size: 110
    signal edited(string text)
    signal keyed(var event)
    readonly property string rest: text !== "" && ghost.toLowerCase().startsWith(text.toLowerCase()) ? ghost.slice(text.length) : ""

    implicitHeight: 1.3 * size
    focus: true
    Word {
        anchors.verticalCenter: parent.verticalCenter
        x: 0.17 * ask.size
        width: parent.width - x
        text: ask.hint
        size: ask.size
        dim: true
        opacity: input.text === "" ? 1 : 0
        visible: opacity > 0
        Behavior on opacity { NumberAnimation { duration: 160 } }
    }
    Word {
        anchors.verticalCenter: parent.verticalCenter
        x: input.contentWidth + font.letterSpacing + 0.05 * ask.size
        width: Math.min(implicitWidth, ask.width - x)
        visible: text !== "" && width > 60
        text: ask.rest
        size: ask.size
        dim: true
    }
    TextInput {
        id: input
        anchors.verticalCenter: parent.verticalCenter
        width: parent.width
        focus: true
        clip: contentWidth > width
        color: Theme.text
        selectionColor: Theme.trace(Theme.accent, 0.3)
        selectedTextColor: Theme.accent
        selectByMouse: true
        renderType: Text.QtRendering
        font { family: Theme.font; pixelSize: ask.size; weight: Font.ExtraBold; letterSpacing: -0.045 * ask.size }
        onTextEdited: ask.edited(text)
        Keys.onPressed: ev => ask.keyed(ev)
        cursorDelegate: Item {
            id: cursor
            width: 0.075 * ask.size
            Rectangle { anchors.verticalCenter: parent.verticalCenter; width: parent.width; height: 0.84 * ask.size; radius: width / 2; color: Theme.accent }
            visible: input.activeFocus
            Behavior on x { SmoothedAnimation { velocity: -1; duration: 90 } }
            // It breathes in a few steps. An animation without an end would have the
            // whole scene drawn with every refresh of the screen
            readonly property var breath: [1, 0.85, 0.6, 0.38, 0.25, 0.38, 0.6, 0.85]
            property int beat: 0
            opacity: breath[beat]
            Timer { running: cursor.visible; repeat: true; interval: cursor.beat === 0 ? 560 : 90; onTriggered: cursor.beat = (cursor.beat + 1) % 8 }
        }
    }
}
